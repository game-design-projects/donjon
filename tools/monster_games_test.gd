## The monsters' own games (docs/MONSTER_GAMES.md): which of its four attacks a monster fights with on a turn, the table that
## lists the games, and every game played whole by the same hands tools/minigames_test.gd plays the mini-games with (it is that
## test, run over the monster games): someone who knows the rule, the same hands 170 ms late, and nobody at all. A game is fair
## (sharp hands hardly hit, at every level), asks something (doing nothing is not playing it well, and costs at most four hits),
## is the same twice on a seed, asks more at level 5 and less at an easy pace.
##   godot --headless --path . -s res://tools/monster_games_test.gd -- nosave nosound [only=stuck,merge] [floor=1] [seeds=8]
extends "res://tools/minigames_test.gd"

const Attacks = preload("res://src/rules/attacks.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const Kinds = preload("res://src/rules/kinds.gd")
const MiniView = preload("res://src/view/mini_view.gd")


func _name() -> String:
	return "monster_games_test"


func _run() -> void:
	var asked := OS.get_cmdline_user_args() as PackedStringArray
	Flags.set_args(asked + PackedStringArray(BASE))
	_seeds = int(Flags.value("seeds")) if Flags.value("seeds") != "" else 8
	_only = Array(Flags.value("only").split(",", false)) if Flags.value("only") != "" else []
	var depth := int(Flags.value("floor")) if Flags.value("floor") != "" else 0
	if _only.is_empty():
		_the_games()
		_the_turns()
		_on_the_music()
	var ids := []
	for id in Stakes.monster_ids():
		var kind := str(Stakes.game(id).monster)
		if (_only.is_empty() or _only.has(id)) and (depth == 0 or int(Kinds.info(kind).depth) == depth):
			ids.append(id)
	_cards(ids)
	for id in ids:
		_a_game(id)
	_finish()


## Each game's WATCH card (rules/mini_demo.gd): its demo does it right, slips once and is hit, and goes round again, in a round
## of 3 to 20 s; and its tutorial hurts nobody.
func _cards(ids: Array) -> void:
	for id in ids:
		var demo = MiniDemo.make(id)
		var seen := []
		var hit_right := false
		var rights_at_slip := -1
		while demo.loops == 0 and demo.t < MiniDemo.MOST_MS * 3.0:
			var was: String = demo.phase
			var hits_before: int = demo.run.hits
			demo.play(TICK_MS / MiniDemo.SPEED)
			if demo.loops > 0:
				break
			if demo.phase != was:
				seen.append(demo.phase)
				if demo.phase == "slip":
					rights_at_slip = demo.rights if not demo.split else demo.right_goal
			if was == "right" and demo.run.hits > hits_before:
				hit_right = true
		var ok: bool = demo.run.level == 1 and seen.has("slip") and seen.has("after") and seen.find("slip") < seen.find("after") and not hit_right and rights_at_slip >= 1 and demo.loops == 1
		var round_s: float = demo.round_ms() / 1000.0
		print("monster_games_test: card %s: %d done right, then a slip (%s, seed %d), a round of %.1f s" % [id, rights_at_slip, demo.slip, demo.seed_value, round_s])
		_check(ok, "%s: its card's demo does it right, then slips and is hit, then starts again" % id)
		_check(round_s >= 3.0 and round_s <= 20.0, "%s: its demo's round takes %.1f s (3 to 20)" % [id, round_s])
		var run = DodgeRun.start(id, 1.0, false, 0, 0.0, {}, 0.6, {}, "", {"level": 1, "lead": 0.0, "tutorial": true})
		var rng := Rng.new(5)
		var t := 0.0
		while not run.is_over(t) and t < 12000.0:
			run.update(t, rng)
			t += TICK_MS
		_check(run.hits == 0, "%s: in its tutorial nothing hurts, even doing nothing" % id)


## Every game has a line in data/minigames.json, a name and its keys, a script, a bot and a picture, and belongs to the kind whose
## attacks name it; no game is anyone else's, and none is a mini-game too.
func _the_games() -> void:
	var genres: Dictionary = Content.table("encounter").genres
	var owners := {}
	for kind in Kinds.all():
		var list: Array = Kinds.info(kind).get("attacks", [])
		for g in list.slice(1):
			_check(not owners.has(g), "%s is %s's alone" % [g, kind])
			owners[g] = kind
	for id in Stakes.monster_ids():
		var line := Stakes.game(id)
		var ok: bool = genres.has(id) and str(genres[id].get("plain", "")) != "" and str(genres[id].get("keys", "")) != ""
		ok = ok and DodgeRun.MINI_GAMES.has(id) and MiniBot.BOTS.has(id) and MiniView.VIEWS.has(id) and DodgeRun.OWN_RULES.has(id)
		_check(ok, "%s has a name, its keys, a rule, a bot and a picture" % id)
		_check(str(genres[id].plain).length() <= 60 and str(genres[id].get("keys", "")).length() <= 30, "%s's rule and keys fit the hint line" % id)
		_check(str(owners.get(id, "")) == str(line.monster), "%s is played by the %s, whose attacks name it" % [id, line.monster])
		_check(not Stakes.is_mini(id), "%s is no mini-game a turn could pick" % id)
	for kind in Kinds.all():
		var list: Array = Kinds.info(kind).get("attacks", [])
		if not list.is_empty():
			_check(str(list[0]) == str(Kinds.info(kind).genre), "%s's first attack is its signature (%s)" % [kind, list[0]])


## Which of its four a monster fights with (rules/attacks.gd), turn by turn.
func _the_turns() -> void:
	var known: Dictionary = DodgeRun.MINI_GAMES
	_check(_order(4, -1, 6) == [0, 1, 2, 0, 1, 2], "at full health: the first three in order, then round them")
	_check(_order(4, 1, 8) == [0, 3, 1, 2, 0, 1, 2, 3], "its trump on the turn it is first cornered, then what it had not shown, then round all four")
	_check(_order(4, 4, 7) == [0, 1, 2, 0, 3, 0, 1], "cornered late: round all four after")
	_check(_order(1, -1, 3) == [0, 0, 0], "a kind with only its signature fights with it every turn")
	var testing := []
	for n in 8:
		testing.append(Attacks.index_on(4, n, -1, true))
	_check(testing == [0, 1, 2, 3, 0, 1, 2, 3], "in the test room: round all four")
	_check(Attacks.own_turn(0, 2) == 0 and Attacks.own_turn(2, 2) == 1 and Attacks.own_turn(4, 2) == 2 and Attacks.own_turn(3, 0) == 3, "a mini-game's turn is not one of its own")
	var m = Monster.make(Rng.new(3), Kinds.line("slime"), Vector2i.ZERO)
	var list := Attacks.list_of(m, known)
	_check(list[0] == "bullet" and list.size() >= 2, "a slime's list starts with its signature (%s)" % ", ".join(list))
	m.hp = m.max_hp
	m.turn = 0
	_check(Dodge.genre_on_turn(m, ["chess"], {"known": known, "forced": "2"}) == list[1], "attack=2 is its second")
	_check(Dodge.genre_on_turn(m, ["chess"], {"known": known, "forced": "stuck"}) == "stuck", "attack=<id> is that one")
	if list.size() >= 4:
		m.hp = m.max_hp / 2
		_check(Attacks.pick(m, 0, {"known": known}) == list[3], "at half health it brings out its trump")
		_check(Attacks.pick(m, 0, {"known": known, "mood": "friendly"}) == list[0], "unless it likes you")
	var old: Dictionary = m.to_dict()
	old.erase("cornered")
	_check(Monster.from_dict(old).cornered == -1, "a save from before the four loads with its trump not yet out")
	var champion = Monster.make(Rng.new(3), {"species": "dragon", "genre": "chess", "genres": ["chess", "bounce"], "hp": 40, "name": "X", "boss": true}, Vector2i.ZERO)
	champion.turn = 1
	_check(Dodge.genre_on_turn(champion, ["chess"], {"known": known}) == "bounce", "a champion still goes round its own list")


## The indices a monster with `count` attacks fights with over `turns` own turns, its trump first out on own turn `cornered`.
func _order(count: int, cornered: int, turns: int) -> Array:
	var out := []
	for n in turns:
		out.append(Attacks.index_on(count, n, cornered if n >= cornered or cornered < 0 else -1))
	return out


## DRUMS and ROCK's RHYTHM play to the fight's music (data/charts/, checked against the audio by tools/charts_test.py): RHYTHM's
## stomps land on the chart's notes, shown well ahead, and DRUMS judges a press by the music's clock, not the game's.
func _on_the_music() -> void:
	var chart: Dictionary = Content.table("charts/set-fight")
	var accents := {}
	for n in chart.levels["1"]:
		accents[roundi(float(n[0]))] = true
	var run = DodgeRun.start("rhythm", 1.0, false, 0, 0.0, {}, 0.72)
	run.music = {"track": "set-fight", "now_ms": 0.0, "now_t": 0.0}
	var rng := Rng.new(3)
	var t := 0.0
	var stomps := []
	while not run.is_over(t):
		run.music.now_ms = t # the music and the game's clock run together here
		run.music.now_t = t
		run.update(t, rng)
		for h in run.hazards:
			if not h.has("_seen"):
				h._seen = true
				stomps.append(h)
		t += TICK_MS
	var on := stomps.filter(func(h): return accents.has(roundi(float(h.music_ms))) and absf(float(h.hit) - float(h.music_ms)) <= 1.0)
	_check(stomps.size() >= 3 and on.size() == stomps.size(), "RHYTHM to the fight theme: every stomp lands on one of its accents (%d of %d)" % [on.size(), stomps.size()])
	_check(stomps.all(func(h): return float(h.hit) - float(h.warn) >= 300.0), "and shows at least 0.3 s before it does")
	# DRUMS: the music runs 80 ms ahead of the game's clock; a press when the note sounds counts, one when the game's clock says so
	var drums = DodgeRun.start("beats", 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 1, "lead": 0.0})
	drums.music = {"track": "set-fight", "now_ms": 80.0, "now_t": 0.0}
	drums.update(0.0, Rng.new(4))
	var first: Dictionary = drums.mem.notes[0]
	var lane: Vector2i = preload("res://src/rules/minigames/beats.gd").LANES[first.lane]
	var sounds_at: float = float(first.ms) - 80.0 # game time at which the music reaches the note
	drums.press(lane.x, lane.y, sounds_at)
	_check(first.state == 1, "DRUMS: a press when the note sounds (the music's clock) strikes it")
	var late = DodgeRun.start("beats", 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 1, "lead": 0.0})
	late.music = {"track": "set-fight", "now_ms": 400.0, "now_t": 0.0}
	late.update(0.0, Rng.new(4))
	var n2: Dictionary = late.mem.notes[0]
	var lane2: Vector2i = preload("res://src/rules/minigames/beats.gd").LANES[n2.lane]
	late.press(lane2.x, lane2.y, float(n2.ms) - 400.0 + 300.0) # 300 ms after it sounded: outside any window
	_check(n2.state == 0, "and one 0.3 s after it sounded does not")
