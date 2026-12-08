## The games (#320, docs/GAMES.md), shared ones and every kind's own: the rule that picks one and says what it asks
## (rules/stakes.gd, rules/attacks.gd), which of its four a monster fights with on a turn, DRUMS and RHYTHM on the fight's music,
## every game's card, and every game played whole by someone who knows its rule (src/rules/mini_bot.gd), by the same hands a
## little late, and by nobody at all. `floor=N` takes only the games from floor N (the table's checks go with floor 1), so
## the suite can be run a floor at a time.
##   every game   has a name, a rule in plain words, a file, a floor it comes from and a tone
##   it lasts     between LEAST_MS and MOST_MS, at any level and pace
##   the card     nothing comes and no key counts while the card that names it is up
##   it is fair   the one who knows the rule is hardly hit at level 1, and can still play level 5
##   it asks      doing nothing never counts as played well, and never costs more than IDLE_HITS hits
##   it holds     the same seed plays the same game twice
##   it scales    late hands do no better at level 5 than at level 1, and no worse at an easy pace than a hard one
## It prints a line a game and level: hits a dodge for the sharp hands, the late ones and nobody, and how long it ran.
##   godot --headless --path . -s res://tools/minigames_test.gd -- nosave nosound [only=beats,guard] [floor=N] [seeds=8]
extends "res://tools/test_base.gd"

const Attacks = preload("res://src/rules/attacks.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const Kinds = preload("res://src/rules/kinds.gd")
const Clans = preload("res://src/rules/clans.gd")
const Content = preload("res://src/rules/content.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const Flags = preload("res://src/utils/flags.gd")
const Flow = preload("res://src/game/flow.gd")
const LocalMind = preload("res://src/mind/local_mind.gd")
const MiniBot = preload("res://src/rules/mini_bot.gd")
const MiniDemo = preload("res://src/rules/mini_demo.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Monster = preload("res://src/rules/monster.gd")
const Rng = preload("res://src/utils/rng.gd")
const Stakes = preload("res://src/rules/stakes.gd")
const State = preload("res://src/game/state.gd")

const TICK_MS := 16.0
const PRESS_GAP_MS := 90.0 # the fastest hands: eleven presses a second
const LATE_MS := 170.0 # how late the late hands press what they meant to
const LEAD_MS := 500.0
const LEAST_MS := 2500.0
const MOST_MS := 9500.0
const IDLE_HITS := 4 # the most a game may cost someone who never touches a key
const BOSS_SHARP_HITS := 1.25 # what someone who knows the rule may take at level 5 in a champion's fight
const SHARP := [[1, 0.72, 0.25], [3, 0.85, 0.5], [5, 1.0, 1.0]] # level, pace, the most hits a dodge the sharp hands may take
const BASE := ["nosave", "nosound"]
const REPLACED := ["echo", "freeze", "sigils"] # mini-games the table dropped (ECHO, HOT AND COLD, SIGILS); their scripts stay beside the rest

var _seeds := 8


## Gets SHUFFLE wrong on purpose: the opposite of every arrow the bot would press (a stand-in for a bot's own `slip`).
class WrongShuffle:
	static var asked := 0

	static func slip(run, t: float) -> String:
		asked += 1
		return {"up": "down", "down": "up", "left": "right", "right": "left"}.get(MiniBot.key(run, t), "")
var _only: Array = []
var _floor := 0 # floor=N: only the games from floor N


func _name() -> String:
	return "minigames_test"


func _watchdog_s() -> int:
	return 170 # a floor's games, each played whole many times over


## Whether game `id` is one this run plays: named by `only=`, and from the floor `floor=` asks for.
func _in_shard(id: String) -> bool:
	return (_only.is_empty() or _only.has(id)) and (_floor == 0 or int(Stakes.game(id).from) == _floor)


func _run() -> void:
	var asked := OS.get_cmdline_user_args() as PackedStringArray
	Flags.set_args(asked + PackedStringArray(BASE))
	_seeds = int(Flags.value("seeds")) if Flags.value("seeds") != "" else 8
	_only = Array(Flags.value("only").split(",", false)) if Flags.value("only") != "" else []
	_floor = int(Flags.value("floor")) if Flags.value("floor") != "" else 0
	if _only.is_empty() and _floor <= 1:
		_the_table()
		_the_kinds()
		_the_turns()
		_on_the_music()
		await _the_stakes()
		_the_run()
	if _only.is_empty():
		_the_cards()
	for id in Stakes.ids():
		if _in_shard(id):
			_a_game(id)
	_finish()


# ---------------------------------------------------------------- the table and the rule

## A kind's own games (docs/GAMES.md): each kind's `attacks` are its signature and then games of the one table, the table's row
## names that kind as their `monster` (and from its floor), a game is no other kind's, and every game, shared or a kind's own,
## has a rule, a bot and a picture, and keys in the hint line. A shared turn never brings a kind's own.
func _the_kinds() -> void:
	var genres: Dictionary = Content.table("encounter").genres
	var owners := {}
	for kind in Kinds.all():
		var list: Array = Kinds.info(kind).get("attacks", [])
		if not list.is_empty():
			_check(str(list[0]) == str(Kinds.info(kind).genre), "%s's first attack is its signature (%s)" % [kind, list[0]])
		for g in list.slice(1):
			_check(not owners.has(g), "%s is %s's alone" % [g, kind])
			owners[g] = kind
			_check(Stakes.owner(str(g)) == kind and int(Stakes.game(str(g)).from) == int(Kinds.info(kind).depth), "%s is in the table as the %s's own, from its floor" % [g, kind])
	for id in Stakes.ids():
		var ok: bool = genres.has(id) and str(genres[id].get("keys", "")) != "" or Stakes.owner(id) == ""
		ok = ok and DodgeRun.MINI_GAMES.has(id) and MiniBot.has(id) or not DodgeRun.OWN_RULES.has(id)
		_check(ok, "%s has a rule, keys and a bot" % id)
		if Stakes.owner(id) != "":
			_check(MiniView.VIEWS.has(id) and str(owners.get(id, "")) == Stakes.owner(id), "%s has a picture and is in the %s's attacks" % [id, Stakes.owner(id)])
	_check(Stakes.shared().all(func(g): return Stakes.owner(str(g.id)) == ""), "a shared turn brings only shared games (%d of %d)" % [Stakes.shared().size(), Stakes.ids().size()])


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



func _the_table() -> void:
	var genres: Dictionary = Content.table("encounter").genres
	var ids := Stakes.ids()
	_check(ids.size() >= 16, "there are many mini-games (%d)" % ids.size())
	var kinds := {}
	for id in ids:
		var g := Stakes.game(id)
		kinds[g.kind] = true
		_check(genres.has(id) and genres[id].has("name") and genres[id].has("plain"), "%s has a name and a rule in plain words" % id)
		_check(DodgeRun.MINI_GAMES.has(id), "%s has a file of its own" % id)
		_check(int(g.from) >= 1 and int(g.from) <= 5 and ["play", "test"].has(g.tone), "%s comes from a floor and has a tone" % id)
		_check(str(genres[id].plain).length() <= 60 and str(genres[id].get("keys", "")).length() <= 30, "%s's rule and keys fit the hint line" % id)
	_check(kinds.size() >= 10, "of many kinds (%d)" % kinds.size())
	_check(Stakes.table().games.filter(func(g): return int(g.from) == 1).size() >= 5, "the first floor has enough of them to tell apart")
	for id in DodgeRun.OWN_RULES:
		_check(ids.has(id) or REPLACED.has(id), "%s, a game with a rule of its own, is in the table or was replaced there (docs/GAMES.md)" % id)
	for id in REPLACED:
		_check(not ids.has(id) and DodgeRun.MINI_GAMES.has(id) and MiniBot.has(id) and MiniView.VIEWS.has(id), "%s was replaced in the table (docs/GAMES.md) and its script, bot and picture are kept" % id)


func _the_stakes() -> void:
	var flow = Flow.new(Rng.new(13), LocalMind.new())
	await flow.new_run()
	var s = flow.state
	var m = Monster.given({"species": "snake", "genre": "shadow", "hp": 22}, Vector2i.ZERO, "TESTER", [], {"friendliness": 20.0, "anger": 10.0, "fear": 10.0})
	m.turn = 0
	_check(not Stakes.turn(m), "a fight opens with the monster's own attack")
	m.turn = 1
	_check(Stakes.turn(m), "and its second is a mini-game")
	_check(s.rotate_mini_games and Stakes.is_mini(s.genre_of(m)), "the run brings one on that turn (%s)" % s.genre_of(m))
	m.turn = 0
	_check(not Stakes.is_mini(s.genre_of(m)), "and the monster's own on the others")

	m.turn = 1
	s.depth = 1
	s.mini_played = []
	var first := Stakes.pick(s, m)
	_check(first == Stakes.pick(s, m), "the same run, monster and turn pick the same game")
	_check(int(Stakes.game(first).from) == 1, "the first floor only brings its own (%s)" % first)
	s.depth = 5
	var seen := {}
	var repeated := false
	for i in Stakes.shared().size():
		m.turn = 1 + 2 * i
		var id := Stakes.pick(s, m)
		repeated = repeated or (not s.mini_played.is_empty() and s.mini_played.back() == id)
		seen[id] = true
		Stakes.learn(s, id, 1, true)
	_check(seen.size() == Stakes.shared().size(), "a run plays every shared game before any twice (%d of %d)" % [seen.size(), Stakes.shared().size()])
	_check(not repeated, "and never the same one twice running")

	var picked: Dictionary = Stakes.chosen(4) # what a test room stand is played for: the level picked, and nothing else (#341)
	_check(picked.level == 4 and picked.prize == 0 and picked.watch and not picked.tutorial and picked.why.is_empty(), "a game picked in the test room is the level picked and nothing else, with its card")
	_check(Stakes.chosen(0).level == 1 and Stakes.chosen(9).level == Stakes.LEVELS, "whatever the level asked for, it is one of the five")
	var taught: Dictionary = Stakes.chosen(4, true)
	_check(taught.tutorial and taught.level == 1 and taught.watch, "its tutorial is level 1, with its card")
	s.mini_played = []
	s.mini_skill = 0.0
	s.depth = 1
	s.reputation = {}
	var plain: Dictionary = Stakes.level(s, m, false, "magnet")
	_check(plain.level == 1 and plain.prize == 0 and plain.why.is_empty(), "a first mini-game on the first floor is level 1, with nothing to say why")
	s.depth = 5
	var deep_floor: Dictionary = Stakes.level(s, m, false)
	_check(deep_floor.level == 3, "the last floor's is level 3")
	_check(deep_floor.why.has("B5F: THE FLOOR ADDS 2.0 LEVELS"), "the card says how much the floor adds")
	_check(Stakes.level(s, m, true).level == 2 and Stakes.level(s, m, true).why.has("EASY DODGE"), "EASY DODGE takes a level off, and says so")
	s.mini_skill = 2.0
	_check(Stakes.level(s, m, false).level == 5 and not Stakes.level(s, m, false).why.is_empty(), "clean hands raise it, and the card says so")
	s.mini_skill = -1.0
	_check(Stakes.level(s, m, false).level == 2, "hands that are hit lower it")
	s.mini_skill = 0.0
	s.depth = 1
	s.reputation[Clans.of("snake")] = -40.0
	var hated: Dictionary = Stakes.level(s, m, false)
	_check(hated.level == 2 and str(hated.why[0]).contains("FURIOUS"), "a clan you have made furious asks more of you: %s" % str(hated.why))
	_check(Stakes.tone(s, m) == "test", "and brings a test")
	s.reputation[Clans.of("snake")] = 65.0
	var liked: Dictionary = Stakes.level(s, m, false)
	_check(liked.level == 1 and liked.prize == 1 and str(liked.why[0]).contains("COUNTS 2"), "a clan that trusts you plays for more: %s" % str(liked.why))
	_check(Stakes.tone(s, m) == "play", "and brings a game")
	s.reputation = {}
	m.meters.anger = 80.0
	_check(Stakes.level(s, m, false).raw > plain.raw, "an angry monster asks more")
	m.meters.anger = 10.0
	m.meters.fear = 80.0
	_check(Stakes.level(s, m, false).raw < plain.raw, "a frightened one less")
	m.meters.fear = 10.0
	s.depth = 5
	s.mini_skill = 2.0
	s.reputation[Clans.of("snake")] = -80.0
	_check(Stakes.level(s, m, false).level == Stakes.LEVELS, "and it never goes over %d" % Stakes.LEVELS)
	s.reputation = {}

	s.mini_skill = 0.0
	s.mini_played = []
	_check(Stakes.learn(s, "magnet", 0, true) > 0.0, "a mini-game with no hit in it raises what the next ones ask")
	_check(Stakes.learn(s, "magnet", 0, false) == 0.0, "one left unplayed does not")
	_check(Stakes.learn(s, "magnet", 1, true) < 0.0 and Stakes.learn(s, "magnet", 3, true) < 0.0, "hits lower it")
	for i in 20:
		Stakes.learn(s, "magnet", 0, true)
	_check(s.mini_skill == float(Stakes.table().level.skill.most), "it tops out (%.1f)" % s.mini_skill)
	var card: Dictionary = Stakes.level(s, m, false, "magnet")
	_check(card.watch and card.guard == float(Stakes.table().card.guard_ms) and card.lead == float(Stakes.table().card.zoom_ms), "every mini-game has a card that waits for a key, deaf for its first %d ms" % int(card.guard))
	s.depth = 2
	var saved: Dictionary = s.to_dict()
	var back = State.from_dict(JSON.parse_string(JSON.stringify(saved)))
	_check(back != null and back.mini_skill == s.mini_skill and back.mini_played == s.mini_played, "a save keeps your hands and the games played")
	saved.miniSkill = 99
	saved.miniPlayed = ["magnet", "nonsense", 7]
	var mended = State.from_dict(JSON.parse_string(JSON.stringify(saved)))
	_check(mended != null and mended.mini_skill == float(Stakes.table().level.skill.most) and mended.mini_played == ["magnet"], "and a save's nonsense is mended")


## The card of every game (#341): a demo on a script, played right and then got wrong until the game's own hit lands, round and
## round; the card waits for a key however long that takes, takes none in its first moments, and the first time a game is met
## none before its demo has played one whole round. A first-time player's go costs nothing and shows nothing over the game.
func _the_cards() -> void:
	var unscripted := []
	for id in Stakes.ids():
		if not _in_shard(id):
			continue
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
		if not ok:
			unscripted.append(id)
		var round_s: float = demo.round_ms() / 1000.0
		print("minigames_test: card %s: %d done right, then a slip (%s, seed %d%s), a round of %.1f s" % [id, rights_at_slip, demo.slip, demo.seed_value, ", two goes" if demo.split else "", round_s])
		_check(round_s >= 3.0 and round_s <= 20.0, "%s: its demo's round takes %.1f s, long enough to read and short enough to wait for" % [id, round_s])
		var run = DodgeRun.start(id, 1.0, false, 0, 0.0, {}, 0.6, {}, "", {"level": 1, "lead": 0.0, "tutorial": true})
		var rng := Rng.new(5)
		var idle := 0
		var t := 0.0
		while not run.is_over(t) and t < 12000.0:
			for e in run.update(t, rng):
				idle += 1 if e.type == "hurt" else 0
			t += TICK_MS
		_check(idle == 0 and run.hits == 0 and not run.hurt(t + 1.0e6) and run.hits == 0, "%s: in its tutorial nothing hurts, even doing nothing" % id)
	_check(unscripted.is_empty(), "every card's demo does it right, then slips and is hit, then starts again (%s)" % str(unscripted))

	# a game whose mistakes the usual slips don't make gives its bot `slip(run, t)`, tried first (a stand-in here: shuffle slid wrong)
	MiniDemo.stand_ins["shuffle"] = WrongShuffle
	MiniDemo.forget("shuffle")
	var own: Dictionary = MiniDemo.plan("shuffle")
	var by_own = MiniDemo.make("shuffle")
	var own_hit := false
	while by_own.loops == 0:
		by_own.play(TICK_MS / MiniDemo.SPEED)
		own_hit = own_hit or by_own.phase == "after"
	_check(own.slip == "own" and own_hit and WrongShuffle.asked > 0, "a bot's own slip(run, t) is the demo's mistake when it has one (%s, asked %d times)" % [str(own), WrongShuffle.asked])
	MiniDemo.stand_ins.erase("shuffle")
	MiniDemo.forget("shuffle")
	_check(MiniDemo.plan("shuffle").slip != "own", "and without one the usual slips are tried")

	# the card waits: an hour of nothing is still the card, with nothing come and no key counted
	var stakes: Dictionary = Stakes.chosen(2)
	var run = DodgeRun.start("beats", 1.0, false, 0, 1000.0, {}, 1.0, {}, "", stakes)
	var span: float = run.end_t - run.t0
	var rng := Rng.new(3)
	var t := 1000.0
	var came := 0
	while t < 1000.0 + 3600.0 * 1000.0:
		came += run.update(t, rng).size()
		t += 5000.0
	came += run.update(t, rng).size()
	run.press(1, 0, t)
	_check(run.watching and came == 0 and run.hazards.is_empty() and run.pressed_at < 0.0 and not run.is_over(t) and run.t0 > t, "the card never goes by itself: after an hour it still waits, nothing has come and no key counted")
	_check(absf(run.end_t - run.t0 - span) < 0.01, "and the game it waits for is still whole (%.0f ms of %.0f)" % [run.end_t - run.t0, span])
	# its first moments are deaf
	var fresh = DodgeRun.start("guard", 1.0, false, 0, 500.0, {}, 1.0, {}, "", Stakes.chosen(1))
	var deaf: float = float(Stakes.table().card.guard_ms)
	_check(not fresh.can_go(500.0) and not fresh.can_go(500.0 + deaf - 1.0) and fresh.can_go(500.0 + deaf), "a key in the card's first %d ms is not taken; one after is" % int(deaf))
	fresh.go(500.0 + deaf + 100.0)
	_check(not fresh.watching and fresh.t0 == 500.0 + deaf + 100.0 + fresh.lead and not fresh.can_go(fresh.t0), "a key sends it: the game starts once the screen has grown into the box (%.0f ms)" % fresh.lead)
	var after := 0
	t = fresh.t0
	while t < fresh.t0 + 3000.0:
		fresh.update(t, rng)
		after += fresh.hazards.size() + (1 if fresh.begun else 0)
		t += TICK_MS
	_check(after > 0, "and then the game comes")
	# the first look waits for one whole round of the demo
	var first = DodgeRun.start("shuffle", 1.0, false, 0, 0.0, {}, 0.6, {}, "", Stakes.teach(Stakes.chosen(1)))
	first.demo = MiniDemo.make("shuffle")
	t = 0.0
	var early := false
	while first.demo.loops == 0:
		early = early or first.can_go(t)
		first.update(t, rng)
		first.demo.play(TICK_MS)
		t += TICK_MS
	_check(first.first_look and not early and first.can_go(t), "the first time a game is met its card takes no key until its demo has played one whole round (%.1f s), then it does" % (t / 1000.0))
	var again = DodgeRun.start("shuffle", 1.0, false, 0, 0.0, {}, 1.0, {}, "", Stakes.chosen(1))
	again.demo = MiniDemo.make("shuffle")
	_check(not again.first_look and again.can_go(deaf), "after that, a key is taken as soon as the card's first moments are past")


func _the_run() -> void:
	var run = DodgeRun.start("gates", 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 4, "why": ["A"], "prize": 2, "lead": 600.0})
	_check(run.level == 4 and run.prize == 2 and run.t0 == 600.0, "a run knows its level, its prize and when its card goes")
	_check(run.speed() > DodgeRun.start("gates", 1.0, false, 0, 0.0, {}, 1.0).speed(), "a higher level runs faster")
	var still = DodgeRun.start("gates", 1.0, false, 0, 0.0, {}, 1.0)
	still.next_t = 1e9
	still.add_hazard(0.0, [still.soul.y * 7 + still.soul.x], 100.0, 400.0, "cold", {"rule": "still"})
	var rng := Rng.new(1)
	_check(not still.update(200.0, rng).any(func(e): return e.type == "hurt"), "a thing to stand still for spares someone who does")
	still.press(0, 0, 250.0)
	_check(still.update(260.0, rng).any(func(e): return e.type == "hurt"), "and hurts someone who touches a key while it is on them")
	var hot = DodgeRun.start("gates", 1.0, false, 0, 0.0, {}, 1.0)
	hot.next_t = 1e9
	hot.add_hazard(0.0, [hot.soul.y * 7 + hot.soul.x, hot.soul.y * 7 + hot.soul.x + 1], 100.0, 400.0, "hot", {"rule": "moving"})
	hot.press(1, 0, 90.0)
	_check(not hot.update(200.0, rng).any(func(e): return e.type == "hurt"), "a thing to keep moving through spares someone who just stepped")
	_check(hot.update(460.0, rng).any(func(e): return e.type == "hurt"), "and hurts someone who has stopped")
	var guarded = DodgeRun.start("gates", 1.0, false, 0, 0.0, {"slime": true}, 1.0)
	_check(not guarded.hurt(10.0) and not guarded.hurt(20.0), "a game's own hit is taken by the slime's charm, which leaves you a moment")
	_check(guarded.hurt(800.0) and not guarded.hurt(900.0) and guarded.hits == 1, "the next one lands, and leaves you a moment too")
	guarded.win(null, 2)
	guarded.win(null, 2)
	var told: Array = guarded.update(1000.0, rng)
	_check(guarded.wins == 2 and told.filter(func(e): return e.type == "star").size() == 1, "and things done right add up to a prize")


# ---------------------------------------------------------------- every game, played

func _a_game(id: String) -> void:
	for level in [1, 3, 5]:
		for pace in [0.55, 1.0]:
			var r := _play(id, level, pace, 3, "sharp")
			_check(r.ms >= LEAST_MS and r.ms <= MOST_MS, "%s lasts %d ms at level %d, pace %.2f (%d to %d)" % [id, r.ms, level, pace, LEAST_MS, MOST_MS])
	var carded = DodgeRun.start(id, 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 3, "lead": LEAD_MS})
	var card_rng := Rng.new(2)
	var early: Array = carded.update(LEAD_MS - 100.0, card_rng)
	carded.press(1, 0, LEAD_MS - 50.0)
	_check(early.is_empty() and carded.hazards.is_empty() and carded.pressed_at < 0.0, "%s waits for its card: nothing comes, and no key counts" % id)

	for row in SHARP:
		var sharp := _many(id, row[0], row[1], "sharp")
		_check(sharp.hits <= row[2], "%s: someone who knows the rule takes %.2f hits a dodge at level %d (at most %.2f)" % [id, sharp.hits, row[0], row[2]])
		if row[0] == 1:
			_check(sharp.done >= _seeds - 1, "%s: and does what it asks at level 1 (%d of %d dodges)" % [id, sharp.done, _seeds])
	var idle_low := _many(id, 1, 0.72, "idle")
	_check(idle_low.clean_and_done <= 2 or not DodgeRun.OWN_RULES.has(id) and id != "fuses", "%s: doing nothing is not playing it well (%d of %d dodges were)" % [id, idle_low.clean_and_done, _seeds])
	var idle_high := _many(id, 5, 1.0, "idle")
	_check(idle_high.worst <= IDLE_HITS, "%s: doing nothing costs at most %d hits, even at level 5 (%d)" % [id, IDLE_HITS, idle_high.worst])
	# a champion's fight is longer and a fifth faster: the game is still one to play, and still not one to lose whole
	var boss_sharp := _many(id, 5, 1.0, "sharp", true)
	var boss_idle := _many(id, 5, 1.0, "idle", true)
	_check(boss_sharp.hits <= BOSS_SHARP_HITS, "%s: someone who knows the rule takes %.2f hits a dodge at level 5 against a champion (at most %.2f)" % [id, boss_sharp.hits, BOSS_SHARP_HITS])
	_check(boss_idle.worst <= IDLE_HITS, "%s: doing nothing costs at most %d hits against a champion (%d)" % [id, IDLE_HITS, boss_idle.worst])
	var a := _play(id, 3, 0.85, 4242, "sharp")
	var b := _play(id, 3, 0.85, 4242, "sharp")
	_check(a == b, "%s is the same game twice on one seed" % id)
	var late_low := _many(id, 1, 0.85, "late")
	var late_high := _many(id, 5, 0.85, "late")
	_check(late_high.cost >= late_low.cost, "%s asks more at level 5 than at level 1 (late hands: %.2f, %.2f)" % [id, late_high.cost, late_low.cost])
	var late_easy := _many(id, 3, 0.55, "late")
	var late_hard := _many(id, 3, 1.0, "late")
	_check(late_easy.cost <= late_hard.cost, "%s asks less at an easy pace (late hands: %.2f, %.2f)" % [id, late_easy.cost, late_hard.cost])
	for level in [1, 3, 5]:
		var pace: float = SHARP[(level - 1) / 2][1]
		var sharp := _many(id, level, pace, "sharp")
		var late := _many(id, level, pace, "late")
		var idle := _many(id, level, pace, "idle")
		print("minigames_test: table %-8s L%d pace %.2f | sharp %.2f hits, %.1f right | late %.2f hits, %.1f right | idle %.2f hits | %d ms" % [id, level, pace, sharp.hits, sharp.wins, late.hits, late.wins, idle.hits, sharp.ms])
	if DodgeRun.start(id, 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 1}).taps or _taps(id):
		var held = DodgeRun.start(id, 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 1})
		held.update(400.0, Rng.new(5))
		held.press(1, 0, 410.0, true, true)
		_check(held.pressed_at < 0.0, "%s counts presses: a held key says nothing more" % id)


## Whether the game sets itself to count presses once it has begun.
func _taps(id: String) -> bool:
	var run = DodgeRun.start(id, 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 1})
	run.update(400.0, Rng.new(5))
	return run.taps


## `mode` over the seeds: mean hits and things done right, how many dodges did what the game asks, the worst dodge's hits,
## how many were both clean and done, and what it cost (hits, and one more for a dodge that did not do what was asked).
func _many(id: String, level: int, pace: float, mode: String, boss := false) -> Dictionary:
	var out := {"hits": 0.0, "wins": 0.0, "done": 0, "worst": 0, "clean_and_done": 0, "cost": 0.0, "ms": 0}
	for i in _seeds:
		var r := _play(id, level, pace, 900 + i, mode, boss)
		out.hits += float(r.hits) / _seeds
		out.wins += float(r.wins) / _seeds
		out.worst = maxi(out.worst, r.hits)
		out.ms = r.ms
		var done: bool = r.wins >= r.needs
		out.done += 1 if done else 0
		out.clean_and_done += 1 if r.hits == 0 and r.wins >= maxi(1, r.needs) else 0
		out.cost += (float(r.hits) + (0.0 if done else 1.0)) / _seeds
	return out


## One whole dodge: "sharp" presses what the bot says as it says it, "late" presses it LATE_MS after, "idle" presses nothing.
func _play(id: String, level: int, pace: float, seed_value: int, mode: String, boss := false) -> Dictionary:
	var rng := Rng.new(seed_value)
	var run = DodgeRun.start(id, 1.0, boss, seed_value % 3, 0.0, {}, pace, {}, "", {"level": level, "lead": LEAD_MS})
	var t := 0.0
	var hits := 0
	var stars := 0
	var last_press := -1e9
	var queued := ""
	var due := 0.0
	while not run.is_over(t) and t < 30000.0:
		for e in run.update(t, rng):
			hits += 1 if e.type == "hurt" else 0
			stars += 1 if e.type == "star" else 0
		if mode != "idle":
			if queued != "" and t >= due:
				_press(run, queued, t)
				queued = ""
				last_press = t
			elif queued == "" and t - last_press >= PRESS_GAP_MS:
				var key := MiniBot.key(run, t)
				if key != "":
					if mode == "sharp":
						_press(run, key, t)
						last_press = t
					else:
						queued = key
						due = t + LATE_MS
		t += TICK_MS
	return {"hits": hits, "wins": run.wins, "stars": stars, "needs": run.needs, "ms": int(run.end_t - run.t0)}


func _press(run, key: String, t: float) -> void:
	var d: Vector2i = MiniBot.KEYS[key]
	run.press(d.x, d.y, t)
