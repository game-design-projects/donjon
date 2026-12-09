## Feint (the duelist's second): two lines warn at once, both through where you stand, a row and a column. One is a real
## blade, drawn in full squares with its piece at the end; the other is a feint, only a thin flickering line, and it never
## lands. Step along the feint, out of the real blade. Fierce, two pairs.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const EVERY_MS := 1100.0
const WARN_MS := 720.0
const HIT_MS := 280.0
const AIMED := 0.8 # how often the feint is the line through you as well (else it is a line elsewhere)
const FIERCE := 1.3


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 200.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	run.mem.next = t + Kit.ms(run, EVERY_MS, 800.0)
	var warn := Kit.warn(run, WARN_MS, 1)
	var pairs := 2 if Kit.speed(run) >= FIERCE else 1
	var used_rows := {}
	var used_cols := {}
	for p in pairs:
		var real_row := rng.chance(0.5)
		var soul: Vector2i = run.soul
		var real_at := soul.y if real_row else soul.x
		var other_at := soul.x if real_row else soul.y # the feint runs the other way
		if p > 0 or not rng.chance(AIMED):
			real_at = rng.int_range(0, Dodge.ROWS - 1 if real_row else Dodge.COLS - 1)
			other_at = rng.int_range(0, Dodge.COLS - 1 if real_row else Dodge.ROWS - 1)
		if (real_row and used_rows.has(real_at)) or (not real_row and used_cols.has(real_at)):
			continue
		(used_rows if real_row else used_cols)[real_at] = true
		var real := Dodge.row_cells(real_at) if real_row else Dodge.col_cells(real_at)
		var fake := Dodge.col_cells(other_at) if real_row else Dodge.row_cells(other_at)
		var piece: int = real[-1] if rng.chance(0.5) else real[0]
		Kit.land(run, t, t + warn, real, HIT_MS, "chess", {"glyph": "R", "at": piece})
		# the feint: a thin line that goes out where it would have landed, and never hurts
		Kit.land(run, t, t + warn, fake, 0.0, "chess", {"line": true, "demo": true, "dir": Vector2i(0, 1) if real_row else Vector2i(1, 0)})
		print_verbose("feint: real %s %d, feint %s %d" % ["row" if real_row else "column", real_at, "column" if real_row else "row", other_at])
