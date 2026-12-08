## High water (the tide's game, docs/MONSTER_GAMES.md): the tide rises and falls a few times and each high water is marked on the
## beach, a dot a wave along. The next wave is coming, and the beach beside it is empty: up and down slide a mark to the height
## you think it will reach, right sets it. The tide then shows its next high water: the mark on it is something done right, off
## it a hit; too slow to set it, a hit. Then another tide, if there is time. The highs follow a pattern, and a higher level hides
## a harder one in more waves: the same height again, a staircase, back and forth, three in a round, up and down.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const SHOWN := [3, 4, 4, 5, 5] # waves shown before the one to mark, by level
const KINDS := [["const", "step", "alt"], ["const", "step", "alt", "cycle"], ["step", "alt", "cycle", "step2"], ["step", "alt", "cycle", "step2", "bounce"], ["step2", "alt", "cycle", "bounce"]]
const WAVE_MS := [620.0, 600.0, 580.0, 560.0, 540.0] # one wave, by level, divided by tempo()
const WAVE_LEAST_MS := 340.0
const CHOOSE_MS := [3200.0, 3000.0, 2800.0, 2600.0, 2400.0] # to set the mark, divided by tempo()
const CHOOSE_LEAST_MS := 1500.0
const REVEAL_MS := 700.0 # the answering wave, and how long the beach stays as it is after it
const HIGHEST := 6
const LOW := 0.4 # low water, in squares up the box


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	print_verbose("highwater: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "next", "next": run.t0 + 150.0, "peaks": [], "answer": 3, "marker": 3, "chosen": 0,
		"good": false, "watch_from": 0.0, "choose_from": 0.0, "choose_by": 0.0, "reveal_at": -1e9, "owed": false, "charged": false}


static func wave_ms(run) -> float:
	return maxf(WAVE_LEAST_MS, WAVE_MS[run.level - 1] / run.tempo())


static func choose_ms(run) -> float:
	return maxf(CHOOSE_LEAST_MS, CHOOSE_MS[run.level - 1] / run.tempo())


## The highs of a tide: `n` shown and then the one to mark, from a pattern the level has.
static func pattern(level: int, rng: Rng) -> Array:
	var n: int = SHOWN[level - 1] + 1
	var kinds: Array = KINDS[level - 1]
	for tries in 100:
		var kind: String = kinds[rng.int_range(0, kinds.size() - 1)]
		var out := []
		match kind:
			"const":
				var a := rng.int_range(1, HIGHEST)
				for i in n:
					out.append(a)
			"step", "step2":
				var s := (1 if kind == "step" else 2) * (1 if rng.chance(0.5) else -1)
				var a := rng.int_range(1, HIGHEST)
				for i in n:
					out.append(a + s * i)
			"alt":
				var a := rng.int_range(1, HIGHEST)
				var b := rng.int_range(1, HIGHEST)
				if absi(a - b) < 2:
					continue
				for i in n:
					out.append(a if i % 2 == 0 else b)
			"cycle":
				var c := [rng.int_range(1, HIGHEST), rng.int_range(1, HIGHEST), rng.int_range(1, HIGHEST)]
				if c[0] == c[1] or c[1] == c[2] or c[0] == c[2]:
					continue
				for i in n:
					out.append(c[i % 3])
			"bounce":
				var a := rng.int_range(1, HIGHEST - 2)
				var shape := [0, 1, 2, 1]
				for i in n:
					out.append(a + shape[i % 4])
		if out.all(func(v): return v >= 1 and v <= HIGHEST):
			return out
	return [2, 4, 2, 4, 2, 4].slice(0, n)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	match mem.phase:
		"next":
			if t < mem.next:
				return
			var n: int = SHOWN[run.level - 1]
			if t + n * wave_ms(run) + 1100.0 > run.end_t - 100.0:
				mem.phase = "done"
				return
			var seq := pattern(run.level, mem.rng)
			mem.answer = seq.pop_back()
			print_verbose("highwater: highs %s, then %d" % [str(seq), mem.answer])
			mem.peaks = seq
			mem.watch_from = t
			mem.choose_from = t + n * wave_ms(run)
			mem.choose_by = mem.choose_from + choose_ms(run)
			mem.marker = 3
			mem.chosen = 0
			mem.phase = "watch"
		"watch":
			if t >= mem.choose_from:
				mem.phase = "choose"
				events.append({"type": "sound", "name": "tick"})
		"choose":
			if t >= mem.choose_by:
				_choose(run, t, 0, events) # too slow: nothing marked
		"reveal":
			if t >= float(mem.reveal_at) + REVEAL_MS:
				mem.phase = "next"
				mem.next = t
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs and mem.phase != "reveal":
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func _choose(run, t: float, height: int, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.chosen = height
	mem.reveal_at = t
	mem.good = height == mem.answer
	mem.phase = "reveal"
	if mem.good:
		run.win(events, 2, "good")
	elif events != null:
		run.hurt(t, events)
	else:
		mem.owed = true # a key's miss lands with the next update


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return true
	if d.y != 0:
		var to: int = clampi(int(mem.marker) - d.y, 1, HIGHEST)
		if to != mem.marker:
			mem.marker = to
			run.tell({"type": "sound", "name": "tick"})
	elif d.x > 0:
		_choose(run, t, int(mem.marker))
	return true
