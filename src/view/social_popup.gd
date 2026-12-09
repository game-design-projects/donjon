## One focused social decision surface, using the game's fonts and palette. Reads state and emits input only.
## It is meant to be read without reading: the monster's words in a bubble whose tail reaches the monster (the one thing it
## says), under it your answers as five keys, each with what it would do drawn beside it (a heart and a number for health, a
## sword crossed out for an attack that does not come, a coin, a burst for the opening it leaves), and your health and its
## health as two bars with the highlighted answer's change laid over them. The words around those were taken out: who it is
## and how it feels are the monster's card behind it (hover the bubble for the mood and what it wants), what an answer costs is
## the crossed sword, and the keys are the keys.
extends Control

const Fonts = preload("res://src/view/fonts.gd")
const Icons = preload("res://src/view/social_icons.gd")
const Palette = preload("res://src/view/palette.gd")
const Social = preload("res://src/rules/social.gd")

signal hovered(index: int)
signal picked(index: int)
signal said(text: String)
signal cancelled

const WIDTH := 760.0
const ROW_H := 40.0
const BUBBLE_PX := 26
const LABEL_PX := 22
const KEYS_W := 84.0 # what the row leaves for its keycaps, at the left
const GAP := 10.0 # between the two panels
const TAIL := 50.0 # how far the bubble's tail reaches up from it
const FOE_AT := Vector2(0.5, 0.47) # where in the picture the monster stands (share of its width and height): the tail points there
const DIM := 0.55 # how far the picture goes dark behind it
const WORDS := -1 # what stages/social.gd calls a typed line that answers none of the offer's choices

var state
var picture: Control # the 3D picture the monster is in (the scene sets it), so the tail can point at the monster
var suspended := false
var _dim: ColorRect
var _bubble: PanelContainer
var _speech: Label
var _tail: Tail
var _answer: PanelContainer
var _bars: Bars
var _rows: Array[Row] = []
var _buttons: Array[Button] = []
var _typing_row: HBoxContainer
var _input: LineEdit
var _send: Button
var _typing := false
var _foe_color := Palette.INK


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, DIM)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_bubble = PanelContainer.new()
	add_child(_bubble)
	_speech = Label.new()
	_speech.add_theme_font_override("font", Fonts.body())
	_speech.add_theme_font_size_override("font_size", BUBBLE_PX)
	_speech.add_theme_color_override("font_color", Palette.INK)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.add_child(_speech)
	_tail = Tail.new()
	_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tail)
	_answer = PanelContainer.new()
	_answer.add_theme_stylebox_override("panel", _box(Palette.YOU, 12, Color.BLACK, 2))
	add_child(_answer)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	_answer.add_child(column)
	_bars = Bars.new()
	_bars.custom_minimum_size = Vector2(0, 38)
	column.add_child(_bars)
	for i in 5:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, ROW_H)
		b.add_theme_font_override("font", Fonts.body())
		b.add_theme_font_size_override("font_size", LABEL_PX)
		b.add_theme_color_override("font_color", Palette.INK)
		b.pressed.connect(func(): picked.emit(i))
		b.mouse_entered.connect(func(): hovered.emit(i))
		column.add_child(b)
		var row := Row.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.keys = [str(i + 1)] if i < 4 else ["5", "X"]
		b.add_child(row)
		_buttons.append(b)
		_rows.append(row)
	_input = LineEdit.new()
	_input.max_length = 140
	_input.placeholder_text = "..."
	_input.keep_editing_on_text_submit = true # the second Enter, which says the previewed line, must reach it too
	_input.add_theme_font_override("font", Fonts.body())
	_input.add_theme_font_size_override("font_size", 22)
	_input.add_theme_stylebox_override("normal", _box(Palette.DIM, 8))
	_input.add_theme_stylebox_override("focus", _box(Palette.YOU, 8))
	_input.text_submitted.connect(func(text): said.emit(text))
	_input.gui_input.connect(func(event):
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			cancelled.emit()
			_input.accept_event())
	_typing_row = HBoxContainer.new()
	_typing_row.add_theme_constant_override("separation", 8)
	column.add_child(_typing_row)
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_typing_row.add_child(_input)
	_send = Button.new() # the Enter key: the first press shows how the words are heard, the second (lit) says them
	_send.text = "ENTER"
	_send.focus_mode = Control.FOCUS_NONE
	_send.add_theme_font_override("font", Fonts.body())
	_send.add_theme_font_size_override("font_size", 22)
	_send.pressed.connect(func(): said.emit(_input.text))
	_typing_row.add_child(_send)
	visible = false


static func _box(border: Color, pad: int, fill := Color.BLACK, width := 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_content_margin_all(pad)
	return box


## The monster's colour, lifted when it is too dark to read against black.
static func lifted(c: Color) -> Color:
	return c.lightened(0.35) if c.get_luminance() < 0.3 else c


func _process(_dt: float) -> void:
	visible = state != null and state.stage == "social" and not state.social_offer.is_empty() and not suspended
	if not visible:
		return
	var m = state.foe
	var typing: bool = state.social_typing
	_foe_color = lifted(Palette.monster(m))
	_bubble.add_theme_stylebox_override("panel", _box(_foe_color, 14, _foe_color.darkened(0.78), 4))
	_bubble.tooltip_text = "%s\n%s" % [state.social_offer.cue, state.social_offer.goal] # the mood and what it wants, for whoever hovers
	_speech.text = str(state.social_offer.speech)
	var hot: int = state.selected
	var heard: Dictionary = state.social_heard
	if typing and not heard.is_empty() and heard.choice == WORDS:
		hot = 3 # plain words: not any of the three, so the one that says "in your own words"
	var preview: Array = []
	var gold := false
	for i in _buttons.size():
		var selected := i == hot
		var effects: Array = []
		if i < 3:
			effects = [{"kind": "you_action"}] + Social.preview(m, state, str(state.social_offer.choices[i][0]))
			for e in effects:
				gold = gold or e.kind == "gold"
			if selected and not (typing and heard.is_empty()):
				preview = effects
		elif i == 3:
			effects = [{"kind": "talk"}]
		else:
			effects = [{"kind": "keep"}]
		_buttons[i].text = str(state.menu[i].label)
		_buttons[i].tooltip_text = str(state.menu[i].sub) # the plain words, for whoever hovers
		_buttons[i].mouse_filter = Control.MOUSE_FILTER_IGNORE if typing else Control.MOUSE_FILTER_STOP
		var fill := Color(Palette.YOU, 0.2) if selected else Color.BLACK
		var normal := _box(Palette.YOU if selected else Palette.FAINT, 7, fill)
		normal.content_margin_left = KEYS_W
		for slot in ["normal", "pressed", "disabled"]:
			_buttons[i].add_theme_stylebox_override(slot, normal)
		var hover := _box(Palette.INK, 7, fill)
		hover.content_margin_left = KEYS_W
		_buttons[i].add_theme_stylebox_override("hover", hover)
		_buttons[i].add_theme_color_override("font_color", Color.WHITE if selected else Color(Palette.INK, 0.78))
		_rows[i].effects = effects
		_rows[i].selected = selected
		_rows[i].foe_color = _foe_color
		_rows[i].quiet = typing and not selected
		_rows[i].queue_redraw()
	_bars.foe_color = _foe_color
	_bars.you = [state.hp, state.max_hp]
	_bars.foe = [m.hp, m.max_hp]
	_bars.gold = state.gold if gold else -1
	_bars.preview = preview
	_bars.queue_redraw()
	_typing_row.visible = typing
	var lit := said_next()
	_send.add_theme_stylebox_override("normal", _box(Palette.YOU, 6, Palette.YOU if lit else Color.BLACK))
	_send.add_theme_stylebox_override("hover", _box(Palette.YOU, 6, Palette.YOU if lit else Color.BLACK))
	_send.add_theme_stylebox_override("pressed", _box(Palette.YOU, 6, Palette.YOU))
	for color_slot in ["font_color", "font_hover_color", "font_pressed_color"]:
		_send.add_theme_color_override(color_slot, Color.BLACK if lit else Palette.YOU)
	if typing and not _typing:
		_input.clear()
		_input.call_deferred("grab_focus")
	elif not typing and _typing:
		_input.release_focus()
	_typing = typing
	_place()


## The two panels, in the middle of the screen under the monster, and the tail from the bubble up to it.
func _place() -> void:
	var width := minf(WIDTH, size.x - 32.0)
	_bubble.size = Vector2(width, _bubble.get_combined_minimum_size().y)
	_answer.size = Vector2(width, _answer.get_combined_minimum_size().y)
	var foe := Vector2(size.x / 2.0, size.y * 0.3)
	if picture != null:
		var box := picture.get_global_rect()
		foe = box.position + box.size * FOE_AT
	var total := _bubble.size.y + GAP + _answer.size.y
	var top := clampf(foe.y + TAIL + 4.0, TAIL + 10.0, maxf(TAIL + 10.0, size.y - total - 10.0))
	var left := (size.x - width) / 2.0
	_bubble.position = Vector2(left, top)
	_answer.position = Vector2(left, top + _bubble.size.y + GAP)
	_tail.edge = top
	_tail.x = clampf(foe.x, left + 40.0, left + width - 40.0)
	_tail.tip = Vector2(foe.x, maxf(foe.y, top - TAIL))
	_tail.color = _foe_color
	_tail.fill = _foe_color.darkened(0.78)
	_tail.position = Vector2.ZERO
	_tail.size = size
	_tail.queue_redraw()


## Whether Enter now says the line (it is the one just previewed) rather than previewing it.
func said_next() -> bool:
	return state != null and state.social_typing and state.social_heard.get("text", null) == _input.text.strip_edges()


## What the bubble says: the monster's one line, the panel's only prose.
func bubble_text() -> String:
	return _speech.text


## Where the bubble's tail reaches, on the screen: the monster.
func tail_tip() -> Vector2:
	return _tail.tip


## The bubble's tail: a black wedge over the bubble's border, with the border's colour down its two sides, reaching the monster.
class Tail extends Control:
	var edge := 0.0 # the bubble's top
	var x := 0.0 # where the tail leaves it
	var tip := Vector2.ZERO
	var color := Color.WHITE
	var fill := Color.BLACK

	func _draw() -> void:
		var half := 20.0
		var from_l := Vector2(x - half, edge + 3.0)
		var from_r := Vector2(x + half, edge + 3.0)
		draw_colored_polygon(PackedVector2Array([from_l, tip, from_r]), fill)
		draw_line(Vector2(from_l.x, edge + 2.0), tip, color, 4.0, true)
		draw_line(Vector2(from_r.x, edge + 2.0), tip, color, 4.0, true)
		draw_line(Vector2(from_l.x + 2.0, edge + 2.0), Vector2(from_r.x - 2.0, edge + 2.0), fill, 5.0)


## One answer's picture: its keys at the left, and at the right what it would do.
class Row extends Control:
	const CHIP_GAP := 12.0
	var keys: Array = []
	var effects: Array = []
	var selected := false
	var quiet := false # typing: the rows that are not the one being heard fade
	var foe_color := Color.WHITE

	func _draw() -> void:
		var a := 0.3 if quiet else (1.0 if selected else 0.62)
		var x := 10.0
		for k in keys:
			Icons.keycap(self, Rect2(x, (size.y - 26.0) / 2.0, 26.0, 26.0), str(k), Color(Palette.YOU if selected else Palette.INK, a), selected)
			x += 31.0
		var total := 0.0
		for e in effects:
			total += _chip(e, 0.0, false, a) + CHIP_GAP
		var at := size.x - 12.0 - total + CHIP_GAP
		for e in effects:
			at += _chip(e, at, true, a) + CHIP_GAP

	## Draws (or only measures) one effect starting at `x`; its width.
	func _chip(e: Dictionary, x: float, draw: bool, a: float) -> float:
		var cy := size.y / 2.0
		var r := 11.0
		var font := Fonts.body()
		var px := 24
		var you := Color(Palette.YOU, a)
		var foe := Color(foe_color, a)
		var gold := Color(Palette.MERCY, a)
		var warn := Color(Palette.WARN, a)
		var ink := Color(Palette.INK, a)
		match str(e.kind):
			"you_action": # a reply is your action: your sword does not strike
				if draw:
					Icons.sword(self, Vector2(x + r, cy), r, you, true)
				return 2.0 * r + 4.0
			"keep": # ignoring keeps it: your sword
				if draw:
					Icons.sword(self, Vector2(x + r, cy), r, you)
				return 2.0 * r + 4.0
			"talk":
				if draw:
					Icons.talk(self, Vector2(x + r, cy), r, ink)
				return 2.0 * r + 4.0
			"foe_attack":
				var width := 2.0 * r + 4.0
				var mode := str(e.mode)
				var label := str(int(e.n)) if mode == "soft" else ""
				if draw:
					Icons.sword(self, Vector2(x + r, cy), r, foe, mode == "skip")
					if mode == "hard":
						Icons.arrow(self, Vector2(x + 2.0 * r + 8.0, cy), 6.0, true, warn)
					elif mode == "soft":
						Icons.arrow(self, Vector2(x + 2.0 * r + 8.0, cy), 6.0, false, you)
						draw_string(font, Vector2(x + 2.0 * r + 17.0, cy + 7.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, you)
					elif mode == "maybe":
						draw_string(font, Vector2(x + 2.0 * r + 4.0, cy + 7.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, px, gold)
				if mode == "hard" or mode == "maybe":
					width += 16.0
				elif mode == "soft":
					width += 17.0 + font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				return width
			"you_hp", "foe_hp":
				var n: int = int(e.n)
				var tone := you if e.kind == "you_hp" else foe
				tone = tone if n > 0 else Color(tone, a * 0.4)
				var text := "+%d" % n
				if draw:
					Icons.heart(self, Vector2(x + r, cy), r, tone)
					draw_string(font, Vector2(x + 2.0 * r + 5.0, cy + 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tone)
				return 2.0 * r + 5.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			"gold":
				var n: int = int(e.n)
				var tone := gold if e.get("afford", true) else warn
				var text := "%+d" % n
				if draw:
					Icons.coin(self, Vector2(x + r, cy), r * 0.9, tone)
					draw_string(font, Vector2(x + 2.0 * r + 5.0, cy + 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, warn if n < 0 else tone)
				return 2.0 * r + 5.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			"opening":
				var text := "+%d%s" % [int(e.n), "?" if e.get("maybe", false) else ""]
				if draw:
					Icons.burst(self, Vector2(x + r, cy), r + 1.0, you)
					draw_string(font, Vector2(x + 2.0 * r + 5.0, cy + 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, you)
				return 2.0 * r + 5.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			"mercy":
				if draw:
					Icons.heart(self, Vector2(x + r, cy), r, gold, true)
					Icons.arrow(self, Vector2(x + 2.0 * r + 7.0, cy), 6.0, true, gold)
				return 2.0 * r + 14.0
			"route":
				var exact: bool = e.get("exact", true)
				if draw:
					Icons.stairs(self, Vector2(x + r, cy), r, ink if exact else Color(ink, a * 0.5))
					if not exact:
						draw_string(font, Vector2(x + 2.0 * r + 4.0, cy + 7.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, px, gold)
				return 2.0 * r + (14.0 if not exact else 4.0)
			"peace":
				if draw:
					Icons.flag(self, Vector2(x + r, cy), r, ink)
				return 2.0 * r + 4.0
		return 0.0


## Your health and its health, with the highlighted answer's change laid over them as a lit segment; between them, your gold when
## an answer spends or earns some.
class Bars extends Control:
	var you: Array = [0, 1]
	var foe: Array = [0, 1]
	var foe_color := Color.WHITE
	var gold := -1
	var preview: Array = []

	func _draw() -> void:
		var mid := 96.0 if gold >= 0 else 24.0
		var side := (size.x - mid) / 2.0
		var gain_you := 0
		var gain_foe := 0
		var spend := 0
		for e in preview:
			if e.kind == "you_hp":
				gain_you += int(e.n)
			elif e.kind == "foe_hp":
				gain_foe += int(e.n)
			elif e.kind == "gold":
				spend += int(e.n)
		_bar(Rect2(0.0, 0.0, side, size.y), you, gain_you, Palette.YOU)
		_bar(Rect2(side + mid, 0.0, side, size.y), foe, gain_foe, foe_color)
		if gold >= 0:
			var c := Vector2(side + 14.0, size.y / 2.0)
			Icons.coin(self, c, 9.0, Palette.MERCY)
			var font := Fonts.body()
			draw_string(font, c + Vector2(15.0, 7.0), "%d" % gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Palette.MERCY)
			if spend != 0:
				var w := font.get_string_size("%d" % gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
				draw_string(font, c + Vector2(21.0 + w, 7.0), "%+d" % spend, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Palette.WARN if spend < 0 else Palette.MERCY)

	func _bar(box: Rect2, hp: Array, gain: int, tone: Color) -> void:
		var maxhp := maxf(1.0, float(hp[1]))
		var frac := clampf(float(hp[0]) / maxhp, 0.0, 1.0)
		var font := Fonts.body()
		Icons.heart(self, box.position + Vector2(12.0, box.size.y / 2.0), 11.0, tone)
		var numbers := "%d" % maxi(0, int(hp[0]))
		var tail := 22.0 + font.get_string_size(numbers, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + (36.0 if gain > 0 else 0.0)
		var bar := Rect2(box.position + Vector2(32.0, box.size.y / 2.0 - 8.0), Vector2(box.size.x - 32.0 - tail, 16.0))
		draw_rect(bar, Palette.FAINT)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Palette.WARN if frac < 0.4 else tone)
		if gain > 0:
			var to := clampf(float(hp[0] + gain) / maxhp, 0.0, 1.0)
			var pulse := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 160.0)
			var seg := Rect2(bar.position + Vector2(bar.size.x * frac, 0.0), Vector2(bar.size.x * (to - frac), bar.size.y))
			draw_rect(seg, Color(tone.lightened(0.55), 0.55 + 0.45 * pulse))
			draw_rect(seg, Color.WHITE, false, 2.0)
		draw_rect(bar, Color(Palette.DIM, 0.8), false, 1.0)
		var x := bar.end.x + 8.0
		draw_string(font, Vector2(x, box.size.y / 2.0 + 7.0), numbers, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, tone)
		if gain > 0:
			draw_string(font, Vector2(x + font.get_string_size(numbers, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 6.0, box.size.y / 2.0 + 7.0), "+%d" % gain, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
