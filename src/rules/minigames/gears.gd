## Gears (the crusher's trump): two gears with four teeth turn beside you, each an eighth of a turn every beat: teeth along the
## rows and columns, then along the diagonals, then back. Their hubs always burn. Stay between the teeth, and move to the
## next gap as the teeth turn; the gears take turns, one in the position the other is not. The next beat's teeth show as the
## last ones land.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed from which the squares beside you clear only a moment before the teeth turn on them (Kit.squeeze_gap)
const HOT_EASE := 1.2 # its beat is a little longer on the hate route, where it squeezes
const SQUEEZE_MS := 320.0
const OPEN_MS := 800.0
const BEAT_MS := 560.0
const TURNS := 4
const REST_MS := 300.0
const TEETH := 2 # how far a tooth reaches
const TRIES := 12
const FIERCE := 1.3


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var beat := Kit.ms(run, BEAT_MS * (HOT_EASE if Kit.speed(run) >= HOT else 1.0), 380.0)
	var open := Kit.warn(run, OPEN_MS, 2)
	var gears := _gears(run, rng)
	var turns := TURNS if Kit.speed(run) < FIERCE else TURNS + 1
	var end := t + open + beat * turns
	for g in gears.size():
		var at: Vector2i = gears[g]
		var hub := Dodge.index(at.x, at.y)
		Kit.land(run, t, t + open, [hub], end - t - open, "wall", {"at": hub, "mark": "gear", "mark_warn": true})
		for n in turns:
			var plus: bool = (n + g) % 2 == 0
			var cells := []
			for d in (Kit.DIRS if plus else [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]):
				for j in range(1, TEETH + 1):
					cells.append_array(Kit.cells_of([at + d * j]))
			Kit.land(run, t, t + open + n * beat, cells, beat, "wall", {"shows": maxf(beat, 400.0)})
			if Kit.speed(run) >= HOT:
				Kit.hold(run, t, cells, t + open + n * beat - Kit.squeeze_gap(run, SQUEEZE_MS), "wall", 160.0)
	run.mem.next = end + Kit.ms(run, REST_MS, 200.0)
	print_verbose("gears: gears at %s, %d turns of %.0f ms" % [str(gears), turns, beat])


## Two gears: one with you on a line of its teeth (the soul is hit by every other turn), the other far from the first.
static func _gears(run, rng: Rng) -> Array:
	var best := []
	for i in TRIES:
		var d: Vector2i = rng.pick(Kit.DIRS) * rng.int_range(1, 2)
		if rng.chance(0.5):
			d = Vector2i(rng.pick([-1, 1]), rng.pick([-1, 1])) * rng.int_range(1, 2)
		var a: Vector2i = run.soul - d
		if not Dodge.in_box(a.x, a.y):
			continue
		var b: Vector2i = Vector2i(rng.int_range(0, Dodge.COLS - 1), rng.int_range(0, Dodge.ROWS - 1))
		if Kit.reach(a, b) < 4 or Kit.reach(b, run.soul) > 3:
			continue
		return [a, b]
	var a2 := Vector2i(clampi(run.soul.x - 1, 0, Dodge.COLS - 1), run.soul.y)
	return [a2]
