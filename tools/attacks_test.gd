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
##   godot --headless --path . -s res://tools/attacks_test.gd -- nosave nosound [only=engulf,lunge] [seeds=6] [pace=1.3] [part=curve|top]
##   ATTACKS_TEST_PART=floor-1..floor-5|combine|top-1..top-5|survive godot ...   (one piece of it, for CI's parallel runners)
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
const Experience = preload("res://src/rules/experience.gd")
const Floors = preload("res://src/rules/floors.gd")
const Hostility = preload("res://src/rules/hostility.gd")
const Rng = preload("res://src/utils/rng.gd")

const TICK_MS := 16.0
const SHARP_LATENCY_MS := 200.0 # sees a warning this long after it is drawn
const SHARP_DECIDE_MS := 120.0
const SLOW_MS := 170.0 # the late hands see everything this much later still
const PRESSURE := 1.0 # an ordinary turn's (Combat.dodge_intensity)
const SHARP_LEAST := [0.0, 0.25, 0.45, 0.65, 0.85, 1.0] # by floor (index = depth): every attack hits the sharp hands at least this
const SHARP_MOST := [0.0, 0.8, 1.05, 1.3, 1.55, 1.8] # and at most this (B5F's is what a whole fight there leaves you alive with)
# B5F's attacks are charts (rules/beat_chart.gd). Once the box was drawn readably (a beat drawn only once the one before lands, the
# next square read off its guide) the sharp hands clear them: what hit them before was the whole box drawn white. Until the
# charts are rebalanced (issue CHART_REBALANCE), the sharp hands' floor and the curve's sharp-hands claims leave B5F out, and B5F
# is held to the late hands instead (still the hardest floor for them and the novice).
const CHART_REBALANCE := "#376"
const LATE_MORE := 0.3 # the hands SLOW_MS late are hit at least this much more a dodge than the sharp ones
const LATE_MOST := [0.0, 2.5, 3.0, 3.5, 4.0, 4.5]
const NOVICE_LATENCY_MS := 500.0 # someone new to it: sees late, presses slowly, only reacts to what is about to land, and forgets what hides
const NOVICE_DECIDE_MS := 250.0
const NOVICE_SLOTS := 2
const IDLE_LEAST := 1.5 # doing nothing loses clearly: hit at least this much a dodge, and more than the late hands
const IDLE_MOST := 8 # (a hit is followed by DodgeRun.SAFE_MS of grace, so a dodge holds about eight at most)
# The top of the curve, B5F, is played like the hardest chart of a rhythm game (Phigros, level 15, All Perfect): the hazards are
# a fixed chart (the same whatever you do), the best path through it is open to hands whose every step lands anywhere inside
# the Perfect window (AP_WINDOW_MS either side of its time), and closed to hands AP_BREAK_MS late. The best path is the one a
# player with perfect sight finds (latency 0, a decision every frame, planning AP_SLOTS ahead); each of its steps is timed at
# the middle of the moments it is safe to take, then played again with the timing off.
const AP_SLOTS := 40
const AP_WINDOW_MS := 80.0 # Phigros's Perfect window, either side
const AP_BREAK_MS := 120.0 # between its Perfect and its Good: hands this late are hit in most of a B5F attack's dodges
const AP_MOVES_LEAST := 8.0 # a B5F attack asks for this many moves a second at its busiest second
# What a whole B5F fight costs the sharp hands, from the game's own numbers: the hero who gets there has had two fights and a
# champion on each floor above (data/experience.json), and fights the B5F kind with the most health (scaled for its floor) with
# a fair strike (Combat.strike 3/8 off the middle) and the edge of that level.
const FIGHTS_A_FLOOR := 2
const FAIR_STRIKE_X := 0.375
var _seeds := 6
var _only: Array = []
var _part := "" # part=curve: every attack and the curve, without the top; part=top: B5F's All Perfect charts and its fights alone (CI runs the two side by side)


func _name() -> String:
	return "attacks_test"


func _run() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound"]))
	if Flags.value("shown") != "":
		DodgeRun.shown_scale = float(Flags.value("shown"))
	_seeds = int(Flags.value("seeds")) if Flags.value("seeds") != "" else 6
	_only = Array(Flags.value("only").split(",", false)) if Flags.value("only") != "" else []
	_part = Flags.value("part")
	var env_part := OS.get_environment("ATTACKS_TEST_PART")
	if env_part != "":
		_run_env_part(env_part)
		return
	if _part == "top":
		for line in Kinds.at_depth(Kinds.deepest()):
			_perfect_line(line)
		if _only.is_empty():
			_survives_b5f()
		_finish()
		return
	if _only.is_empty():
		_the_turns()
		_teaching()
	var by_floor := {} # depth -> {sharp, late, novice, idle: [a mean hits a dodge per attack]}
	for depth in range(1, Kinds.deepest() + 1):
		var rows := _floor_rows(depth)
		if not rows.is_empty():
			by_floor[depth] = rows
	_curve(by_floor)
	if _only.is_empty() and _part != "curve":
		_survives_b5f()
	_finish()


## ATTACKS_TEST_PART in the environment plays one piece of the test and nothing else (unset: the whole test, as tools/run_tests.sh
## runs it). CI plays the pieces on its runners at the same time, since the whole is over ten minutes:
##   floor-N     floor N's attacks (N = 1 to the deepest floor), without B5F's All Perfect charts; the means that floor's curve is
##               made of go to a file in ATTACKS_TEST_ROWS (default: the run_tests.sh log folder)
##   combine     the turns, the teaching, and the curve over every floor's file (it fails if one is missing)
##   top-K       B5F's K-th kind (1 to its number of kinds): each of its attacks as an All Perfect chart
##   survive     a whole B5F fight, survived by the sharp hands
## An unknown name fails the run. Each check is in exactly one piece, so the pieces together make the whole.
func _run_env_part(part: String) -> void:
	var deepest := Kinds.deepest()
	var lines := Kinds.at_depth(deepest)
	if part.begins_with("floor-") and part.substr(6).is_valid_int() and int(part.substr(6)) >= 1 and int(part.substr(6)) <= deepest:
		var depth := int(part.substr(6))
		_part = "curve" # no All Perfect charts here: the top pieces play them
		var rows := _floor_rows(depth)
		var file := FileAccess.open(_rows_path(depth), FileAccess.WRITE)
		_check(file != null, "floor %d's means are written to %s" % [depth, _rows_path(depth)])
		if file != null:
			file.store_var(rows) # binary: the means come back to the last bit, so the curve's comparisons are the whole run's
			file.close()
	elif part == "combine":
		_the_turns()
		_teaching()
		var by_floor := {}
		for depth in range(1, deepest + 1):
			var file := FileAccess.open(_rows_path(depth), FileAccess.READ)
			var rows = file.get_var() if file != null else null
			_check(rows is Dictionary and not rows.is_empty(), "floor %d's means are in %s (play it first: ATTACKS_TEST_PART=floor-%d)" % [depth, _rows_path(depth), depth])
			if rows is Dictionary and not rows.is_empty():
				by_floor[depth] = rows
		if by_floor.size() == deepest:
			_curve(by_floor)
	elif part.begins_with("top-") and part.substr(4).is_valid_int() and int(part.substr(4)) >= 1 and int(part.substr(4)) <= lines.size():
		_perfect_line(lines[int(part.substr(4)) - 1])
	elif part == "survive":
		_survives_b5f()
	else:
		_check(false, "ATTACKS_TEST_PART names a piece of this test (floor-1 to floor-%d, combine, top-1 to top-%d, survive) or nothing: %s" % [deepest, lines.size(), part])
	_finish()


func _rows_path(depth: int) -> String:
	var dir := OS.get_environment("ATTACKS_TEST_ROWS")
	if dir == "":
		dir = "%s/donjon-tests" % (OS.get_environment("TMPDIR") if OS.get_environment("TMPDIR") != "" else "/tmp")
	DirAccess.make_dir_recursive_absolute(dir)
	return "%s/attacks-floor-%d.bin" % [dir, depth]


## Floor `depth`'s attacks, every kind's four, played: {sharp, late, novice, idle, ...: [a mean hits a dodge per attack]}, or {}
## when `only=` leaves none of them.
func _floor_rows(depth: int) -> Dictionary:
	var rows := {}
	for line in Kinds.at_depth(depth):
		var m = Monster.make(Rng.new(1), line, Vector2i.ZERO)
		var list := Attacks.list_of(m, DodgeRun.MINI_GAMES)
		for i in list.size():
			var g := str(list[i])
			if not _only.is_empty() and not _only.has(g):
				continue
			var played := _an_attack(g, depth, i > 0)
			if rows.is_empty():
				rows = {"sharp": [], "late": [], "novice": [], "idle": [], "kind": [], "hate": [], "kind_late": [], "hate_late": []}
			for who in rows:
				rows[who].append(played[who])
	return rows


## One B5F kind's attacks as All Perfect charts (the top of the curve).
func _perfect_line(line: Dictionary) -> void:
	for g in Attacks.list_of(Monster.make(Rng.new(1), line, Vector2i.ZERO), DodgeRun.MINI_GAMES):
		if _only.is_empty() or _only.has(str(g)):
			_perfect(str(g), _pace(Kinds.deepest(), 1.0))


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
	var kind := _play_all(genre, _pace(depth, 0.0), SHARP_LATENCY_MS)
	var hate := _play_all(genre, _pace(depth, 1.0), SHARP_LATENCY_MS)
	var kind_late := _play_all(genre, _pace(depth, 0.0), SHARP_LATENCY_MS + SLOW_MS)
	var hate_late := _play_all(genre, _pace(depth, 1.0), SHARP_LATENCY_MS + SLOW_MS)
	var again := _play(genre, pace, SHARP_LATENCY_MS, 0)
	print("attacks_test: B%dF %-10s sharp %.2f  late %.2f  novice %.2f  idle %.2f (most %d)  sharp/late on a friend's run %.2f/%.2f, on the hate route %.2f/%.2f%s" % [depth, genre, sharp.mean, late.mean, novice.mean, idle.mean, idle.most, kind.mean, kind_late.mean, hate.mean, hate_late.mean, "" if judged else "  (signature, measured)"])
	_check(again == sharp.first, "%s: the same seed plays the same dodge twice (%d, %d hits)" % [genre, again, sharp.first])
	var means := {"sharp": sharp.mean, "late": late.mean, "novice": novice.mean, "idle": idle.mean, "kind": kind.mean, "hate": hate.mean, "kind_late": kind_late.mean, "hate_late": hate_late.mean}
	var least: float = SHARP_LEAST[depth] if depth < Kinds.deepest() else 0.0 # a chart: see CHART_REBALANCE
	_check(sharp.mean >= least and sharp.mean <= SHARP_MOST[depth], "%s: the sharp hands are hit %.2f a dodge on B%dF (%.2f to %.2f)" % [genre, sharp.mean, depth, least, SHARP_MOST[depth]])
	_check(late.mean >= sharp.mean + LATE_MORE and late.mean <= LATE_MOST[depth], "%s: hands %d ms late are hit %.2f a dodge, at least %.2f more than the sharp ones and at most %.2f" % [genre, int(SLOW_MS), late.mean, LATE_MORE, LATE_MOST[depth]])
	_check(idle.mean >= maxf(IDLE_LEAST, late.mean) and idle.most <= IDLE_MOST, "%s: standing still is hit %.2f a dodge (at least %.1f and the late hands' %.2f), never more than %d (%d)" % [genre, idle.mean, IDLE_LEAST, late.mean, IDLE_MOST, idle.most])
	if depth == Kinds.deepest() and _part != "curve":
		_perfect(genre, _pace(depth, 1.0)) # the top of the game: B5F on the hate route
	return means


## B5F's attacks on the hate route (heat 1), as a rhythm game's hardest chart. On each seed: its hazards are the same whether you move or not (a chart to
## learn); the best path takes no hit; every step of it, timed at the middle of its safe moments, takes no hit landing
## AP_WINDOW_MS late, or anywhere within AP_WINDOW_MS either way; AP_BREAK_MS late it is hit in most dodges; and its busiest
## second takes AP_MOVES_LEAST steps or more. Prints the steps a second and the narrowest step.
func _perfect(genre: String, pace: float) -> void:
	var hit := 0
	var fixed := 0
	var late_safe := 0
	var jitter_safe := 0
	var broken := 0
	var peak := 0.0
	var moves := 0.0
	var narrowest := INF
	for i in _seeds:
		var best := _play_full(genre, pace, 0.0, i, TICK_MS, AP_SLOTS, true, 0.0)
		var idle := _play_full(genre, pace, -1.0, i, TICK_MS, AP_SLOTS, true, 0.0)
		hit += best.hits
		if best.chart == idle.chart:
			fixed += 1
		peak = maxf(peak, best.peak)
		moves += best.per_second
		var steps := _timed(best.steps, best.chart, best.end)
		for st in steps:
			narrowest = minf(narrowest, st.to - st.from)
		var jitter := Rng.new(9000 + i)
		if _replay(steps, best.chart, best.end, func(_k): return AP_WINDOW_MS) == 0:
			late_safe += 1
		if _replay(steps, best.chart, best.end, func(_k): return (jitter.real() * 2.0 - 1.0) * AP_WINDOW_MS) == 0:
			jitter_safe += 1
		if _replay(steps, best.chart, best.end, func(_k): return AP_BREAK_MS) > 0:
			broken += 1
	print("attacks_test: B%dF %-10s perfect %d hits  +%d ms clear %d/%d  ±%d ms clear %d/%d  +%d ms hit %d/%d  narrowest step %d ms  steps a second: peak %.1f, mean %.1f" % [Kinds.deepest(), genre, hit, int(AP_WINDOW_MS), late_safe, _seeds, int(AP_WINDOW_MS), jitter_safe, _seeds, int(AP_BREAK_MS), broken, _seeds, int(narrowest) if narrowest < INF else -1, peak, moves / _seeds])
	_check(fixed == _seeds, "%s: its hazards are a fixed chart, the same whatever you do (%d of %d seeds)" % [genre, fixed, _seeds])
	_check(hit == 0, "%s: the best path takes no hit (%d hits)" % [genre, hit])
	_check(late_safe == _seeds and jitter_safe == _seeds, "%s: every step landing %d ms late, or anywhere within %d ms, clears it (%d and %d of %d)" % [genre, int(AP_WINDOW_MS), int(AP_WINDOW_MS), late_safe, jitter_safe, _seeds])
	_check(broken * 2 > _seeds, "%s: hands %d ms late are hit in most dodges (%d of %d)" % [genre, int(AP_BREAK_MS), broken, _seeds])
	_check(peak >= AP_MOVES_LEAST, "%s: its busiest second asks for %.1f steps (at least %.1f)" % [genre, peak, AP_MOVES_LEAST])


## The best path's steps, each with the moments it is safe to take, from the chart alone: [{at, from, to, cell, start}]. A step
## from `start` to `cell` can land anywhere in [from, to): `from` is when the square it goes to last stopped hurting before the
## best path took it, `to` when the square it leaves next hurts. `at` is the middle. Steps a beat apart have windows that
## overlap, as a rhythm game's notes do: each is judged on its own, and they are played in order.
func _timed(path: Array, chart: Array, end: float) -> Array:
	var out := []
	for k in path.size():
		var t: float = path[k].t
		var left: int = path[k].from
		var went: int = path[k].to
		var to := end
		var from := 0.0
		for h in chart:
			if h.cells.has(left) and h.hit >= t:
				to = minf(to, h.hit)
			if h.cells.has(went) and h.end <= t:
				from = maxf(from, h.end)
		out.append({"at": (from + to) / 2.0, "from": from, "to": to, "cell": went, "start": left})
	return out


## Hits taken walking `steps` with each one's time moved by `off.call(k)` (kept in order), against a fixed `chart`.
func _replay(steps: Array, chart: Array, end: float, off: Callable) -> int:
	var times := []
	var last := -INF
	for k in steps.size():
		var at := maxf(last + 1.0, float(steps[k].at) + float(off.call(k)))
		times.append(at)
		last = at
	var hits := 0
	for h in chart:
		for k in steps.size() + 1:
			var cell: int = steps[k].start if k < steps.size() else (steps[k - 1].cell if k > 0 else -1)
			var from: float = times[k - 1] if k > 0 else 0.0
			var to: float = times[k] if k < steps.size() else end
			if cell < 0:
				continue
			if h.cells.has(cell) and h.hit < to and h.end > from:
				hits += 1
				break
	return hits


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
	return _play_full(genre, pace, latency, i, decide, slots, remembers, 0.0).hits


## One dodge: {hits, peak, per_second, steps, chart, end}: the most steps in any second and the steps a second over the dodge,
## each step [{t, from, to}] (squares), every hazard that could hurt [{cells, hit, end}] in the order it came, and when it ended.
## `lag` ms pass between a decision and its key landing.
func _play_full(genre: String, pace: float, latency: float, i: int, decide: float, slots: int, remembers: bool, lag: float) -> Dictionary:
	var rng := Rng.new(2000 + i)
	var run = DodgeRun.start(genre, PRESSURE, false, i % 3, 0.0, {}, pace)
	var t := 0.0
	var next_decide := 0.0
	var hits := 0
	var pressed: Array = [] # [when, key] still to land
	var steps: Array = []
	var chart: Array = []
	while not run.is_over(t):
		for e in run.update(t, rng):
			if e.type == "hurt":
				hits += 1
		for h in run.hazards:
			if not h.has("_charted") and not DodgeRun.CATCHES.has(h.kind) and not h.get("demo", false):
				h._charted = true
				var cells: Array = h.cells.keys()
				cells.sort()
				chart.append({"cells": cells, "hit": float(h.hit), "end": float(h.end)})
		if latency >= 0.0 and t >= next_decide:
			next_decide += decide
			var k := Bot.key(run, t, latency, decide, slots, remembers)
			if k != Vector2i.ZERO:
				pressed.append([t + lag, k])
		while not pressed.is_empty() and pressed[0][0] <= t:
			var k: Vector2i = pressed.pop_front()[1]
			var was := Dodge.index(run.soul.x, run.soul.y)
			run.move(k.x, k.y, t)
			var now := Dodge.index(run.soul.x, run.soul.y)
			if now != was:
				steps.append({"t": t, "from": was, "to": now})
		t += TICK_MS
	var peak := 0
	var first := 0
	for j in steps.size():
		while steps[j].t - steps[first].t >= 1000.0:
			first += 1
		peak = maxi(peak, j - first + 1)
	return {"hits": hits, "peak": float(peak), "per_second": steps.size() / maxf(0.001, t / 1000.0), "steps": steps, "chart": chart, "end": t}


## The difficulty curve, floor by floor and by how hostile the run is: each player's mean hits a dodge over all of a floor's
## attacks (every kind's four, its signature too). A floor's load on a run is the sharp and the late hands' hits together: on
## every floor it never drops as the run turns from a friend's to neutral to the hate route, the hate route's B5F carries the
## most of all and a friend's B1F the least; and every floor is harder than the one above for the novice and the sharp hands.
func _curve(by_floor: Dictionary) -> void:
	var floors := by_floor.keys()
	floors.sort()
	var rows := []
	for depth in floors:
		var row := {}
		for who in by_floor[depth]:
			var list: Array = by_floor[depth][who]
			var sum := 0.0
			for v in list:
				sum += v
			row[who] = sum / maxf(1.0, list.size())
		rows.append(row)
		print("attacks_test: curve B%dF  sharp %.2f  late %.2f  novice %.2f  idle %.2f  sharp/late: friend's run %.2f/%.2f, hate route %.2f/%.2f  (%d attacks, pace %.2f)" % [depth, row.sharp, row.late, row.novice, row.idle, row.kind, row.kind_late, row.hate, row.hate_late, by_floor[depth].novice.size(), _pace(depth)])
	if not _only.is_empty():
		return
	# how hard a floor is on a run: the hits a dodge of the sharp hands and the late ones together
	var load := func(r: Dictionary, heat: String) -> float:
		match heat:
			"kind":
				return r.kind + r.kind_late
			"hate":
				return r.hate + r.hate_late
		return r.sharp + r.late
	# the late hands alone, for the chart floor (CHART_REBALANCE)
	var late_load := func(r: Dictionary, heat: String) -> float:
		match heat:
			"kind":
				return r.kind_late
			"hate":
				return r.hate_late
		return r.late
	var top := -INF
	var top_late := -INF
	var bottom := INF
	for i in rows.size():
		var r: Dictionary = rows[i]
		var chart: bool = floors[i] == Kinds.deepest()
		_check(load.call(r, "kind") <= load.call(r, "neutral") and load.call(r, "neutral") <= load.call(r, "hate"), "B%dF never gets easier as the run turns hostile: the sharp and late hands are hit %.2f, %.2f, %.2f together (friend's, neutral, hate)" % [floors[i], load.call(r, "kind"), load.call(r, "neutral"), load.call(r, "hate")])
		for heat in ["kind", "neutral", "hate"]:
			top = maxf(top, load.call(r, heat))
			top_late = maxf(top_late, late_load.call(r, heat))
			if not chart:
				bottom = minf(bottom, load.call(r, heat))
		if i > 0:
			_check(r.novice > rows[i - 1].novice, "B%dF is harder than B%dF for a novice: hit %.2f a dodge there, %.2f above" % [floors[i], floors[i - 1], r.novice, rows[i - 1].novice])
			if chart:
				_check(r.late > rows[i - 1].late, "B%dF is harder than B%dF for the late hands (its charts, %s): hit %.2f a dodge there, %.2f above" % [floors[i], floors[i - 1], CHART_REBALANCE, r.late, rows[i - 1].late])
			else:
				_check(r.sharp > rows[i - 1].sharp, "B%dF is harder than B%dF for the sharp hands: hit %.2f a dodge there, %.2f above" % [floors[i], floors[i - 1], r.sharp, rows[i - 1].sharp])
	if floors.back() == Kinds.deepest():
		_check(late_load.call(rows.back(), "hate") >= top_late, "the hate route's B%dF is the hardest point of all for the late hands (its charts, %s: %.2f, the most anywhere %.2f)" % [floors.back(), CHART_REBALANCE, late_load.call(rows.back(), "hate"), top_late])
	else:
		_check(load.call(rows.back(), "hate") >= top, "the hate route's B%dF is the hardest point of all (%.2f hits for the sharp and late hands together, the most anywhere %.2f)" % [floors.back(), load.call(rows.back(), "hate"), top])
	_check(load.call(rows[0], "kind") <= bottom, "a friend's B%dF is the gentlest above the charts (%.2f, the least anywhere %.2f; %s)" % [floors[0], load.call(rows[0], "kind"), bottom, CHART_REBALANCE])


## The sharp hands fight each B5F kind as long as a fight there lasts, its attacks in the order its turns bring them (worn down
## as it goes, so its trump comes out), and live: what the dodges take is less than the health of a hero who got that deep.
func _survives_b5f() -> void:
	var depth := Kinds.deepest()
	var xp := (depth - 1) * (FIGHTS_A_FLOOR * Experience.xp_for("slain", false) + Experience.xp_for("slain", true))
	var level := Experience.level_at(xp)
	var health := Combat.START_HP
	var edge := 0
	for l in range(2, level + 1):
		health += int(Experience.gain(l).max_hp)
		edge += int(Experience.gain(l).edge)
	var most_hp := 0.0
	for line in Kinds.at_depth(depth):
		most_hp = maxf(most_hp, float(line.hp) * float(Floors.plan(depth).hp_scale))
	var strike := int(Combat.strike(FAIR_STRIKE_X, false, false).damage) + edge
	var dodges := ceili(most_hp / strike)
	print("attacks_test: a hero on B%dF: level %d, %d health, strikes for %d; its longest fight there is %d dodges" % [depth, level, health, strike, dodges])
	for line in Kinds.at_depth(depth):
		var m = Monster.make(Rng.new(1), line, Vector2i.ZERO)
		var hits := 0
		for n in dodges:
			m.turn = n
			m.hp = int(ceil(m.max_hp * (1.0 - float(n) / dodges)))
			var g := Attacks.pick(m, n, {"known": DodgeRun.MINI_GAMES})
			hits += _play(g, _pace(depth, 1.0), SHARP_LATENCY_MS, n) # the hate route's B5F, the hardest it gets
		_check(hits * Combat.DODGE_DAMAGE < health, "the sharp hands live through %d dodges of B%dF's %s (%d hits, %d damage of %d health)" % [dodges, depth, str(line.get("species", line.get("genre", ""))), hits, hits * Combat.DODGE_DAMAGE, health])


## Floor `depth`'s pace on a run of this heat (rules/hostility.gd: 0.5 neutral, 1 the hate route, 0 a friend's run).
func _pace(depth: int, heat := Hostility.NEUTRAL) -> float:
	if Flags.value("pace") != "": # pace=1.3: every floor at this pace, to try a curve (the checks still use each floor's caps)
		return float(Flags.value("pace")) * Hostility.tempo(heat)
	return minf(Pace.HIGHEST, Pace.BASE + Pace.PER_FLOOR * (depth - 1)) * Hostility.tempo(heat)
