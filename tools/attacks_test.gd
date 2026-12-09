## A monster's four attacks (data/kinds.json `attacks`, rules/attacks.gd, docs/ATTACKS.md): which one it fights with on a turn,
## and every one played whole, on its kind's floor at that floor's pace, by someone who knows how it works (tools/dodge_bot.gd),
## by the same hands SLOW_MS late, and by nobody at all.
##   the turns    the first three in order, the trump the first turn at half health (not for a friend; an elite's fourth turn),
##                round the rest after; the test room round all four; `attack=`; a mini-game turn is not one of its own
##   it is fair   the sharp hands are hardly hit (SHARP_MOST), and the late ones can still play it (LATE_MOST)
##   it asks      doing nothing is hit (IDLE_LEAST on average) but never more than IDLE_MOST times a dodge
##   it holds     the same seed plays the same dodge twice
##   it deepens   the curve: a floor's attacks, all four of each kind's, hit a novice (NOVICE_*) more than the floor above's do,
##                B1F's stay gentle (B1F_NOVICE_MOST), and the sharp hands live through a whole fight on B5F (FIGHT_DODGES)
##   it teaches   an attack met for the first time lands harmlessly at first, then hurts as ever
## It prints a line an attack: hits a dodge for the sharp hands, the late ones, a novice and nobody. The checks of a dodge's
## numbers hold for every new attack; a kind's signature is only measured (some, like the traps, never aim at you).
##   godot --headless --path . -s res://tools/attacks_test.gd -- nosave nosound [only=engulf,lunge] [seeds=6]
extends "res://tools/test_base.gd"

const Attacks = preload("res://src/rules/attacks.gd")
const Bot = preload("res://tools/dodge_bot.gd")
const Combat = preload("res://src/rules/combat.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const Flags = preload("res://src/utils/flags.gd")
const Kinds = preload("res://src/rules/kinds.gd")
const Monster = preload("res://src/rules/monster.gd")
const Pace = preload("res://src/rules/pace.gd")
const Rng = preload("res://src/utils/rng.gd")

const TICK_MS := 16.0
const SHARP_LATENCY_MS := 200.0 # sees a warning this long after it is drawn
const SHARP_DECIDE_MS := 120.0
const SLOW_MS := 170.0 # the late hands see everything this much later still
const PRESSURE := 1.0 # an ordinary turn's (Combat.dodge_intensity)
const SHARP_MOST := [0.0, 0.35, 0.45, 0.55, 0.65, 0.75] # by floor (index = depth): mean hits a dodge for the sharp hands
const LATE_MOST := [0.0, 1.3, 1.5, 1.7, 1.9, 2.1]
const NOVICE_LATENCY_MS := 500.0 # someone new to it: sees late, presses slowly, only reacts to what is about to land, and forgets what hides
const NOVICE_DECIDE_MS := 250.0
const NOVICE_SLOTS := 2
const IDLE_LEAST := 0.9
const IDLE_MOST := 5
const B1F_NOVICE_MOST := 0.5 # B1F is where you learn: a novice is hit less than once every other dodge there
const FIGHT_DODGES := 8 # the dodges of a long fight (a kind's four attacks twice round): the sharp hands must outlive it on B5F

var _seeds := 6
var _only: Array = []


func _name() -> String:
	return "attacks_test"


func _run() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound"]))
	_seeds = int(Flags.value("seeds")) if Flags.value("seeds") != "" else 6
	_only = Array(Flags.value("only").split(",", false)) if Flags.value("only") != "" else []
	if _only.is_empty():
		_the_turns()
		_teaching()
	var by_floor := {} # depth -> {sharp, late, novice, idle: [a mean hits a dodge per attack]}
	for depth in range(1, Kinds.deepest() + 1):
		for line in Kinds.at_depth(depth):
			var m = Monster.make(Rng.new(1), line, Vector2i.ZERO)
			var list := Attacks.list_of(m, DodgeRun.MINI_GAMES)
			for i in list.size():
				var g := str(list[i])
				if not _only.is_empty() and not _only.has(g):
					continue
				var played := _an_attack(g, depth, i > 0)
				if not by_floor.has(depth):
					by_floor[depth] = {"sharp": [], "late": [], "novice": [], "idle": []}
				for who in by_floor[depth]:
					by_floor[depth][who].append(played[who])
	_curve(by_floor)
	if _only.is_empty():
		_survives_b5f()
	_finish()


# ---------------------------------------------------------------- which attack, which turn

func _the_turns() -> void:
	var known: Dictionary = DodgeRun.MINI_GAMES
	var m = Monster.make(Rng.new(3), Kinds.line("slime"), Vector2i.ZERO)
	var list := Attacks.list_of(m, known)
	_check(list == ["bullet", "engulf", "jiggle", "flood"], "a slime has its four, the signature first (%s)" % ", ".join(list))
	m.meters.friendliness = 0.0
	var seen := _turns(m, 6, {})
	_check(seen == ["bullet", "engulf", "jiggle", "bullet", "engulf", "jiggle"], "at full health it shows the first three in order, then goes round them (%s)" % ", ".join(seen))
	m.hp = m.max_hp / 2
	seen = _turns(m, 7, {})
	_check(seen == ["flood", "flood", "flood", "flood", "flood", "flood", "flood"], "cornered and nothing remembered, every turn would be its trump (%s)" % ", ".join(seen))
	m.cornered = 1 # it brought the trump out on its second turn
	seen = _turns(m, 8, {})
	_check(seen == ["bullet", "flood", "engulf", "jiggle", "bullet", "engulf", "jiggle", "flood"], "brought out on its second turn: then the two it hadn't shown, then round all four (%s)" % ", ".join(seen))
	m.cornered = 4
	seen = _turns(m, 7, {})
	_check(seen == ["bullet", "engulf", "jiggle", "bullet", "flood", "bullet", "engulf"], "brought out late: nothing new to show first, round all four after (%s)" % ", ".join(seen))
	var friend = Monster.make(Rng.new(3), Kinds.line("slime"), Vector2i.ZERO)
	friend.hp = 1
	seen = _turns(friend, 4, {"mood": "friendly"})
	_check(not seen.has("flood"), "a friendly one holds its trump back however hurt (%s)" % ", ".join(seen))
	var elite = Monster.make(Rng.new(3), Kinds.line("golem"), Vector2i.ZERO)
	elite.become_elite(1.5)
	var elite_seen := _turns(elite, 5, {})
	var golem := Attacks.list_of(elite, known)
	_check(golem.size() < 4 or elite_seen.slice(0, 4) == golem, "an elite shows all four in order, its trump the fourth turn (%s)" % ", ".join(elite_seen))
	seen = _turns(m, 8, {"testing": true})
	_check(seen == ["bullet", "engulf", "jiggle", "flood", "bullet", "engulf", "jiggle", "flood"], "in the test room it goes round all four (%s)" % ", ".join(seen))
	_check(_turns(m, 3, {"forced": "3"}) == ["jiggle", "jiggle", "jiggle"] and _turns(m, 2, {"forced": "lunge"}) == ["lunge", "lunge"], "attack=3 is its third every turn, and attack=<id> that attack")
	var enc := {"boss": {"genres": ["chess"]}, "mini_games": ["gates", "stars", "dance"]}
	var fresh = Monster.make(Rng.new(3), Kinds.line("slime"), Vector2i.ZERO)
	var with_minis := []
	for turn in 6:
		fresh.turn = turn
		with_minis.append(Dodge.genre_on_turn(fresh, enc.boss.genres, enc.mini_games, {"known": known}))
	_check(with_minis == ["bullet", "engulf", "gates", "jiggle", "bullet", "stars"], "a mini-game's turn is not one of its own: its order goes on after it (%s)" % ", ".join(with_minis))
	fresh.turn = 2
	_check(Dodge.genre_on_turn(fresh, enc.boss.genres, enc.mini_games, {"known": known, "forced": "2"}) == "engulf", "attack= takes a mini-game's turn too")
	var old: Dictionary = fresh.to_dict()
	old.erase("cornered")
	var back = Monster.from_dict(old)
	_check(back.cornered == -1 and Attacks.list_of(back, known).size() == 4, "a save from before four attacks loads with its kind's four and its trump not yet out")
	back.genre = "rhythm" # an old save's monster whose attack is not its kind's signature
	_check(Attacks.list_of(back, known) == ["rhythm"], "a monster whose attack isn't its kind's signature keeps the one it has")
	var champion = Monster.make(Rng.new(3), {"species": "dragon", "genre": "chess", "genres": ["chess", "bounce"], "hp": 40, "name": "X", "boss": true}, Vector2i.ZERO)
	champion.turn = 1
	_check(Dodge.genre_on_turn(champion, ["chess"], [], {"known": known}) == "bounce", "a champion still goes round its own list")


## What `m` fights with on its turns 0..count-1 (no mini-games), with `m.cornered` as it is (the stage is what records it).
func _turns(m, count: int, opts: Dictionary) -> Array:
	var out := []
	var o := opts.duplicate()
	o.known = DodgeRun.MINI_GAMES
	for turn in count:
		m.turn = turn
		var g := Attacks.pick(m, turn, o)
		out.append(g)
	return out


## The first wave of an attack met for the first time lands and hurts nobody; the rest hurts.
func _teaching() -> void:
	var rng := Rng.new(5)
	var run = DodgeRun.start("jiggle", PRESSURE, false, 0, 0.0, {}, 0.72)
	run.teach()
	var t := 0.0
	var early := 0
	var later := 0
	while not run.is_over(t):
		for e in run.update(t, rng):
			if e.type == "hurt":
				if t < DodgeRun.TEACH_MS:
					early += 1
				else:
					later += 1
		t += TICK_MS
	_check(early == 0 and later > 0, "jiggle met for the first time: its first wave hurts nobody standing in it (%d), the rest does (%d)" % [early, later])


# ---------------------------------------------------------------- each attack, played

## Plays `genre` on floor `depth`'s pace; checks it (`judged`: a new attack, not a kind's signature) and returns the mean hits a
## dodge of each player ({sharp, late, novice, idle}).
func _an_attack(genre: String, depth: int, judged: bool) -> Dictionary:
	var pace := _pace(depth)
	var sharp := _play_all(genre, pace, SHARP_LATENCY_MS)
	var late := _play_all(genre, pace, SHARP_LATENCY_MS + SLOW_MS)
	var novice := _play_all(genre, pace, NOVICE_LATENCY_MS, NOVICE_DECIDE_MS, NOVICE_SLOTS, false)
	var idle := _play_all(genre, pace, -1.0)
	var again := _play(genre, pace, SHARP_LATENCY_MS, 0)
	print("attacks_test: B%dF %-10s sharp %.2f  late %.2f  novice %.2f  idle %.2f (most %d)%s" % [depth, genre, sharp.mean, late.mean, novice.mean, idle.mean, idle.most, "" if judged else "  (signature, measured)"])
	_check(again == sharp.first, "%s: the same seed plays the same dodge twice (%d, %d hits)" % [genre, again, sharp.first])
	var means := {"sharp": sharp.mean, "late": late.mean, "novice": novice.mean, "idle": idle.mean}
	if not judged:
		return means
	_check(sharp.mean <= SHARP_MOST[depth], "%s: the sharp hands are hit %.2f a dodge on B%dF (at most %.2f)" % [genre, sharp.mean, depth, SHARP_MOST[depth]])
	_check(late.mean <= LATE_MOST[depth], "%s: hands %d ms late are hit %.2f a dodge (at most %.2f)" % [genre, int(SLOW_MS), late.mean, LATE_MOST[depth]])
	_check(idle.mean >= IDLE_LEAST and idle.most <= IDLE_MOST, "%s: standing still is hit %.2f a dodge (at least %.1f), never more than %d (%d)" % [genre, idle.mean, IDLE_LEAST, IDLE_MOST, idle.most])
	return means


## {mean, most, first}: hits a dodge over the seeds; `latency` < 0 is nobody pressing anything.
func _play_all(genre: String, pace: float, latency: float, decide := SHARP_DECIDE_MS, slots := Bot.PLAN_SLOTS, remembers := true) -> Dictionary:
	var total := 0
	var most := 0
	var first := -1
	for i in _seeds:
		var hits := _play(genre, pace, latency, i, decide, slots, remembers)
		if first < 0:
			first = hits
		total += hits
		most = maxi(most, hits)
	return {"mean": float(total) / _seeds, "most": most, "first": first}


func _play(genre: String, pace: float, latency: float, i: int, decide := SHARP_DECIDE_MS, slots := Bot.PLAN_SLOTS, remembers := true) -> int:
	var rng := Rng.new(2000 + i)
	var run = DodgeRun.start(genre, PRESSURE, false, i % 3, 0.0, {}, pace)
	var t := 0.0
	var next_decide := 0.0
	var hits := 0
	while not run.is_over(t):
		for e in run.update(t, rng):
			if e.type == "hurt":
				hits += 1
		if latency >= 0.0 and t >= next_decide:
			next_decide += decide
			var k := Bot.key(run, t, latency, decide, slots, remembers)
			if k != Vector2i.ZERO:
				run.move(k.x, k.y, t)
		t += TICK_MS
	return hits


## The difficulty curve, floor by floor: each player's mean hits a dodge over all of a floor's attacks (every kind's four, its
## signature too). A novice is hit more on every floor than on the one above, and not much on B1F.
func _curve(by_floor: Dictionary) -> void:
	var floors := by_floor.keys()
	floors.sort()
	var novice := []
	for depth in floors:
		var row := {}
		for who in by_floor[depth]:
			var list: Array = by_floor[depth][who]
			var sum := 0.0
			for v in list:
				sum += v
			row[who] = sum / maxf(1.0, list.size())
		novice.append(row.novice)
		print("attacks_test: curve B%dF  sharp %.2f  late %.2f  novice %.2f  idle %.2f  (%d attacks, pace %.2f)" % [depth, row.sharp, row.late, row.novice, row.idle, by_floor[depth].novice.size(), _pace(depth)])
	if not _only.is_empty():
		return
	_check(floors.has(1) and novice[floors.find(1)] <= B1F_NOVICE_MOST, "B1F stays gentle: a novice is hit %.2f a dodge (at most %.2f)" % [novice[0], B1F_NOVICE_MOST])
	for i in range(1, novice.size()):
		_check(novice[i] > novice[i - 1], "B%dF is harder than B%dF: a novice is hit %.2f a dodge there, %.2f above" % [floors[i], floors[i - 1], novice[i], novice[i - 1]])


## The sharp hands fight each B5F kind for FIGHT_DODGES dodges, its attacks in the order its turns bring them, and live: what
## the dodges take is less than a new hero's health.
func _survives_b5f() -> void:
	var depth := Kinds.deepest()
	for line in Kinds.at_depth(depth):
		var m = Monster.make(Rng.new(1), line, Vector2i.ZERO)
		var hits := 0
		for n in FIGHT_DODGES:
			m.turn = n
			m.hp = int(ceil(m.max_hp * (1.0 - float(n) / FIGHT_DODGES))) # worn down as the fight goes, so the trump comes out
			var g := Attacks.pick(m, n, {"known": DodgeRun.MINI_GAMES})
			hits += _play(g, _pace(depth), SHARP_LATENCY_MS, n)
		_check(hits * Combat.DODGE_DAMAGE < Combat.START_HP, "the sharp hands live through %d dodges of B%dF's %s (%d hits, %d damage of %d health)" % [FIGHT_DODGES, depth, "%s (%s)" % [line.get("title", ""), line.get("genre", "")], hits, hits * Combat.DODGE_DAMAGE, Combat.START_HP])


func _pace(depth: int) -> float:
	return minf(Pace.HIGHEST, Pace.BASE + Pace.PER_FLOOR * (depth - 1))
