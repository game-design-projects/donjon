## The monster attacks: move the soul around the box to stay out of the lit squares. How long and how fast depends on
## how hard it presses, and how it feels shows in the attack (the feature mood-attacks, rules/dodge_run.gd). Health at zero is the
## end of the fight; surviving the time brings the menu back.
##
## Stars (nerve, the feature nerve) are the one reward earned here, and fill the star slot on the picture's right: a star caught or
## won in a mini-game, a point for every close call (dodge_run.gd) and one for a dodge with no hit in it; a hit shakes one out
## (and costs health). The next strike that lands, or SPARE, spends them all. A friendly monster's hearts are the other thing:
## they heal you and please it.
##
## Every other attack is a mini-game (rules/stakes.gd, #320): what it asks is worked out here as it starts, from the floor, how
## the last ones went and what you have done to this monster's clan, and how it went is learned from as it ends.
extends "res://src/game/stages/stage.gd"

const Attacks = preload("res://src/rules/attacks.gd")
const Beats = preload("res://src/rules/minigames/beats.gd")
const Clans = preload("res://src/rules/clans.gd")
const Combat = preload("res://src/rules/combat.gd")
const Content = preload("res://src/rules/content.gd")
const Feelings = preload("res://src/rules/feelings.gd")
const Floors = preload("res://src/rules/floors.gd")
const Keepsakes = preload("res://src/rules/keepsakes.gd")
const MiniDemo = preload("res://src/rules/mini_demo.gd")
const Trinkets = preload("res://src/rules/trinkets.gd")
const Pace = preload("res://src/rules/pace.gd")
const Skills = preload("res://src/rules/skills.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const Social = preload("res://src/rules/social.gd")
const Stakes = preload("res://src/rules/stakes.gd")
const State = preload("res://src/game/state.gd")
const TestRoom = preload("res://src/rules/test_room.gd")
const Texts = preload("res://src/game/texts.gd")
const Warmth = preload("res://src/rules/warmth.gd")

const MOVES := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}

var _hits := 0 # how many hits this dodge has landed
var _hearts := 0 # how many hearts were caught
var _rule := {} # the attack's rule, for the hint
var _mini := false # this dodge is a mini-game, not the monster's own attack
var _shown_at := 0.0 # the clock at the last tick, for the card's demo
var _drill := "" # the mini-game a test room stand started, or "": played at the level the room is set to, from the walk and back to it


func enter(flow, args: Dictionary) -> void:
	var s = flow.state
	var m = s.foe
	_drill = str(args.get("drill", ""))
	var genre: String = _drill if _drill != "" else flow.encounter.foe_genre(m)
	var trial: bool = _drill == "" and int(m.social.get("trial", 0)) > 0
	if trial:
		genre = "gates" # the dragon's telegraphed walls trial, even on a mini-game turn
	_mini = _drill != "" or (not trial and Stakes.is_mini(genre)) # a game, shared or a kind's own: a card, a level, stars
	if not trial and not m.boss and int(m.cornered) < 0 and s.attack_pick == "": # its trump, the first time it brings it out (rules/attacks.gd); `attack=` forcing it is no bringing out
		var own: Array = Attacks.list_of(m, DodgeRun.MINI_GAMES)
		if own.size() > Attacks.TRUMP and genre == own[Attacks.TRUMP]:
			m.cornered = Attacks.own_turn(int(m.turn), int(Stakes.table().every) if s.rotate_mini_games and not s.practice else 0)
			print("dodge: %s brings out its trump, %s (own turn %d, HP %d/%d)" % [m.name, genre, m.cornered, m.hp, m.max_hp])
	var stakes: Dictionary
	if _drill != "":
		var teaches: bool = s.room_level > Stakes.LEVELS or not s.room_seen.has(_drill) # the level post's last setting, or a game the room has not shown yet
		stakes = Stakes.chosen(s.room_level, teaches)
		s.room_seen[_drill] = true
	else:
		stakes = Stakes.level(s, m, flow.easy_dodge, genre) if _mini else {}
		if _mini and s.mini_level_asked > 0:
			stakes.level = s.mini_level_asked # the flag mini-level=N, to try a game at a level
		if _mini and flow.coach.active() and not flow.coach.seen.has(Stakes.seen_id(genre)): # the first time this game comes up
			stakes = Stakes.teach(stakes)
			flow.coach.seen[Stakes.seen_id(genre)] = true
			print("dodge: the first %s of this player, taught by doing" % genre)
	var pace := Pace.of(m, s.depth, s.struggle, s.party_size(), flow.easy_dodge)
	if bool(stakes.get("tutorial", false)):
		pace = minf(pace, float(Stakes.table().teach.pace)) # slowed: a first go
	if flow.coach.active(): # the TIPS setting: someone who knows the game gets no slow start either
		pace = maxf(Pace.LOWEST, pace * Pace.opening(s.tally.spared + s.tally.slain + s.tally.fled))
	print("dodge: pace %.2f (B%dF, friendliness %d, struggle %.0f, %d allies%s)" % [pace, s.depth, m.meters.friendliness, s.struggle, s.allies.size(), ", elite" if m.elite else ""])
	var mood := Feelings.mood(m) if flow.feature("mood-attacks") else ""
	var harder: Dictionary = (Clans.elite() if m.elite else {}).duplicate()
	var cold: Dictionary = Warmth.harder(s) # cold halls fight harder (#291), on top of an elite's own
	harder.intensity = float(harder.get("intensity", 1.0)) * float(cold.intensity)
	harder.damage = int(harder.get("damage", 0)) + int(cold.damage)
	s.dodge = DodgeRun.start(genre, float(args.get("pressure", 1.0)), m.boss, m.turn, flow.clock, s.charms(), pace, harder, mood, stakes)
	_shown_at = flow.clock
	if s.dodge.watching:
		s.dodge.demo = MiniDemo.make(genre)
		print("dodge: card of %s up, waiting for a key%s" % [genre, " (a first look: after one whole round of its demo)" if s.dodge.first_look else ""])
	if genre == "beats":
		_music_for(flow, s.dodge)
	elif genre == "rhythm": # ROCK's stomps land on the fight's music when it is charted; it never changes the music
		var c: Dictionary = flow.music_clock.call()
		if not c.is_empty() and ResourceLoader.exists("res://data/charts/%s.json" % str(c.track)):
			s.dodge.music = {"track": str(c.track), "laps": 0, "loop_ms": float(Beats.chart(str(c.track)).loop_ms)}
			_feed_music(flow, s.dodge, flow.clock)
	if _mini:
		print("dodge: mini-game %s at level %d (%.2f before rounding; hands %.2f, prize +%d)%s" % [genre, stakes.level, stakes.raw, s.mini_skill, stakes.prize, ": " + ", ".join(stakes.why) if not stakes.why.is_empty() else ""])
		flow.event("sound", {"name": "chime"})
	s.dodge.guard = Combat.party_guard(s.allies.size()) + (Keepsakes.THICK_GUARD if Keepsakes.has(s, "thick_hide") else 0)
	if flow.trinkets.has("old_stone") and int(m.turn) == 0: # the Old Stone's tile: its first attack lands softer
		s.dodge.guard += Trinkets.TILE_GUARD
	if Trinkets.all(flow.trinkets) and m.boss and str(m.name) == str(Floors.last_champion().name): # every trinket, at the one who built all this
		s.dodge.burning = Trinkets.sorted(flow.trinkets).map(func(clan): return Trinkets.colour(clan))
		if int(m.turn) == 0:
			flow.announce(str(m.name), str(Trinkets.table().lines.all))
	if _drill == "":
		flow.encounter.think_ahead(m) # the mercy the menu after it needs, asked while you dodge (a heart caught changes it: then it asks again)
	if Keepsakes.has(s, "quick_feet"):
		s.dodge.nerve_window = Combat.NERVE_WINDOW_MS * Keepsakes.QUICK_WINDOW
	_hits = 0
	_hearts = 0
	if mood == "afraid":
		flow.coach.say("afraid")
	s.menu = []
	_rule = Content.table("encounter").genres[genre]
	_hint(flow)


## The keys and the attack's rule, and the block that is left (skill-combat).
func _hint(flow) -> void:
	var s = flow.state
	s.hint = "%s · %s" % [_rule.get("keys", "ARROWS MOVE"), _rule.plain]
	if s.skill_fight != null and int(s.skill_fight.block) > 0:
		s.hint += " · BLOCK %d" % s.skill_fight.block


func handle(flow, key: String) -> void:
	var run = flow.state.dodge
	if run != null and run.watching: # the card: a key (an arrow, confirm or the pad's) sends it, once it takes keys
		if (MOVES.has(key) or key == "confirm") and not flow.repeating and run.can_go(flow.clock):
			run.go(flow.clock)
			print("dodge: card of %s sent after %.1f s, the game starts in %.0f ms" % [run.genre, (flow.clock - run.watch_from) / 1000.0, run.lead])
			flow.event("sound", {"name": "chime"})
		return
	if run != null and MOVES.has(key):
		run.press(MOVES[key].x, MOVES[key].y, flow.clock, flow.feature("nerve"), flow.repeating)


func tick(flow, t: float) -> void:
	var s = flow.state
	var run = s.dodge
	if run == null:
		return
	if run.genre == "beats" or (run.genre == "rhythm" and not run.music.is_empty()):
		_feed_music(flow, run, t)
	if run.watching: # the card's demo plays on the real clock while the card waits
		if run.demo == null:
			run.demo = MiniDemo.make(run.genre)
		run.demo.play(clampf(t - _shown_at, 0.0, 250.0))
	_shown_at = t
	for e in run.update(t, flow.rng):
		match e.type:
			"hurt":
				if s.skill_fight != null and int(s.skill_fight.block) > 0:
					e.damage = Skills.soak(s.skill_fight, e.damage)
					_hint(flow)
					if e.damage <= 0:
						run.hit_flash = -1e9 # the run flagged a hurt before the block took it whole: show the shield, not the red
						run.block_flash = t
						print("dodge: block took the hit whole")
						flow.event("shield")
						continue
				s.hp -= e.damage
				if s.hp <= 0 and Keepsakes.has(s, "second_wind") and not s.second_wind_used:
					s.second_wind_used = true
					s.hp = 1
					print("dodge: second wind, still standing on 1 HP")
					flow.event("second_wind")
				_hits += 1
				flow.event("player_hurt", {"damage": e.damage})
				if s.nerve > 0:
					s.nerve = maxi(0, s.nerve - Combat.NERVE_LOST_ON_HIT)
					flow.event("nerve", {"total": s.nerve, "how": "lost"})
				if s.hp <= 0 and _drill != "":
					await _end_drill(flow, run, true)
					return
				if s.hp <= 0:
					s.struggle = Pace.after_dodge(s.struggle, _hits)
					_learn(flow, run)
					s.dodge = null
					await flow.go("dead")
					return
			"shield":
				flow.event("shield")
			"star":
				if not flow.feature("nerve"): # no-nerve plays the game as it was: a star heals
					s.hp = mini(s.max_hp, s.hp + 1 + run.prize)
					continue
				_earn(flow, "star", 1 + run.prize) # a clan that likes you plays for more: each star is worth more (Stakes.level)
			"heart":
				_hearts += 1
				s.hp = mini(s.max_hp, s.hp + Combat.HEART_HEAL)
				s.foe.meters.friendliness = clampf(s.foe.meters.friendliness + Combat.HEART_FRIENDLINESS, 0.0, 100.0)
				flow.event("heart")
				flow.coach.say("heart")
			"nerve":
				_earn(flow, "close")
			"beat":
				flow.event("beat")
			"sound":
				if e.name != "":
					flow.event("sound", {"name": e.name})
	if run.is_over(t) and _drill != "":
		await _end_drill(flow, run, false)
		return
	if run.is_over(t):
		s.dodge = null
		s.foe.turn += 1
		s.struggle = Pace.after_dodge(s.struggle, _hits)
		_learn(flow, run)
		if _hits == 0 and run.wins >= run.needs and flow.feature("nerve"): # a game left unplayed is not a clean one
			_earn(flow, "clean")
		var odds: float = await flow.encounter.mercy(s.foe)
		var spareable: bool = odds >= 0.5
		if _hearts > 0: # it liked that: the gauge moves without a deed of yours
			flow.encounter.note_mercy(odds)
		var trial := Social.trial_over(s.foe, s)
		s.say([State.sys_line(trial if trial != "" else Texts.pauses(s.foe, spareable))])
		await flow.go("menu")


## A test room stand's mini-game is over: you are back on the walk where you stood, with the room and the party as they were
## (`Flow._in_test_room`), and the log says how it went. Nothing is learned from it: the next ones ask what the stand says again.
func _end_drill(flow, run, fell: bool) -> void:
	var s = flow.state
	var words: Dictionary = TestRoom.table()
	var how := str(words.drill_fell) if fell else (str(words.drill_clean) if run.hits == 0 else str(words.drill_hits) % run.hits)
	print("dodge: stand %s at level %d over, %s, %d of %d done right" % [_drill, run.level, how, run.wins, run.needs])
	s.dodge = null
	var done := _drill
	_drill = ""
	await flow.go("explore", {"lines": [State.sys_line(str(words.drill_over) % [TestRoom.game_name(done), run.level, how])]})


## A mini-game is over, one way or the other: what the next ones ask moves with how this one went (Stakes.learn).
func _learn(flow, run) -> void:
	if not _mini:
		return
	var s = flow.state
	if run.tutorial: # a first go: it counts as played, and says nothing of your hands
		s.mini_played.append(run.genre)
		if s.mini_played.size() > Stakes.PLAYED_MAX:
			s.mini_played = s.mini_played.slice(-Stakes.PLAYED_MAX)
		return
	var done: bool = run.wins >= run.needs
	var moved := Stakes.learn(s, run.genre, run.hits, done)
	print("dodge: mini-game %s over, %d hits, %d of %d done right: hands %+.2f, now %.2f" % [run.genre, run.hits, run.wins, run.needs, moved, s.mini_skill])


## `worth` stars, for a star caught or won ("star"), a close call ("close") or a dodge with no hit in it ("clean"). What does not
## fit in the slot is lost, and the event says so (`gained`): the picture bounces the star off the full slot.
func _earn(flow, how: String, worth := 1) -> void:
	var s = flow.state
	var gained := mini(worth, Combat.NERVE_MAX - s.nerve)
	s.nerve += gained
	print_verbose("dodge: %d star(s) (%s), now %d, %d fitted" % [worth, how, s.nerve, gained])
	flow.event("nerve", {"total": s.nerve, "how": how, "gained": gained})
	if gained > 0:
		flow.coach.say("nerve_close" if how == "close" else "nerve")


## DRUMS plays to the fight's music (rules/minigames/beats.gd): the tune that is playing if it has a chart, else the fight theme,
## which the music then switches to from its start.
func _music_for(flow, run) -> void:
	var c: Dictionary = flow.music_clock.call()
	var track: String = str(c.get("track", ""))
	if track == "" or not ResourceLoader.exists("res://data/charts/%s.json" % track):
		track = Beats.TRACK
		if not c.is_empty():
			flow.event("music_track", {"name": track})
	run.music = {"track": track, "laps": 0, "loop_ms": float(Beats.chart(track).loop_ms)}
	print("dodge: drums to %s%s" % [track, "" if not c.is_empty() else " (no music playing: the game's clock stands in)"])
	_feed_music(flow, run, flow.clock)


## Where the music is now, from its player: kept unwrapped across the loop's end, so a note after it is still ahead.
func _feed_music(flow, run, t: float) -> void:
	var c: Dictionary = flow.music_clock.call()
	if c.is_empty() or str(c.get("track", "")) != str(run.music.get("track", "")):
		return
	var ms: float = float(c.ms)
	if run.music.has("raw") and ms < float(run.music.raw) - float(run.music.loop_ms) * 0.5:
		run.music.laps = int(run.music.laps) + 1
	run.music.raw = ms
	run.music.now_ms = ms + int(run.music.laps) * float(run.music.loop_ms)
	run.music.now_t = t
