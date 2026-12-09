## Tripwire (the pickpocket's third): wires lie across the box, short ones along rows and columns, shown as thin lines. Step on
## a wire and all of it snaps, from end to end, a moment later; it sets itself again after. And now and then a hand grabs at the
## square you stand on and two of those beside it, so you can't stay put: the way off it may be across a wire, and a second hand
## comes down on that square a moment after.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const WIRES := 2
const LENGTH := 4
const FAR_MS := 1.0e7 # an armed wire waits this long to snap, which it never does unless stepped on
const SNAP_WARN_MS := 560.0
const SNAP_HIT_MS := 300.0
const REARM_MS := 500.0
const GRAB_EVERY_MS := 1250.0
const GRAB_WARN_MS := 620.0
const GRAB_HIT_MS := 260.0
const GRAB_AGAIN_MS := 270.0


static func begin(run, rng: Rng) -> void:
	var wires := []
	var taken := {run.soul: true}
	for tries in 80:
		if wires.size() >= WIRES:
			break
		var rows := rng.chance(0.5)
		var along := rng.int_range(0, (Dodge.COLS if rows else Dodge.ROWS) - LENGTH)
		var lane := rng.int_range(0, (Dodge.ROWS if rows else Dodge.COLS) - 1)
		var pts := []
		var clear := true
		for i in LENGTH:
			var p := Vector2i(along + i, lane) if rows else Vector2i(lane, along + i)
			pts.append(p)
			for other in taken: # wires keep a square between them, and off your own
				if Kit.reach(p, other) <= 1:
					clear = false
		if clear and wires.is_empty(): # the first lies where you will step: within two or three squares of you
			clear = pts.any(func(p): return Kit.reach(p, run.soul) <= 3)
		if clear:
			for p in pts:
				taken[p] = true
			wires.append({"cells": Kit.cells_of(pts), "dir": Vector2i(1, 0) if rows else Vector2i(0, 1), "h": null, "arm": run.t0})
	run.mem = {"wires": wires, "last": Dodge.index(run.soul.x, run.soul.y), "grab": run.t0 + 700.0, "open": -1}
	print_verbose("tripwire: %d wires" % wires.size())


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var m: Dictionary = run.mem
	var here := Dodge.index(run.soul.x, run.soul.y)
	var warn := Kit.warn(run, SNAP_WARN_MS, 1)
	for w in m.wires:
		if w.h != null and t >= w.h.end:
			w.h = null
			w.arm = t + Kit.ms(run, REARM_MS, 250.0)
		if w.h == null and t >= w.arm:
			var before: int = run.hazards.size()
			run.add_hazard(t, w.cells, FAR_MS, SNAP_HIT_MS, "bolt", {"line": true, "dir": w.dir, "wire": true})
			if run.hazards.size() > before:
				w.h = run.hazards.back()
		elif w.h != null and w.h.hit > t + warn and here != m.last and w.cells.has(here): # you stepped on it
			var h: Dictionary = w.h
			h.warn = t
			h.hit = t + warn
			h.end = h.hit + SNAP_HIT_MS
			h.erase("line") # it is drawn as a wire while it waits, and as a snap once it goes
			h.at = w.cells[0]
			h.mark = "arrow"
			h.dir = w.dir
			h.mark_warn = true
			h.demo = h.hit < run.demo_until
			print_verbose("tripwire: a wire snaps in %.0f ms" % warn)
	m.last = here
	if t >= m.grab:
		var grab_warn := Kit.warn(run, GRAB_WARN_MS, 1)
		var cells := _grab(run, rng, t + grab_warn)
		if cells.is_empty():
			m.grab = t + 100.0 # something else is landing beside you: it waits
			return
		m.grab = t + Kit.ms(run, GRAB_EVERY_MS, 800.0) * (0.85 + 0.3 * rng.real())
		Kit.land(run, t, t + grab_warn, cells, GRAB_HIT_MS, "chess", {"at": here, "mark": "hand", "mark_warn": true})
		var open: int = run.mem.open
		if open >= 0: # and a second hand, a moment after, on the square it left open
			Kit.land(run, t, t + grab_warn + Kit.ms(run, GRAB_AGAIN_MS, 240.0), [open], GRAB_HIT_MS, "chess", {"at": open, "mark": "hand", "mark_warn": true})


## The square you stand on and up to two of those beside it, leaving one beside it that nothing else is landing on around then
## (to step to), a square on a wire if there is one: that is the way off. [] when there is none.
static func _grab(run, rng: Rng, hit: float) -> Array:
	run.mem.open = -1
	var free := []
	var wired := []
	for d in Kit.DIRS:
		var c: Vector2i = run.soul + d
		var k := Dodge.index(c.x, c.y)
		if Dodge.in_box(c.x, c.y) and not run.blocked.has(k) and not Kit.busy(run, k, hit - 300.0, hit + GRAB_HIT_MS + 300.0):
			free.append(c)
			if run.mem.wires.any(func(w): return w.cells.has(k)):
				wired.append(c)
	var here := Dodge.index(run.soul.x, run.soul.y)
	if free.is_empty() or Kit.busy(run, here, hit - 300.0, hit + GRAB_HIT_MS + 300.0):
		return []
	rng.shuffle(free)
	var open: Vector2i = rng.pick(wired) if not wired.is_empty() else free[0]
	run.mem.open = Dodge.index(open.x, open.y)
	var cells := [here]
	for c in free:
		if c != open and cells.size() < 3:
			cells.append(Dodge.index(c.x, c.y))
	return cells
