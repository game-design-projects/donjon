## Maelstrom (the tide's trump): a pinwheel of water turns round the middle of the box, three arms of a twelfth of a turn each, a
## twelfth further round every step, and now and then it turns the other way. The arms' next places show ahead, so go round with
## them (staying just behind an arm) or cross the gaps. The eye of it is lit every third step.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const SECTORS := 12
const ARM_EVERY := 4 # sectors from one arm to the next (three arms)
const STEP_MS := 560.0
const LEAD_STEPS := 1.5
const TURN_AFTER := 7 # steps before it may turn round
const EYE := Vector2i(3, 3)


static func begin(run, rng: Rng) -> void:
	var sectors := []
	for i in SECTORS:
		sectors.append([])
	for r in Dodge.ROWS:
		for c in Dodge.COLS:
			var d := Vector2i(c, r) - EYE
			if d != Vector2i.ZERO:
				var angle := fposmod(atan2(float(d.y), float(d.x)), TAU)
				sectors[mini(int(floor(angle / (TAU / SECTORS) + 0.0001)), SECTORS - 1)].append(Dodge.index(c, r))
	run.mem = {"sectors": sectors, "n": rng.int_range(0, SECTORS - 1), "way": 1 if rng.chance(0.5) else -1, "steps": 0, "due": run.t0 + Kit.warn(run, STEP_MS * LEAD_STEPS, 2)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var step := Kit.ms(run, STEP_MS, 330.0)
	var lead := Kit.warn(run, step * LEAD_STEPS, 2)
	while run.mem.due - lead <= t:
		var cells := []
		for j in SECTORS / ARM_EVERY:
			cells.append_array(run.mem.sectors[posmod(run.mem.n + j * ARM_EVERY, SECTORS)])
		if run.mem.steps % 3 == 0:
			cells.append(Dodge.index(EYE.x, EYE.y))
		Kit.land(run, t, run.mem.due, cells, step, "wave", {"at": Dodge.index(EYE.x, EYE.y), "mark": "gear", "mark_warn": true})
		run.mem.n = posmod(run.mem.n + run.mem.way, SECTORS)
		run.mem.steps += 1
		if run.mem.steps % TURN_AFTER == 0 and rng.chance(0.5):
			run.mem.way = -run.mem.way
		run.mem.due += step
