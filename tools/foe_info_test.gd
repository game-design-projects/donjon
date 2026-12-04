## Existing monster challenge was already set by floor HP/pace scaling and clan elites; this checks what the player can read in the
## foe card and that its numbers match generated encounters. The rules are deliberately unchanged (#318).
extends "res://tools/test_base.gd"

const Clans = preload("res://src/rules/clans.gd")
const Flags = preload("res://src/utils/flags.gd")
const Flow = preload("res://src/game/flow.gd")
const Floors = preload("res://src/rules/floors.gd")
const FloorGen = preload("res://src/rules/floor_gen.gd")
const Kinds = preload("res://src/rules/kinds.gd")
const LocalMind = preload("res://src/mind/local_mind.gd")
const Rng = preload("res://src/utils/rng.gd")
const Tips = preload("res://src/view/tips.gd")


func _name() -> String:
	return "foe_info_test"


func _run() -> void:
	Flags.set_args(PackedStringArray(["nosave", "nosound", "no-wick"]))
	await _floor_level()
	_finish()


func _floor_level() -> void:
	var flow = Flow.new(Rng.new(318), LocalMind.new())
	await flow.new_run(false)
	var s = flow.state
	var foe = _ordinary_foe(s)
	var card := _foe_card(foe, s)
	var base_hp: int = int(Kinds.info(foe.kind).hp)
	_check("LEVEL B1F" in card and "baseline HP" in card and "Attack pace +0.00 from depth" in card,
		"B1F's foe card shows the baseline floor level and attack pace (%s)" % card)
	_check(foe.max_hp == FloorGen.roster_line(Kinds.line(foe.kind), Floors.plan(1)).hp and base_hp == foe.max_hp,
		"a B1F foe uses its kind's baseline HP (%d)" % foe.max_hp)

	await flow.next_floor()
	await flow.next_floor()
	s = flow.state
	foe = _ordinary_foe(s)
	card = _foe_card(foe, s)
	var expected_hp: int = int(FloorGen.roster_line(Kinds.line(foe.kind), Floors.plan(3)).hp)
	_check("LEVEL B3F" in card and "+24% HP this floor" in card and "Attack pace +0.12 from depth" in card,
		"B3F's foe card explains both existing depth effects (%s)" % card)
	_check(foe.max_hp == expected_hp and foe.max_hp > base_hp,
		"the deeper foe's actual HP is raised by its existing floor scale (%d vs %d)" % [foe.max_hp, base_hp])

	# Two slain Burrow members make it furious: its already-existing elites are sent on the next generated floor.
	s.reputation["burrow"] = -36.0
	await flow.next_floor()
	s = flow.state
	var elite = s.floor_map.monsters.filter(func(m): return m.elite and m.species == "slime").front()
	if elite == null:
		_check(false, "FURIOUS clan's generated elite is present for its info card")
		return
	card = _foe_card(elite, s)
	var elite_data: Dictionary = Clans.elite()
	var before_elite: int = int(FloorGen.roster_line(Kinds.line(elite.kind), Floors.plan(s.depth)).hp)
	var expected_elite_hp: int = roundi(float(before_elite) * float(elite_data.hp_scale))
	_check("LEVEL B4F" in card and "+36% HP this floor" in card and "Attack pace +0.18 from depth" in card,
		"B4F's elite card explains existing floor scaling (%s)" % card)
	_check("ELITE: +25% HP, +20% attack intensity,\n+1 damage per hit." in card,
		"an elite's info card names its existing HP, attack-intensity and hit-damage bonuses (%s)" % card)
	_check(elite.max_hp == expected_elite_hp and elite.max_hp > before_elite,
		"the generated elite's existing 25%% HP bonus changes its fight HP (%d vs %d)" % [elite.max_hp, before_elite])


func _ordinary_foe(s):
	return s.floor_map.monsters.filter(func(m): return not m.boss and not m.elite and not m.is_gone()).front()


func _foe_card(foe, s) -> String:
	var blocks: Array = Tips.foe_blocks(foe, [], 0, "", true, s)
	var lines := PackedStringArray()
	for block in blocks:
		if block.get("kind") == "text":
			lines.append(str(block.get("text", "")))
	return "\n".join(lines)
