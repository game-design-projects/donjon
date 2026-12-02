extends "res://tools/test_base.gd"

const FloorGen = preload("res://src/rules/floor_gen.gd")
const Floors = preload("res://src/rules/floors.gd")
const Envoys = preload("res://src/rules/envoys.gd")
const Flow = preload("res://src/game/flow.gd")
const Investigation = preload("res://src/rules/investigation.gd")
const LocalMind = preload("res://src/mind/local_mind.gd")
const Living = preload("res://src/rules/living.gd")
const Monster = preload("res://src/rules/monster.gd")
const Rng = preload("res://src/utils/rng.gd")
const State = preload("res://src/game/state.gd")
const Talk = preload("res://src/game/stages/talk.gd")

func _name() -> String:
	return "investigation_test"

func _run() -> void:
	var ids := {}
	var valid := true
	for c in Investigation.clues():
		valid = valid and not ids.has(c.id) and int(c.floor) in range(1, 6) and c.source in ["object", "document", "observation"]
		ids[c.id] = true
	for c in Investigation.clues():
		for link in c.links:
			valid = valid and ids.has(link)
	_check(valid and ids.size() == 10, "authored sources, floors, and cross-references are consistent")
	var first = null
	for seed in [91, 7042, 10021]:
		var asked = State.new() # a fresh run on this seed: which requests each floor's askers carry (rules/envoys.gd `due`)
		asked.run_seed = seed
		for depth in range(1, 6):
			var plan := Floors.plan(depth)
			plan.biome = Floors.biome(seed, depth)
			plan.boss_at_exit = true
			plan.secrets = Floors.secrets(plan.biome)
			plan.items = true
			plan.lurkers = true
			plan.request = true
			plan.lore = true
			plan.envoys = Envoys.due(asked, depth)
			var f = FloorGen.generate(Rng.new(Floors.floor_seed(seed, depth)), plan)
			if seed == 91 and depth == 1:
				var repeated = FloorGen.generate(Rng.new(Floors.floor_seed(seed, depth)), plan)
				_check(repeated.evidence == f.evidence, "the same seed places the same records")
			if first == null:
				first = f
			var main: Dictionary = Investigation.for_floor(depth, "stairs")
			var side: Dictionary = Investigation.for_floor(depth, "quiet")
			var reachable: Dictionary = Investigation.walking_reach(f)
			_check(f.evidence.any(func(e): return e.id == main.id and e.cell == f.stairs and reachable.has(e.cell)), "seed %d B%d guaranteed record is on reachable stairs" % [seed, depth])
			_check(f.evidence.any(func(e): return e.id == side.id and reachable.has(e.cell)), "seed %d B%d exploration record is reachable" % [seed, depth])
	var s = State.new()
	s.floor_map = first
	s.cell = first.start
	_check(not Investigation.collect(s, "invented") and not Investigation.theory(s, "It happened", ["invented"]), "invented evidence cannot be collected or cited")
	_check(Investigation.collect(s, "crew_ledger") and Investigation.note(s, "crew_ledger", "A repeated name") and Investigation.theory(s, "Could the hall have moved?", ["crew_ledger"]), "collected records support player notes and linked theories")
	_check(Investigation.collect(s, "lore_1-warm") and Investigation.clue("lore_1-warm").source == "wall writing", "original wall writing is a valid journal source")
	_check(Investigation.revise(s, 0, "Perhaps the ledger was copied", ["crew_ledger", "lore_1-warm"]) and s.theories[0].links.size() == 2, "a player can revise a theory as evidence grows")
	_check(not Investigation.revise(s, 0, "A false link", ["wall_register"]), "revision cannot cite undiscovered evidence")
	s.theories.append({"text": "A forged claim", "links": ["wall_register"]})
	_check(Investigation.discuss_theory(Monster.new(), s, s.theories.size() - 1).is_empty(), "ACT cannot discuss a forged theory link")
	s.theories.pop_back()
	s.active_evidence = "crew_ledger"
	var old = State.from_dict(s.to_dict())
	_check(old != null and old.evidence == s.evidence and old.observations == s.observations and old.theories == s.theories and old.active_evidence == s.active_evidence, "journal survives a save")
	var bad := s.to_dict()
	bad.theories = [{"text": "I know", "links": ["wall_register"]}]
	_check(not State.is_playable(bad), "a save cannot introduce uncollected support for a theory")
	var crew := Monster.new()
	crew.species = "bandit"
	crew.name = "Magpie"
	crew.living = {"trust": 0.0, "resentment": 0.0, "emotions": {"fear": 0.0, "gratitude": 0.0, "hope": 0.0, "curiosity": 0.0, "shame": 0.0}, "memories": []}
	var stone := Monster.new()
	stone.species = "rock"
	stone.name = "Slate"
	stone.living = crew.living.duplicate(true)
	var join_before: float = Living.join(crew, 0.4)
	var known: Dictionary = Investigation.present(crew, s, "crew_ledger")
	var unknown: Dictionary = Investigation.present(stone, s, "crew_ledger")
	_check(float(known.effect) > float(unknown.effect) and str(known.line) != str(unknown.line), "Magpie and Slate interpret the same ledger differently")
	_check(crew.meters.friendliness > stone.meters.friendliness and float(crew.living.trust) > float(stone.living.trust), "evidence changes real social and relationship state")
	_check(Living.join(crew, 0.4) > join_before, "recognition raises the actual recruitment odds")
	var betrayed_crew := Monster.new()
	betrayed_crew.species = "bandit"
	betrayed_crew.name = "Magpie"
	betrayed_crew.living = {"trust": -20.0, "resentment": 45.0, "emotions": {}}
	_check(float(Investigation.present(betrayed_crew, s, "crew_ledger").effect) < 0.0, "the same Crew record is withheld after mistreatment")
	Investigation.collect(s, "fold_diagram")
	var frightened := Monster.new()
	frightened.species = "snake"
	frightened.name = "Sissel"
	frightened.living = {"trust": 0.0, "resentment": 0.0, "emotions": {"fear": 55.0}}
	_check("Do not make me watch" in str(Investigation.present(frightened, s, "fold_diagram").line), "fear changes whether a witness will discuss the fold")
	var coil := Monster.new()
	coil.species = "snake"
	coil.name = "Sissel"
	coil.living = stone.living.duplicate(true)
	var disputed: Dictionary = Investigation.present(coil, s, "crew_ledger")
	_check(float(disputed.effect) < 0.0 and float(coil.living.resentment) > 0.0, "Sissel disputes a Crew record and becomes less receptive")
	Investigation.collect(s, "lore_5-warm")
	var vex := Monster.new()
	vex.species = "dragon"
	vex.name = "VEXALITH"
	vex.living = stone.living.duplicate(true)
	_check("I cut a place for two" in str(Investigation.present(vex, s, "lore_5-warm").line), "Vexalith recognizes his Door without claiming what lies beyond")
	var prior: float = crew.meters.friendliness
	Investigation.present(crew, s, "crew_ledger")
	_check(crew.meters.friendliness == prior, "repeating the same record cannot farm trust")
	_check(Investigation.present(crew, s, "wall_register").is_empty(), "undiscovered records cannot be presented")
	_check(Investigation.mentioned(s, "show crew ledger") == "crew_ledger" and Investigation.mentioned(s, "show wall register") == "", "free speech uses only collected evidence")
	var legacy := s.to_dict()
	for key in ["evidence", "observations", "theories", "activeEvidence"]:
		legacy.erase(key)
	var restored = State.from_dict(legacy)
	_check(restored != null and restored.evidence.is_empty() and restored.theories.is_empty(), "an older save loads without invented discoveries")
	_check(Investigation.door_line(s) != Investigation.door_line(_informed(s)), "discoveries affect the final door without changing its gate")
	var mandatory = State.new()
	mandatory.evidence = ["paired_names", "wick_account", "fold_diagram"]
	_check(Investigation.door_line(mandatory) == "", "ordinary route endings retain their original words without optional investigation")
	await _act_path()
	_finish()

func _act_path() -> void:
	var flow = Flow.new(Rng.new(7042), LocalMind.new())
	await flow.new_run(false)
	var s = flow.state
	Investigation.collect(s, "crew_ledger")
	var m = s.floor_map.monsters[0]
	await flow.go("intro", {"foe": m})
	await flow.go("menu")
	await flow.go("act")
	var row := -1
	for i in s.menu.size():
		if s.menu[i].label == "PRESENT EVIDENCE":
			row = i
	_check(row >= 0, "collected evidence appears as a legal ACT command")
	if row >= 0:
		await flow.press(str(row + 1))
		_check(m.social.get("evidence_seen", []).has("crew_ledger") and s.stage in ["wait", "menu"], "ACT presentation enters the normal encounter pipeline")
		var saved = State.from_dict(s.to_dict())
		_check(saved != null and saved.floor_map.monsters[0].social.get("evidence_seen", []).has("crew_ledger"), "an individual remembers presented evidence across a save")
		var forged: Dictionary = s.to_dict()
		forged.evidence = []
		_check(not State.is_playable(forged), "a save cannot give a monster evidence the party never collected")
	var words_flow = Flow.new(Rng.new(7042), LocalMind.new())
	await words_flow.new_run(false)
	var words_state = words_flow.state
	Investigation.collect(words_state, "crew_ledger")
	var listener = words_state.floor_map.monsters[0]
	await words_flow.go("intro", {"foe": listener})
	await words_flow.go("menu")
	await words_flow.go("act")
	await words_flow.go("talk")
	await Talk.say(words_flow, "show crew ledger", {"question": 0.8, "other": 0.2})
	_check(listener.social.get("evidence_seen", []).has("crew_ledger"), "free-text SAY SOMETHING can present a collected record")
	var theory_flow = Flow.new(Rng.new(7042), LocalMind.new())
	await theory_flow.new_run(false)
	var theory_state = theory_flow.state
	Investigation.collect(theory_state, "crew_ledger")
	Investigation.theory(theory_state, "The names may have returned", ["crew_ledger"])
	var witness = theory_state.floor_map.monsters[0]
	await theory_flow.go("intro", {"foe": witness})
	await theory_flow.go("menu")
	await theory_flow.go("act")
	var theory_row := -1
	for i in theory_state.menu.size():
		if theory_state.menu[i].label == "DISCUSS THEORY":
			theory_row = i
	_check(theory_row >= 0, "a linked player theory appears as a legal ACT command")
	if theory_row >= 0:
		await theory_flow.press(str(theory_row + 1))
		_check(witness.social.get("evidence_seen", []).has("crew_ledger") and theory_state.stage in ["wait", "menu"], "theory discussion uses its collected support and the normal encounter turn")

func _informed(s):
	var informed = State.new()
	informed.evidence = s.evidence.duplicate()
	for id in ["paired_names", "wick_account", "fold_diagram", "vex_draft"]:
		Investigation.collect(informed, id)
	return informed
