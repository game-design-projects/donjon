## A story CG: at a moment of the story (the run's premise, the gate, the Last Door, an ending, a clan's hall, the last champion, the
## writing on a wall) a drawing comes up over the whole screen with that moment's words under it, and waits for a key. The game
## holds still under it (gameplay.gd stops its clock while it shows). The game says which moment with the event `story`
## {id, title, text}; the picture is the sheet cg_<id> and its tint is in data/story.json. A moment with no picture is not shown,
## so a missing drawing costs nothing but the drawing. Two moments at once (the door, then its ending) wait their turn.
## A picture in data/story.json may also say: `sheet` (it borrows another moment's drawing), `ask` (it has a box to type in and
## waits for a line, not a key: `answered` carries it, and the next moment takes its place by itself), and `fx`: "revive" (the 4
## trinkets circle in to the middle of the drawing, each trailing its colour, and it lights up) or "words" (what was typed
## lifts out of the box and goes into the drawing). `text_only` is a moment with no drawing: its words alone on the dark screen.
extends Control

const Content = preload("res://src/rules/content.gd")
const Fonts = preload("res://src/view/fonts.gd")
const Palette = preload("res://src/view/palette.gd")
const Sprites = preload("res://src/view/sprites.gd")
const TrinketArt = preload("res://src/view/trinket_art.gd")
const Trinkets = preload("res://src/rules/trinkets.gd")

signal closed
signal answered(text: String)

const FADE_IN_S := 0.45
const FADE_OUT_S := 0.3
const GUARD_S := 0.6 # the key that brought the moment on (ENTER on the stairs) can't be the one that sends it away
const HINT_AFTER_S := 1.4
const DRIFT := 0.035 # the picture grows this much while it is up, slowly, so a still is not quite still
const DRIFT_S := 14.0
const CAPTION_H := 0.25 # of the screen's height, the words' band at the bottom
const TITLE_PX := 12
const TEXT_PX := 20
const TEXT_PX_LARGE := 24
const ALONE_PX := 30 # a moment that is only words (`text_only`)
const ALONE_IN_S := 1.6 # how long its words take to come up
const MAX_TEXT_W := 820.0
const ASK_CHARS := 140
const ASK_W := 560.0
const ASK_H := 40.0
const REVIVE_S := 2.6 # the trinkets' way in
const REVIVE_AT := Vector2(0.5, 0.545) # where they go: the star in his chest, as a share of the drawing (cg_vexalith_revived)
const REVIVE_TURNS := 2.25
const REVIVE_TRAIL := 14
const REVIVE_GLOW_S := 1.2 # the light after they arrive
const WORDS_S := 1.7 # the typed words' way into the drawing
const GREY := Color("#77777d")

## The TEXT SIZE setting (gameplay.gd keeps it up to date).
var large_text := false

var _queue: Array = [] # moments waiting: {id, title, text}
var _now: Dictionary = {}
var _age := 0.0
var _leaving := false
var _veil: ColorRect
var _art: TextureRect
var _shade: TextureRect
var _title: Label
var _text: Label
var _hint: Label
var _fade: Tween
var _box: LineEdit # where a line is typed, on a picture that asks
var _fx: Control # what is drawn over the picture: the trinkets going in
var _words: Label # the typed line on its way into the drawing
var _sent := false # a line was typed on this picture and is being judged
var _typed := "" # the last line typed on a picture that asks
var _typed_at := Vector2.ZERO # where its box stood


## Whether there is a picture for moment `id`, and a screen to show it on.
static func has_picture(id: String) -> bool:
	return DisplayServer.get_name() != "headless" and table().pictures.has(id) and (text_only(id) or Sprites.has(sheet(id)))


## A moment with no drawing: only its words, in the middle of the dark screen.
static func text_only(id: String) -> bool:
	return bool(table().pictures.get(id, {}).get("text_only", false))


## The sheet moment `id` is drawn from: its own, or the one it borrows.
static func sheet(id: String) -> String:
	return "cg_" + str(table().pictures.get(id, {}).get("sheet", id))


static func table() -> Dictionary:
	return Content.table("story")


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_veil = ColorRect.new()
	_veil.color = Color.BLACK
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_shade = TextureRect.new() # black rising behind the words, so a line of the drawing never runs through them
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0, 0, 0, 0))
	ramp.set_color(1, Color(0, 0, 0, 0.92))
	var grad := GradientTexture2D.new()
	grad.gradient = ramp
	grad.fill_from = Vector2(0, 0)
	grad.fill_to = Vector2(0, 0.55)
	_shade.texture = grad
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_title = _label(Fonts.title(), TITLE_PX, Palette.MERCY)
	_text = _label(Fonts.body(), TEXT_PX, Palette.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = _label(Fonts.title(), 8, Palette.DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fx = Control.new()
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_words = _label(Fonts.body(), TEXT_PX_LARGE, Palette.INK)
	_words.visible = false
	_box = LineEdit.new()
	_box.max_length = ASK_CHARS
	_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.caret_blink = true
	_box.context_menu_enabled = false
	_box.add_theme_font_override("font", Fonts.body())
	_box.add_theme_font_size_override("font_size", TEXT_PX_LARGE)
	_box.add_theme_color_override("font_color", Palette.INK)
	_box.add_theme_color_override("caret_color", Palette.MERCY)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0, 0, 0, 0.85)
	frame.border_color = Palette.INK
	frame.set_border_width_all(2)
	frame.set_content_margin_all(6)
	for style in ["normal", "focus", "read_only"]:
		_box.add_theme_stylebox_override(style, frame)
	_box.visible = false
	_box.text_submitted.connect(_on_typed)
	add_child(_box)
	resized.connect(_place)


func _label(font: Font, px: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Show moment `id` (or queue it behind the one showing). Returns false, and shows nothing, when it has no picture.
## `words` is what the player last typed, for a picture that takes the words (`fx` "words").
func show_story(id: String, title: String, text: String, words := "") -> bool:
	if not has_picture(id):
		print("story cg: no picture for %s" % id)
		return false
	if visible and _asks() and str(_now.id) == id: # asked again: the same picture, new words under it, the box open again
		_now.text = text
		_text.text = text
		_open_box()
		return true
	_queue.append({"id": id, "title": title, "text": text, "words": words})
	if not visible or (_asks() and _sent): # an answer was given: what comes of it takes the question's place
		_next()
	return true


func _asks() -> bool:
	return bool(table().pictures.get(str(_now.get("id", "")), {}).get("ask", false))


func _fx_of() -> String:
	return str(table().pictures.get(str(_now.get("id", "")), {}).get("fx", ""))


func _open_box() -> void:
	_sent = false
	_box.visible = true
	_box.editable = true
	_box.text = ""
	_hint.text = str(table().get("ask_hint", "ENTER"))
	if is_inside_tree():
		_box.grab_focus()


func _on_typed(raw: String) -> void:
	var line := raw.strip_edges()
	if line == "" or _sent or _age < GUARD_S:
		return
	_sent = true
	_typed = line
	_typed_at = _box.position + _box.size / 2.0
	_box.editable = false
	print("story cg: %s answered" % _now.id)
	answered.emit(line)


func showing() -> String:
	return str(_now.get("id", "")) if visible else ""


func _next() -> void:
	_now = _queue.pop_front()
	var id := str(_now.id)
	var picture: Dictionary = table().pictures[id]
	var alone := text_only(id)
	_art.texture = null if alone else Sprites.texture(sheet(id))
	_art.modulate = Color(str(picture.get("tint", "#e8e8e8")))
	_title.text = "" if alone else str(_now.title)
	_text.text = str(_now.text)
	_text.add_theme_font_size_override("font_size", ALONE_PX if alone else (TEXT_PX_LARGE if large_text else TEXT_PX))
	_text.add_theme_color_override("font_color", Color(str(picture.get("tint", "#e8e8e8"))) if alone else Palette.INK)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if alone else VERTICAL_ALIGNMENT_TOP
	_text.modulate.a = 1.0
	_shade.visible = not alone
	_hint.text = str(table().get("hint", "ANY KEY"))
	_age = 0.0
	_leaving = false
	_hint.modulate.a = 0.0
	_art.scale = Vector2.ONE
	_kill_fade()
	_fade = create_tween()
	if visible: # one picture after another: the screen stays dark and only the drawing comes up
		_art.modulate.a = 0.0
		_fade.tween_property(_art, "modulate:a", 1.0, FADE_IN_S)
	else:
		modulate.a = 0.0
		_fade.tween_property(self, "modulate:a", 1.0, FADE_IN_S)
	visible = true
	_place()
	_box.visible = false
	_words.visible = false
	_sent = false
	if _fx_of() == "revive": # the drawing comes up as the trinkets go in
		_kill_fade()
		modulate.a = 1.0
		_art.modulate.a = 0.0
	if _fx_of() == "words" and str(_now.get("words", "")) != "":
		_words.text = str(_now.words)
		_words.visible = true
		_words.size = Vector2(minf(MAX_TEXT_W, size.x - 64.0), TEXT_PX_LARGE + 12)
		_words.pivot_offset = _words.size / 2.0
	if _asks():
		_open_box()
	elif is_inside_tree():
		grab_focus()
	print("story cg: %s (%d waiting)" % [id, _queue.size()])


## The picture fills the screen above the words' band, its shape kept; the words sit in the band, the hint in its corner.
func _place() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return
	var band := h * CAPTION_H
	var art_h := h - band * 0.45 # the picture runs a little way under the band, into its shade
	_art.position = Vector2.ZERO
	_art.size = Vector2(w, art_h)
	_art.pivot_offset = _art.size / 2.0
	_shade.position = Vector2(0, h - band * 1.6)
	_shade.size = Vector2(w, band * 1.6)
	var text_w := minf(MAX_TEXT_W, w - 64.0)
	var x := (w - text_w) / 2.0
	_title.position = Vector2(x, h - band + 10.0)
	_title.size = Vector2(text_w, TITLE_PX + 8)
	_text.position = Vector2(x, h - band + 34.0)
	_text.size = Vector2(text_w, band - 60.0)
	if text_only(str(_now.get("id", ""))): # the words alone, in the middle
		_text.position = Vector2(x, h * 0.5 - 90.0)
		_text.size = Vector2(text_w, 180.0)
	_hint.position = Vector2(w - 220.0, h - 26.0)
	_hint.size = Vector2(200.0, 16.0)
	var box_w := minf(ASK_W, w - 64.0)
	_box.position = Vector2((w - box_w) / 2.0, h - band + 78.0)
	_box.size = Vector2(box_w, ASK_H)


func _process(dt: float) -> void:
	if not visible:
		return
	_age += dt
	_art.scale = Vector2.ONE * (1.0 + DRIFT * ease(clampf(_age / DRIFT_S, 0.0, 1.0), 0.6))
	if not _leaving:
		_hint.modulate.a = clampf((_age - HINT_AFTER_S) / 0.5, 0.0, 1.0)
	if text_only(str(_now.get("id", ""))) and not _leaving: # the words come up slowly out of the dark
		_text.modulate.a = ease(clampf(_age / ALONE_IN_S, 0.0, 1.0), 0.5)
	match _fx_of():
		"revive":
			_art.modulate.a = clampf((_age - REVIVE_S * 0.55) / (REVIVE_S * 0.6), 0.0, 1.0)
			_fx.queue_redraw()
		"words":
			if _words.visible:
				var k := ease(clampf(_age / WORDS_S, 0.0, 1.0), -2.0)
				var to := _art.position + _art.size * Vector2(0.5, 0.42)
				_words.position = _typed_at.lerp(to, k) - _words.size / 2.0
				_words.scale = Vector2.ONE * lerpf(1.0, 0.25, k)
				_words.modulate = Color(Palette.MERCY, 1.0 - smoothstep(0.75, 1.0, k))
				_words.visible = k < 1.0


## The 4 trinkets on their way into the drawing's middle: each circles in, its colour trailing behind it, and goes grey as it
## gives what it had. When they arrive a ring of light goes out from where they met.
func _draw_fx() -> void:
	if not visible or _fx_of() != "revive":
		return
	var middle := _art.position + _art.size * REVIVE_AT
	var reach := minf(_art.size.x, _art.size.y) * 0.46
	var k := clampf(_age / REVIVE_S, 0.0, 1.0)
	var clans := Trinkets.clans()
	var at := func(i: int, p: float) -> Vector2:
		var turn := TAU * i / clans.size() + ease(p, 0.6) * TAU * REVIVE_TURNS
		return middle + Vector2.from_angle(turn) * reach * (1.0 - ease(p, 1.6))
	if k < 1.0:
		for i in clans.size():
			var colour := Trinkets.colour(str(clans[i]))
			for step in range(REVIVE_TRAIL, 0, -1):
				var p := maxf(0.0, k - step * 0.012)
				var thin := 1.0 - float(step) / (REVIVE_TRAIL + 1)
				_fx.draw_circle(at.call(i, p), 7.0 * thin, Color(colour, 0.6 * thin))
			TrinketArt.draw(_fx, i, at.call(i, k), colour.lerp(GREY, smoothstep(0.7, 1.0, k)), 4.0)
	var lit := (_age - REVIVE_S) / REVIVE_GLOW_S
	if lit >= 0.0 and lit < 1.0:
		for i in clans.size():
			_fx.draw_arc(middle, reach * (0.08 + 0.9 * lit) + i * 9.0, 0.0, TAU, 48, Color(Trinkets.colour(str(clans[i])), 1.0 - lit), 3.0)


func _gui_input(event: InputEvent) -> void:
	if _asks():
		return
	if _pressed(event):
		accept_event()
		_dismiss()


func _input(event: InputEvent) -> void:
	if visible and _asks(): # the keys are the box's
		if not _box.has_focus() and _box.editable:
			_box.grab_focus()
		return
	if visible and event is InputEventKey:
		get_viewport().set_input_as_handled() # nothing under the picture hears a key while it is up
		if _pressed(event):
			_dismiss()


static func _pressed(event: InputEvent) -> bool:
	return (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)


func _dismiss() -> void:
	if _leaving or _age < GUARD_S or _asks():
		return
	if _fx_of() == "revive" and _age < REVIVE_S: # not before they have gone in
		return
	print("story cg: %s read after %.1f s" % [_now.id, _age])
	if not _queue.is_empty():
		_next() # straight on to the next picture: the screen stays dark between them
		return
	_leaving = true
	_kill_fade()
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_S)
	_fade.finished.connect(_close)


func _close() -> void:
	visible = false
	_box.visible = false
	_words.visible = false
	_now = {}
	_leaving = false
	closed.emit()


func _kill_fade() -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
