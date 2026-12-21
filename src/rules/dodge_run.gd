## One dodge phase: the monster attacks for a few seconds and you move a soul around the box (rules/dodge.gd) to stay out
## of the lit squares. Each kind of monster spawns its hazards its own way. Time is in milliseconds on the game's clock.
## `update` spawns and resolves hazards and returns what happened (hurt, shield blocked, sounds) for the game to act on.
##
## A close call: you stood on a square that was about to light and stepped off it in its last moments (Combat.NERVE_WINDOW_MS).
## The run only says so ({"type": "nerve"}); what it is worth is the game's business (stages/dodge.gd). Hazards that began in
## the same moment and are of one kind (the columns of a wall) are one thing: one close call for the lot.
##
## How the foe feels (`mood`, Feelings.mood) shows in any attack: a friendly one drops a heart to catch now and then, and a
## frightened one falters (one hazard in three never comes) and breaks off early.
## An attack is a script in rules/minigames/ with `static func spawn(run, t, rng, events)`, called every update, and optionally
## `static func begin(run, rng)`, called once before the first spawn (to set pillars, lanterns or `mirror`). It keeps its own
## state in `run.mem`. A hazard is {cells, warn, hit, end, kind} from `add_hazard`: it warns from `warn`, hurts from `hit` until
## `end`. What else a hazard may carry is only for the picture (view/overlay.gd):
##   "at": a cell index, where its mark or piece stands
##   "glyph": a chess piece on `at` ("R", "B", "N", "Q", "P"), with lines to its squares while it warns
##   "mark": a thing drawn on `at` while it hurts: "ball", "rock", "head", "bomb", "eye", "arrow" or "fist";
##           with "mark_warn": true also while it warns ("bomb" then counts down in beats of "beat" ms, or seconds)
##   "dir": a Vector2i the arrow or the head points along
##   "shows": ms; it is drawn only from that long before `hit` (a thing moving one square at a time)
##   "read": ms; what it asks of you is on the screen from that long before `hit`, though it is drawn later (a chart's beat, whose
##           guide marks the square to step into: rules/beat_chart.gd). The bots and the fairness checks read it from then
##   "flash": ms; while it warns it is drawn only for that long after `warn`, then hidden until it hurts (traps to remember)
##   "demo": true on a hazard of an attack's first harmless wave (`teach`): drawn faint, and it never hurts
##   "line": true draws it as a thin line through its squares and no fill while it warns (a wire, a fuse, a sightline)
##
## An attack may also take the keys: `static func key(run, d: Vector2i, t) -> bool` is asked first with the step `d` (after
## `mirror`), and true means the attack handled it (it may move `run.soul` itself, sliding you on, or not at all). One that turns
## the keys round some other way says how with `static func unmap(run, want: Vector2i) -> Vector2i`, the key to press to go
## `want`, which the bots (`press_for`) use. An attack may move `run.soul` in `spawn` (a current, a swap).
##
## A monster has four attacks (rules/attacks.gd, docs/ATTACKS.md); the first time you meet one, the stage calls `teach`: the
## run goes a little slower and what lands in its first TEACH_MS is shown and does not hurt, so the attack explains itself.
extends RefCounted

const Combat = preload("res://src/rules/combat.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const Pace = preload("res://src/rules/pace.gd")
const Rng = preload("res://src/utils/rng.gd")

const DURATION_MS := 5400.0
const DURATION_BOSS_MS := 6200.0
const FIRST_SPAWN_MS := 300.0
const SAFE_MS := 700.0 # no second hit within this long of one
const SAFE_SNAKE_MS := 1100.0 # with the snake's charm
## What a hazard sounds like when it lands, by its kind; any other kind lands quietly (goo, venom, beams).
const HIT_SOUNDS := {"stomp": "hit", "chess": "slash", "light": "holy", "wall": "tick", "bolt": "slash", "rock": "hit", "blast": "hit", "fire": "hit"}
const WARN_BANDIT_SCALE := 1.3 # the bandit's charm keeps warnings lit longer (not stomps: those follow the beat)
const CATCHES := ["star", "pad", "heart"] # what is there to be caught, not dodged
const AFRAID_DURATION := 0.75 # a frightened monster breaks off early
const AFRAID_FALTERS := 3 # and one hazard in this many never comes
const GIFT_FIRST_MS := 900.0 # a friendly monster's first heart
const GIFT_EVERY_MS := 1300.0
const GIFT_WARN_MS := 700.0
const GIFT_STAYS_MS := 1100.0
const SHOWN_AT_PACE_1 := 216.0 # the most any hazard is drawn before it lands, at pace 1: SHOWN_AT_PACE_1 / pace (rules/pace.gd), so a
# deeper floor (a faster pace) gives less time to read it and a friend or a struggling player more. It keeps an attack's rhythm:
# what lands still lands when it would, it is only drawn later. Never under what reaching a safe square takes (`_least_shown`).
const SHOWN_LEAST := 300.0 # the least, on the square that is a step from safety
const SHOWN_PER_STEP := 200.0 # and this much more for each further step to the nearest square it doesn't light (STEP_MS)
static var shown_scale := 1.0 # tools/attacks_test.gd's `shown=` tries another (1.0 in the game)
const SPEED_MOST := 1.6 # intensity times pace never runs faster than this: the fastest every attack is checked fair at (tools/kinds_test.gd)
const TEACH_MS := 1800.0 # an attack met for the first time: what lands this soon after it starts is a harmless demonstration
const TEACH_PACE := 0.8 # and the whole of that first dodge goes this much slower
const MINI_GAMES := {
	"bullet": preload("res://src/rules/minigames/goo.gd"),
	"chess": preload("res://src/rules/minigames/chess.gd"),
	"dance": preload("res://src/rules/minigames/dance.gd"),
	"gates": preload("res://src/rules/minigames/gates.gd"),
	"rhythm": preload("res://src/rules/minigames/rhythm.gd"),
	"shadow": preload("res://src/rules/minigames/shadow.gd"),
	"stars": preload("res://src/rules/minigames/stars.gd"),
	"bombs": preload("res://src/rules/minigames/bombs.gd"),
	"bounce": preload("res://src/rules/minigames/bounce.gd"),
	"brood": preload("res://src/rules/minigames/brood.gd"),
	"crossfire": preload("res://src/rules/minigames/crossfire.gd"),
	"crush": preload("res://src/rules/minigames/crush.gd"),
	"fire": preload("res://src/rules/minigames/fire.gd"),
	"gaze": preload("res://src/rules/minigames/gaze.gd"),
	"golem": preload("res://src/rules/minigames/golem.gd"),
	"hypno": preload("res://src/rules/minigames/hypno.gd"),
	"pawns": preload("res://src/rules/minigames/pawns.gd"),
	"puddles": preload("res://src/rules/minigames/puddles.gd"),
	"quake": preload("res://src/rules/minigames/quake.gd"),
	"queen": preload("res://src/rules/minigames/queen.gd"),
	"rockfall": preload("res://src/rules/minigames/rockfall.gd"),
	"roll": preload("res://src/rules/minigames/roll.gd"),
	"slither": preload("res://src/rules/minigames/slither.gd"),
	"spit": preload("res://src/rules/minigames/spit.gd"),
	"split": preload("res://src/rules/minigames/split.gd"),
	"tide": preload("res://src/rules/minigames/tide.gd"),
	"traps": preload("res://src/rules/minigames/traps.gd"),
	"twin": preload("res://src/rules/minigames/twin.gd"),
	"venom": preload("res://src/rules/minigames/venom.gd"),
	# B1F's kinds' other three attacks each (data/kinds.json `attacks`, docs/ATTACKS.md)
	"engulf": preload("res://src/rules/minigames/engulf.gd"),
	"jiggle": preload("res://src/rules/minigames/jiggle.gd"),
	"flood": preload("res://src/rules/minigames/flood.gd"),
	"hopscotch": preload("res://src/rules/minigames/hopscotch.gd"),
	"yoyo": preload("res://src/rules/minigames/yoyo.gd"),
	"gumpile": preload("res://src/rules/minigames/gumpile.gd"),
	"lunge": preload("res://src/rules/minigames/lunge.gd"),
	"patrol": preload("res://src/rules/minigames/patrol.gd"),
	"ambush": preload("res://src/rules/minigames/ambush.gd"),
	"tailing": preload("res://src/rules/minigames/tailing.gd"),
	"burrow": preload("res://src/rules/minigames/burrow.gd"),
	"toss": preload("res://src/rules/minigames/toss.gd"),
	"reverb": preload("res://src/rules/minigames/reverb.gd"),
	"rumble": preload("res://src/rules/minigames/rumble.gd"),
	"cascade": preload("res://src/rules/minigames/cascade.gd"),
	# B2F's
	"sprinkler": preload("res://src/rules/minigames/sprinkler.gd"),
	"bubbles": preload("res://src/rules/minigames/bubbles.gd"),
	"hose": preload("res://src/rules/minigames/hose.gd"),
	"shellgame": preload("res://src/rules/minigames/shellgame.gd"),
	"tripwire": preload("res://src/rules/minigames/tripwire.gd"),
	"switch": preload("res://src/rules/minigames/switch.gd"),
	"searchlight": preload("res://src/rules/minigames/searchlight.gd"),
	"arrowrain": preload("res://src/rules/minigames/arrowrain.gd"),
	"sniper": preload("res://src/rules/minigames/sniper.gd"),
	"sidewinder": preload("res://src/rules/minigames/sidewinder.gd"),
	"strike": preload("res://src/rules/minigames/strike.gd"),
	"eggs": preload("res://src/rules/minigames/eggs.gd"),
	"skipping": preload("res://src/rules/minigames/skipping.gd"),
	"slingshot": preload("res://src/rules/minigames/slingshot.gd"),
	"cage": preload("res://src/rules/minigames/cage.gd"),
	# B3F's
	"spread": preload("res://src/rules/minigames/spread.gd"),
	"slick": preload("res://src/rules/minigames/slick.gd"),
	"divide": preload("res://src/rules/minigames/divide.gd"),
	"feint": preload("res://src/rules/minigames/feint.gd"),
	"whirl": preload("res://src/rules/minigames/whirl.gd"),
	"checkmate": preload("res://src/rules/minigames/checkmate.gd"),
	"mirrors": preload("res://src/rules/minigames/mirrors.gd"),
	"blindspot": preload("res://src/rules/minigames/blindspot.gd"),
	"medusa": preload("res://src/rules/minigames/medusa.gd"),
	"hood": preload("res://src/rules/minigames/hood.gd"),
	"acid": preload("res://src/rules/minigames/acid.gd"),
	"constrict": preload("res://src/rules/minigames/constrict.gd"),
	"slam": preload("res://src/rules/minigames/slam.gd"),
	"carom": preload("res://src/rules/minigames/carom.gd"),
	"stampede": preload("res://src/rules/minigames/stampede.gd"),
	# B4F's
	"scatter": preload("res://src/rules/minigames/scatter.gd"),
	"pingpong": preload("res://src/rules/minigames/pingpong.gd"),
	"reunion": preload("res://src/rules/minigames/reunion.gd"),
	"longfuse": preload("res://src/rules/minigames/longfuse.gd"),
	"sticky": preload("res://src/rules/minigames/sticky.gd"),
	"bigone": preload("res://src/rules/minigames/bigone.gd"),
	"mirrored": preload("res://src/rules/minigames/mirrored.gd"),
	"braid": preload("res://src/rules/minigames/braid.gd"),
	"hydra": preload("res://src/rules/minigames/hydra.gd"),
	"fault": preload("res://src/rules/minigames/fault.gd"),
	"sinkhole": preload("res://src/rules/minigames/sinkhole.gd"),
	"splinter": preload("res://src/rules/minigames/splinter.gd"),
	"pistons": preload("res://src/rules/minigames/pistons.gd"),
	"stamp": preload("res://src/rules/minigames/stamp.gd"),
	"gears": preload("res://src/rules/minigames/gears.gd"),
	# B5F's
	"swarm": preload("res://src/rules/minigames/swarm.gd"),
	"feeding": preload("res://src/rules/minigames/feeding.gd"),
	"embrace": preload("res://src/rules/minigames/embrace.gd"),
	"riptide": preload("res://src/rules/minigames/riptide.gd"),
	"breakers": preload("res://src/rules/minigames/breakers.gd"),
	"maelstrom": preload("res://src/rules/minigames/maelstrom.gd"),
	"broadside": preload("res://src/rules/minigames/broadside.gd"),
	"orders": preload("res://src/rules/minigames/orders.gd"),
	"boarding": preload("res://src/rules/minigames/boarding.gd"),
	"vertigo": preload("res://src/rules/minigames/vertigo.gd"),
	"pendulum": preload("res://src/rules/minigames/pendulum.gd"),
	"doppel": preload("res://src/rules/minigames/doppel.gd"),
	"clap": preload("res://src/rules/minigames/clap.gd"),
	"topple": preload("res://src/rules/minigames/topple.gd"),
	"barrage": preload("res://src/rules/minigames/barrage.gd"),
}

var genre := ""
var _bitten_dirty := false # a hazard came since the undrawn ones were last weighed (`_rebite`)
var chart: Rng = null # what this attack's randomness comes from in the game: seeded by the attack alone, so it is the same chart each time
var intensity := 1.0
var heat := 0.5 # how hostile the run is to this foe (rules/hostility.gd): only the box's frame reads it, the pace has it already
var t0 := 0.0
var end_t := 0.0
var soul := Vector2i(3, 3)
var hazards: Array = [] # {cells: {index: true}, warn, hit, end, kind, sounded, ...}
var next_t := 0.0
var beat := -1
var pad := Vector2i(3, 3) # where the dance's light last was
var blocked := {} # pillar cells in the shadow box
var iframes := 0.0
var shield := false # the slime's charm absorbs the first hit
var burning: Array = [] # the trinkets' colours when all of them are held at the last champion (rules/trinkets.gd): your soul is on fire, and what it touches burns away instead of hurting
var burn_flash := -1e9 # when something last burned away on it
var hit_flash := -1e9
var block_flash := -1e9
var pulse := 0.0
var boss := false
var guard := 0 # what the party takes off each hit
var foe_turn := 0
var bandit_charm := false
var snake_charm := false
var pace := 1.0 # below 1 the hazards come further apart and warn for longer (rules/pace.gd)
var elite_damage := 0 # what a clan's elite adds to each hit (rules/clans.gd)
var mood := "" # how the foe feels as it attacks (Feelings.mood), "" for a plain run
var close_calls := 0 # how many this dodge
var hits := 0 # how many hits landed this dodge (a hit the slime's charm took is not one)
var nerve_flash := -1e9 # when the last close call was
var nerve_window: float = Combat.NERVE_WINDOW_MS # how long before a hazard lands a step off it is a close call
var _nerved := {} # group -> true: what has given its close call
var _pending: Array = [] # what a step taken between two updates has to say
var _added := 0 # hazards asked for, for the faltering
var _next_gift := 0.0
var mem := {} # the attack's own state (rules/minigames/)
var mirror := false # the controls are turned round: left goes right and up goes down (the hypnocoil)
var lanterns: Array = [] # each lantern's starting angle on its orbit (Dodge.lantern_at); the shadow box has one
var begun := false
var demo_until := -1e9 # what the attack lands before this is a harmless demonstration (`teach`)
var _spawning := false # the attack's own script is adding hazards (only its own can be a demonstration)


## `elite` is what a clan's elite adds ({intensity, damage}, Clans.elite()), or {} for anyone else. `foe_mood` is how it feels.
static func start(genre_id: String, pressure: float, boss_fight: bool, foe_turn_count: int, t: float, charms: Dictionary, dodge_pace := 1.0, elite := {}, foe_mood := ""):
	var run = new()
	run.pace = dodge_pace
	run.genre = genre_id
	run.chart = Rng.new(absi(hash("chart:" + genre_id))) # met again, it plays the same: practice can learn it (docs/ATTACKS.md)
	run.mood = foe_mood
	run._next_gift = t + GIFT_FIRST_MS
	# a champion is no faster than its floor's other monsters at the same heat (its fight is longer, and hits harder): the floor and
	# the heat set every attack's speed (docs/ATTACKS.md)
	run.intensity = Combat.dodge_intensity(pressure, false) * float(elite.get("intensity", 1.0))
	run.elite_damage = int(elite.get("damage", 0))
	if run.intensity * run.pace > SPEED_MOST: # deep floors run faster (rules/pace.gd), but a champion pressed hard there no faster than this
		run.pace = SPEED_MOST / run.intensity
	run.t0 = t
	run.end_t = t + (DURATION_BOSS_MS if boss_fight else DURATION_MS) * (Pace.DURATION_SCALE if dodge_pace < 1.0 else 1.0) * (AFRAID_DURATION if foe_mood == "afraid" else 1.0)
	run.next_t = t + FIRST_SPAWN_MS
	run.boss = boss_fight
	run.foe_turn = foe_turn_count
	run.shield = charms.get("slime", false)
	run.bandit_charm = charms.get("bandit", false)
	run.snake_charm = charms.get("snake", false)
	if genre_id == "shadow":
		run.blocked = Dodge.pillar_set()
		run.lanterns = [Dodge.LANTERN_START_ANGLE]
	print_verbose("dodge: %s, intensity %.2f, boss %s" % [genre_id, run.intensity, boss_fight])
	return run


## A step. Given the time `t` it is also looked at as a close call (see the top of the file); without it, it only moves. When
## the box is mirrored (`mirror`) it goes the other way.
func move(dc: int, dr: int, t := -1.0) -> void:
	var d := Vector2i(-dc, -dr) if mirror else Vector2i(dc, dr)
	var game: Script = MINI_GAMES.get(genre)
	if game != null and _has(game, "key") and game.key(self, d, t):
		return
	var c := soul + d
	if Dodge.in_box(c.x, c.y) and not blocked.has(Dodge.index(c.x, c.y)):
		if t >= 0.0:
			_close_call(Dodge.index(soul.x, soul.y), Dodge.index(c.x, c.y), t)
		soul = c


## The key to press to go `want`: the other way when the box is mirrored, or as the attack says when it turns the keys round
## its own way (`unmap`). What a bot presses; a person reads it off the box.
func press_for(want: Vector2i) -> Vector2i:
	var game: Script = MINI_GAMES.get(genre)
	if game != null and _has(game, "unmap"):
		return game.unmap(self, want)
	return -want if mirror else want


## The first time this attack is met: the dodge goes slower, and what lands in its first TEACH_MS shows how it works and does not
## hurt (each such hazard carries "demo").
func teach() -> void:
	pace *= TEACH_PACE
	demo_until = t0 + TEACH_MS
	print("dodge: %s met for the first time, a harmless first wave until +%d ms at pace %.2f" % [genre, int(TEACH_MS), pace])


## Stepping from square `from` to `to` at `t`: a close call for each thing about to land on `from` that `to` is clear of.
func _close_call(from: int, to: int, t: float) -> void:
	for h in hazards:
		if h.kind in CATCHES or t >= h.hit or h.hit - t > nerve_window or h.get("demo", false):
			continue
		if not h.cells.has(from) or h.cells.has(to) or _nerved.has(h.group):
			continue
		_nerved[h.group] = true
		close_calls += 1
		nerve_flash = t
		_pending.append({"type": "nerve"})
		print_verbose("dodge: close call, %.0f ms before a %s landed" % [h.hit - t, h.kind])


func is_over(t: float) -> bool:
	return t >= end_t


## Advances to time `t`. Returns events: {"type": "sound", "name"}, {"type": "beat"}, {"type": "hurt", "damage"},
## {"type": "shield"}, {"type": "nerve"} (a close call), {"type": "star"} and {"type": "heart"} (caught). The caller applies
## damage and decides what each is worth.
func update(t: float, rng: Rng) -> Array:
	var events: Array = _pending
	_pending = []
	_spawn(t, rng, events)
	if _bitten_dirty:
		_bitten_dirty = false
		_rebite(t)
	var here := Dodge.index(soul.x, soul.y)
	for h in hazards:
		if t >= h.hit and not h.sounded:
			h.sounded = true
			events.append({"type": "sound", "name": HIT_SOUNDS.get(h.kind, "")})
		if h.kind in CATCHES:
			if t >= h.hit and t < h.end and h.cells.has(here) and not h.get("taken", false):
				h.taken = true
				events.append({"type": "heart" if h.kind == "heart" else "star"})
				events.append({"type": "sound", "name": "good"})
			continue
		if h.get("demo", false):
			continue # a demonstration: it lands and shows how, and hurts nobody
		if not burning.is_empty() and t >= h.hit and t < h.end and h.cells.has(here): # on fire: the thing burns away
			h.end = t
			burn_flash = t
			events.append({"type": "burned", "kind": h.kind})
			events.append({"type": "sound", "name": "holy"})
			continue
		if t >= h.hit and t < h.end and h.cells.has(here) and t > iframes:
			iframes = t + (SAFE_SNAKE_MS if snake_charm else SAFE_MS)
			if shield:
				shield = false
				block_flash = t
				events.append({"type": "shield"})
				continue
			hit_flash = t
			hits += 1
			events.append({"type": "hurt", "damage": maxi(1, (Combat.DODGE_DAMAGE_BOSS if boss else Combat.DODGE_DAMAGE) + elite_damage - guard)})
	hazards = hazards.filter(func(h): return t < h.end)
	return events


func add_hazard(t: float, cells: Array, warn_ms: float, hit_ms: float, kind: String, extra := {}) -> void:
	if not kind in CATCHES:
		_added += 1
		if mood == "afraid" and _added % AFRAID_FALTERS == 0:
			return # it flinched: this one never comes
	if kind != "stomp" and bandit_charm:
		warn_ms *= WARN_BANDIT_SCALE
	warn_ms /= pace if kind != "stomp" else 1.0 # a stomp's warning is its beats, which are slowed already
	var live := {}
	for k in cells:
		if not blocked.has(k):
			live[k] = true
	var h := {"cells": live, "warn": t, "hit": t + warn_ms, "end": t + warn_ms + hit_ms, "kind": kind, "sounded": false, "group": "%s@%d" % [kind, roundi(t)]}
	h.merge(extra, true)
	if _spawning and h.hit < demo_until and not kind in CATCHES:
		h.demo = true
	_bite(h, t)
	hazards.append(h)
	_bitten_dirty = true


## Draws a hazard no sooner than SHOWN_AT_PACE_1 / pace before it lands (what it lights still lands when it would), but never
## later than the time to step from the worst of its squares to one that nothing lands on while it does. Something to catch, a
## demonstration and a trap that flashes and is remembered are left as they are, and so is a stomp on the beat. What lands with
## it can come later, so until it is drawn it is weighed again each time another hazard comes (`_rebite`).
func _bite(h: Dictionary, t: float) -> void:
	if h.kind in CATCHES or h.get("demo", false) or h.has("flash") or h.kind == "stomp" or h.cells.is_empty() or h.has("read"):
		return # a chart's beat (rules/beat_chart.gd) is drawn a beat ahead and read off its guide, which is drawn in good time
	var most := SHOWN_AT_PACE_1 * shown_scale / maxf(0.2, pace)
	var shown: float = minf(float(h.get("shows", h.hit - t)), h.hit - t)
	if shown <= most:
		return
	h._shown_full = shown # the most it may be drawn for: what the attack asked
	h.shows = clampf(_least_shown(h), most, shown)


## Each hazard not yet drawn is weighed again against the ones that came since, so it is drawn soon enough to step away from
## everything that lands with it.
func _rebite(t: float) -> void:
	for h in hazards:
		if h.has("_shown_full") and t < h.hit - float(h.shows):
			h.shows = clampf(_least_shown(h), float(h.shows), float(h._shown_full))


## The least warning that is fair on every square `h` lights: the steps from the worst of them to the nearest square that
## nothing lands on while it does (tools/kinds_test.gd's rule), SHOWN_PER_STEP each after the first.
func _least_shown(h: Dictionary) -> float:
	var busy := {}
	for o in hazards + [h]:
		if not o.kind in CATCHES and not o.get("demo", false) and o.hit < minf(h.end, h.hit + SHOWN_PER_STEP) and o.end > h.hit:
			for k in o.cells:
				busy[int(k)] = true
	var worst := 1
	for k in h.cells:
		var start := Vector2i(int(k) % Dodge.COLS, int(k) / Dodge.COLS)
		var seen := {start: 0}
		var queue := [start]
		var found := 0
		while not queue.is_empty() and found == 0:
			var c: Vector2i = queue.pop_front()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if not Dodge.in_box(n.x, n.y) or seen.has(n):
					continue
				var i := Dodge.index(n.x, n.y)
				if blocked.has(i):
					continue
				seen[n] = seen[c] + 1
				if not busy.has(i):
					found = seen[n]
					break
				queue.append(n)
		worst = maxi(worst, found if found > 0 else 1)
	return SHOWN_LEAST + SHOWN_PER_STEP * (worst - 1)


## Each kind of attack is a mini-game of its own (rules/minigames/): it adds this run's hazards as time passes.
func _spawn(t: float, rng: Rng, events: Array) -> void:
	if not MINI_GAMES.has(genre):
		push_error("dodge: no mini-game '%s'" % genre)
		return
	var game: Script = MINI_GAMES[genre]
	_spawning = true
	if not begun:
		begun = true
		if _has(game, "begin"):
			game.begin(self, rng)
	game.spawn(self, t, rng, events)
	_spawning = false
	if mood == "friendly" and t >= _next_gift:
		_drop_heart(t, rng)


## A friendly monster's attack, whichever it is, drops a heart now and then on a square nothing is coming for.
func _drop_heart(t: float, rng: Rng) -> void:
	_next_gift = t + GIFT_EVERY_MS
	var clear := []
	for k in Dodge.COLS * Dodge.ROWS:
		if not blocked.has(k) and not hazards.any(func(h): return not h.kind in CATCHES and h.cells.has(k)):
			clear.append(k)
	if clear.is_empty():
		return
	var at: int = rng.pick(clear)
	add_hazard(t, [at], GIFT_WARN_MS * pace, GIFT_STAYS_MS, "heart", {"at": at}) # (add_hazard undoes the pace: a heart falls as fast for anyone)


static var _methods := {}


## Whether an attack's script sets itself up first (`static func begin(run, rng)`).
static func has_begin(game: Script) -> bool:
	return _has(game, "begin")


## Whether an attack's script has the static function `method` (begin, key, unmap).
static func _has(game: Script, method: String) -> bool:
	if not _methods.has(game):
		var names := {}
		for m in game.get_script_method_list():
			names[m.name] = true
		_methods[game] = names
	return _methods[game].has(method)
