## The player's collected records and writing. Only signals leave this view; the flow owns changes.
extends Control

const Investigation = preload("res://src/rules/investigation.gd")

signal closed
signal selected(id: String)
signal note_requested(id: String, words: String)
signal theory_requested(words: String, links: Array)
signal theory_revised(index: int, words: String, links: Array)

var _state
var _list: ItemList
var _detail: Label
var _links: Label
var _note: TextEdit
var _theory: TextEdit
var _history: Label
var _conversation: Label
var _linked: Array = []
var _picked := ""
var _editing := -1

func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	focus_mode = FOCUS_ALL
	visible = false
	mouse_filter = MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.color = Color(0.035, 0.025, 0.04, 0.94)
	add_child(shade)
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 26)
	add_child(frame)
	var column := VBoxContainer.new()
	frame.add_child(column)
	var title := Label.new()
	title.text = "JOURNAL  ·  Records are evidence; notes and theories are yours."
	column.add_child(title)
	var split := HSplitContainer.new()
	split.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(split)
	_list = ItemList.new()
	_list.custom_minimum_size.x = 235
	_list.item_selected.connect(_choose)
	split.add_child(_list)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	split.add_child(scroll)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(right)
	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size.y = 100
	right.add_child(_detail)
	var note_title := Label.new()
	note_title.text = "YOUR OBSERVATION"
	right.add_child(note_title)
	_note = TextEdit.new()
	_note.custom_minimum_size.y = 70
	_note.placeholder_text = "Write what you noticed. The record above remains unchanged."
	right.add_child(_note)
	var save_note := Button.new()
	save_note.text = "SAVE NOTE"
	save_note.pressed.connect(func():
		if _picked != "":
			note_requested.emit(_picked, _note.text))
	right.add_child(save_note)
	var theory_title := Label.new()
	theory_title.text = "YOUR THEORY"
	right.add_child(theory_title)
	_theory = TextEdit.new()
	_theory.custom_minimum_size.y = 65
	_theory.placeholder_text = "What might connect these clues?"
	right.add_child(_theory)
	_links = Label.new()
	_links.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_links)
	var add_link := Button.new()
	add_link.text = "LINK SELECTED RECORD"
	add_link.pressed.connect(func():
		if _picked != "" and not _linked.has(_picked):
			_linked.append(_picked)
			_show_links())
	right.add_child(add_link)
	var save_theory := Button.new()
	save_theory.text = "SAVE / REVISE THEORY"
	save_theory.pressed.connect(func():
		if _theory.text.strip_edges() != "":
			var before: int = _state.theories.size()
			if _editing >= 0:
				theory_revised.emit(_editing, _theory.text, _linked)
			else:
				theory_requested.emit(_theory.text, _linked)
			if _state.theories.size() > before or _editing >= 0:
				_theory.text = ""
				_linked = []
				_editing = -1
				_show_links()
				_refresh_history()
			else:
				_history.text = "The journal can hold twelve theories.")
	right.add_child(save_theory)
	var revise := Button.new()
	revise.text = "REVISE LATEST THEORY"
	revise.pressed.connect(func():
		if _state.theories.is_empty():
			return
		_editing = _state.theories.size() - 1
		_theory.text = str(_state.theories[_editing].text)
		_linked = _state.theories[_editing].links.duplicate()
		_show_links())
	right.add_child(revise)
	_history = Label.new()
	_history.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_history)
	_conversation = Label.new()
	_conversation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_conversation)
	var close_button := Button.new()
	close_button.text = "CLOSE  ·  J / ESC"
	close_button.pressed.connect(close)
	column.add_child(close_button)

func open(s) -> void:
	_state = s
	visible = true
	_list.clear()
	for id in s.evidence:
		var c: Dictionary = Investigation.clue(str(id))
		_list.add_item("B%d  %s" % [int(c.floor), str(c.title)])
	_linked = []
	_editing = -1
	_show_links()
	_refresh_history()
	if not s.evidence.is_empty():
		var index: int = maxi(0, s.evidence.find(s.active_evidence))
		_list.select(index)
		_choose(index)
	else:
		_detail.text = "No records found yet. Search the corridors and follow the stairs."
		_note.text = ""
	grab_focus()

func close() -> void:
	visible = false
	closed.emit()

func _choose(index: int) -> void:
	if _state == null or index < 0 or index >= _state.evidence.size():
		return
	_picked = str(_state.evidence[index])
	var c: Dictionary = Investigation.clue(_picked)
	var related: Array = []
	for id in c.links:
		if _state.evidence.has(id):
			related.append(str(Investigation.clue(str(id)).title))
	_detail.text = "%s  ·  B%d  ·  %s\n%s\nRelated records found: %s" % [c.title, int(c.floor), c.source, c.text, ", ".join(related) if not related.is_empty() else "none yet"]
	_note.text = str(_state.observations.get(_picked, ""))
	selected.emit(_picked)

func _show_links() -> void:
	var titles: Array = []
	for id in _linked:
		titles.append(str(Investigation.clue(str(id)).title))
	_links.text = "Linked evidence: %s" % (", ".join(titles) if not titles.is_empty() else "none")

func _refresh_history() -> void:
	if _state == null:
		return
	var last: Array = _state.theories
	var lines: Array = []
	for t in last:
		var titles: Array = []
		for id in t.links:
			titles.append(str(Investigation.clue(str(id)).title))
		lines.append("• %s [%s]" % [str(t.text), ", ".join(titles)])
	_history.text = "YOUR THEORIES\n" + ("\n".join(lines) if not lines.is_empty() else "No theory recorded yet.")
	var talk: Array = []
	for line in _state.chat:
		talk.append("%s: %s" % [str(line.who), str(line.text)])
	_conversation.text = "CONVERSATIONS THIS RUN\n" + ("\n".join(talk) if not talk.is_empty() else "No conversation recorded yet.")

func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE, KEY_J]:
		close()
		get_viewport().set_input_as_handled()
