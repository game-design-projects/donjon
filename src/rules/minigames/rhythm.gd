## Rhythm: it stomps on the beat. A new stomp every other beat, shown two beats ahead, landing on the beat.
##
## With the fight's music charted (data/charts/, the dodge stage feeds `run.music` as it does for DRUMS) the stomps land on the
## music instead: on the kettle strokes and the bass line's strongest attacks (the chart's level 1, its level 2 when the foe
## presses hard), never two closer than MIN_GAP_MS, each shown LEAD_BEATS of the music's beats before it lands, and the box's
## frame pulses on the music's beat. Without music it keeps its own beat, as before.
extends RefCounted

const Beats = preload("res://src/rules/minigames/beats.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LEAD_BEATS := 2.0 # a stomp shows this many of the music's beats before it lands
const MIN_GAP_MS := 650.0 # never two stomps closer than this
const HARD := 1.15 # at this intensity it stomps on the denser chart level
const HIT_MS := 240.0


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	if run.music.has("now_ms") and ResourceLoader.exists("res://data/charts/%s.json" % str(run.music.get("track", ""))):
		_on_music(run, t, events)
		return
	var beat_ms := 600.0 / sqrt(run.intensity * run.pace)
	var b := floori((t - run.t0) / beat_ms)
	if b <= run.beat:
		return
	run.beat = b
	run.pulse = t
	events.append({"type": "beat"})
	events.append({"type": "sound", "name": "tick"})
	if b % 2 == 1:
		return
	var pattern: int = (b * 5 + run.foe_turn % 3) % Dodge.stomp_count()
	run.add_hazard(t, Dodge.stomp_cells(pattern, run.soul), beat_ms * 2.0, HIT_MS, "stomp", {"beat_hit": true})


## Stomps on the music's accents, read from its chart, each shown as soon as it is LEAD_BEATS away.
static func _on_music(run, t: float, events: Array) -> void:
	if not run.mem.has("chart"):
		var c := Beats.chart(str(run.music.track))
		run.mem.chart = c
		run.mem.m0 = float(run.music.now_ms) + (run.t0 - float(run.music.now_t))
		run.mem.last_ms = -1e9
		run.mem.count = 0
	var c: Dictionary = run.mem.chart
	var beat: float = 60000.0 / float(c.bpm)
	var now := Beats.music_ms(run, t)
	var b := floori(now / beat)
	if b > run.beat:
		run.beat = b
		run.pulse = t
		events.append({"type": "beat"})
	var lead: float = beat * LEAD_BEATS
	var notes: Array = c.levels["2" if run.intensity >= HARD else "1"]
	var loop: float = float(c.loop_ms)
	var lap := floorf((now + lead) / loop)
	for l in [lap - 1.0, lap]:
		for n in notes:
			var ms: float = l * loop + float(n[0])
			if ms <= float(run.mem.last_ms) or ms > now + lead or ms - float(run.mem.last_ms) < MIN_GAP_MS or ms < now + lead * 0.5:
				continue
			run.mem.last_ms = ms
			var pattern: int = (int(run.mem.count) * 5 + run.foe_turn % 3) % Dodge.stomp_count()
			run.mem.count = int(run.mem.count) + 1
			run.add_hazard(t, Dodge.stomp_cells(pattern, run.soul), ms - now, HIT_MS, "stomp", {"beat_hit": true, "music_ms": ms})
