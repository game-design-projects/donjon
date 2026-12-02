## The quest bar: a small panel in the picture's top left corner, drawn outside the post-processing like the corner map, with
## the clans' requests you took and haven't done yet (rules/envoys.gd, `Envoys.board`). A clan you have dealings with has a row
## in its own colour saying how many of its requests are done, of how many: all of them open its teleporter, and the row says
## so when they have. Under it, each request you took from it, with its count where it has one. Nothing is drawn until you
## take a request. It only reads the game's state.
extends Control

const Content = preload("res://src/rules/content.gd")
const Envoys = preload("res://src/rules/envoys.gd")
const Fonts = preload("res://src/view/fonts.gd")
const Palette = preload("res://src/view/palette.gd")

const WIDTH := 236.0
const PAD := 7.0
const TITLE_PX := 8
const CLAN_PX := 7
const QUEST_PX := 15
const TITLE_H := 14.0
const CLAN_H := 17.0 # with room above it, so a clan's row stands clear of the requests of the clan before
const QUEST_H := 15.0
const MOST_QUESTS := 9 # the rows under the clans' own: a tenth and later are counted in one last row
const BACK := Color(0, 0, 0, 0.62)

var state # State, set by the owner
var _drawn_key := []
var _title: Font = Fonts.title()
var _body: Font = Fonts.body()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## What the panel shows, top to bottom: [{kind: "title" | "clan" | "quest" | "more", text, right, color}]. [] with nothing taken.
## `right` is what sits at the row's right edge (a clan's count, a request's tally).
static func rows(s) -> Array:
	var board: Array = Envoys.board(s)
	if board.is_empty():
		return []
	var bar: Dictionary = Envoys.table().bar
	var out := [{"kind": "title", "text": str(bar.title), "right": "", "color": Palette.MERCY}]
	var shown := 0
	var hidden := 0
	for clan in board:
		var color := Palette.of_species(str(Envoys.entry(str(clan.clan)).species))
		out.append({"kind": "clan", "text": str(clan.title), "right": str(bar.open) if clan.open else str(bar.count) % [int(clan.done), int(clan.of)], "color": color})
		for q in clan.quests:
			if shown >= MOST_QUESTS:
				hidden += 1
				continue
			shown += 1
			out.append({"kind": "quest", "text": str(q.label), "right": str(q.tally), "color": Palette.INK})
	if hidden > 0:
		out.append({"kind": "more", "text": str(bar.more) % hidden, "right": "", "color": Palette.DIM})
	return out


static func row_h(kind: String) -> float:
	return TITLE_H if kind == "title" else CLAN_H if kind == "clan" else QUEST_H


## How tall the panel is for these rows.
static func height_of(listed: Array) -> float:
	var h := PAD * 2.0
	for r in listed:
		h += row_h(str(r.kind))
	return h


func _process(_dt: float) -> void:
	if state == null:
		return
	var listed := rows(state)
	var key := [listed.map(func(r): return [r.text, r.right])]
	if key != _drawn_key:
		_drawn_key = key
		custom_minimum_size = Vector2(WIDTH, height_of(listed)) if not listed.is_empty() else Vector2.ZERO
		size = custom_minimum_size
		queue_redraw()


func _draw() -> void:
	if state == null:
		return
	var listed := rows(state)
	if listed.is_empty():
		return
	var panel := Rect2(Vector2.ZERO, Vector2(WIDTH, height_of(listed)))
	draw_rect(panel, BACK)
	draw_rect(panel.grow(-0.5), Palette.FAINT, false, 1.0)
	var y := PAD
	for r in listed:
		var h := row_h(str(r.kind))
		var quest: bool = r.kind in ["quest", "more"]
		var font := _body if quest else _title
		var px := QUEST_PX if quest else (TITLE_PX if r.kind == "title" else CLAN_PX)
		var base := y + h - 3.0
		var right_w := font.get_string_size(str(r.right), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x if str(r.right) != "" else 0.0
		var x := PAD + (8.0 if quest else 0.0)
		var room := WIDTH - PAD - x - (right_w + 6.0 if right_w > 0.0 else 0.0)
		draw_string(font, Vector2(x, base), str(r.text), HORIZONTAL_ALIGNMENT_LEFT, room, px, r.color, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL)
		if right_w > 0.0:
			draw_string(font, Vector2(WIDTH - PAD - right_w, base), str(r.right), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.MERCY if r.kind == "clan" and str(r.right) == str(Envoys.table().bar.open) else Palette.DIM)
		y += h
