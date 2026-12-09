## Slingshot (the pebbles' third): a hand takes hold of the edge of the box and draws a stone back, and a faint line swings
## across the box, ray by ray, looking for you. Then it stops. The line it stopped on goes bright, and a moment after the
## stone flies down the whole of it. Watch where the swing slows, and be off that line when it locks.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const AIM_MS := 300.0 # how long the line rests on each ray as it swings
const FIRE_WARN_MS := 540.0
const HIT_MS := 260.0
const REST_MS := 160.0
const ALIGNED := 0.9 # how often the hand is lined up with you


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0 + rng.int_range(0, 400)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var pivot := _pivot(run, rng)
	var rays := _rays(pivot)
	var lock := 0 # the ray that comes closest to you
	var best := 1 << 20
	for i in rays.size():
		var near := 1 << 20
		for p in rays[i].cells:
			near = mini(near, Kit.reach(p, run.soul))
		if near < best:
			best = near
			lock = i
	var from := 0 if lock >= rays.size() / 2 else rays.size() - 1 # it swings in from the end farther from the lock
	var way := 1 if lock >= from else -1
	var hold := Kit.warn(run, AIM_MS, 1)
	var hit := t
	var i := from
	var at := Dodge.index(pivot.x, pivot.y)
	while i != lock:
		hit += hold
		var r: Dictionary = rays[i]
		Kit.land(run, t, hit, Kit.cells_of(r.cells), 20.0, "aim", {"demo": true, "at": at, "mark": "hand", "mark_warn": true, "shows": hold})
		i += way
	var warn := Kit.warn(run, FIRE_WARN_MS, 1)
	var fire := hit + warn
	Kit.land(run, t, fire, Kit.cells_of(rays[lock].cells), HIT_MS, "rock", {"at": at, "mark": "hand", "mark_warn": true, "dir": rays[lock].dir, "shows": warn})
	run.mem.next = fire - Kit.ms(run, REST_MS, 100.0)
	print_verbose("slingshot: pivot %s, swings %d rays to lock on %s" % [pivot, absi(lock - from), rays[lock].dir])


## A square on the edge (not a corner) to pull from: lined up with you now and then.
static func _pivot(run, rng: Rng) -> Vector2i:
	var all := []
	var lined := []
	for c in Dodge.COLS:
		for r in Dodge.ROWS:
			if (c == 0 or r == 0 or c == Dodge.COLS - 1 or r == Dodge.ROWS - 1) and not ((c == 0 or c == Dodge.COLS - 1) and (r == 0 or r == Dodge.ROWS - 1)):
				var p := Vector2i(c, r)
				all.append(p)
				var d: Vector2i = run.soul - p
				if d != Vector2i.ZERO and (d.x == 0 or d.y == 0 or absi(d.x) == absi(d.y)):
					lined.append(p)
	return rng.pick(lined if not lined.is_empty() and rng.chance(ALIGNED) else all)


## The rays from `pivot` into the box, by angle: straight in, the two diagonals in, and the two along the edge.
static func _rays(pivot: Vector2i) -> Array:
	var inward := Vector2i(0, 1) if pivot.y == 0 else (Vector2i(0, -1) if pivot.y == Dodge.ROWS - 1 else (Vector2i(1, 0) if pivot.x == 0 else Vector2i(-1, 0)))
	var side := Vector2i(inward.y, inward.x) # along the edge
	var out := []
	for d in [-side, -side + inward, inward, side + inward, side]:
		var cells := Kit.ray(pivot + d, d)
		if not cells.is_empty():
			out.append({"dir": d, "cells": cells})
	return out
