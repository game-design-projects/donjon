## Drums: four lanes, one for each arrow (left, down, up, right), and notes falling down them to a line near the bottom. Press
## a lane's arrow as its note crosses the line. The notes are the music's: the fight's own theme (Abdulla's, `music-set`) is
## charted from its MIDI in data/charts/<track>.json (tools/music/chart_from_midi.py, every note checked against the shipped
## audio within 20 ms) by the music's layers: level 1 the kettle and the bass line's strongest attacks, 2 the theme's long notes
## and phrase starts, 3 the whole theme, 4 the counter-line, 5 two layers at once as chords. The game takes the stretch of the chart that is coming up in the music as it starts, and judges a press
## against the music's own clock (`run.music`, fed by the dodge stage from the player that is playing it), so a press on the
## sound is a press on the note. A note let past is a hit on you; so, from level 3, is drumming where no note is, so mashing
## stops working. A run of mistakes costs one hit, not one each.
extends RefCounted

const Content = preload("res://src/rules/content.gd")
const Rng = preload("res://src/utils/rng.gd")

const LANES := [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0)] # left to right: left, down, up, right
const FALL_BEATS := 4.0 # how long a note takes to fall to the line, in the music's beats
const COUNT_IN_MS := 300.0 # after the card goes, before the first note may reach the line, besides its fall
const SONG_MS := 7000.0 # the stretch of the chart a game plays
const TAIL_MS := 450.0 # after the last note's window, before the box closes
const WINDOW_MS := 150.0 # either side of a note, at pace 1 and level 1
const WINDOW_LEAST_MS := 90.0
const WINDOW_TIGHTER := 0.06 # the window narrows by this share each level
const MISS_REST_MS := 1600.0 # after a miss or a stray hurts, more of them this soon only clunk
const FEWEST := 3 # a stretch with fewer notes than this (a quiet part of the tune) plays on QUIET_MORE_MS longer
const QUIET_MORE_MS := 1600.0
const TRACK := "set-fight" # the chart played when the music has none (the foe's own tune, or no music)


## The chart of `track`, or the fight theme's.
static func chart(track: String) -> Dictionary:
	var name := track if ResourceLoader.exists("res://data/charts/%s.json" % track) else TRACK
	return Content.table("charts/" + name)


## Where the music is at game time `t`, in the chart's ms (not wrapped round the loop): from the stage's last reading of the
## player when there is one, else counted from where it was when the game began.
static func music_ms(run, t: float) -> float:
	var m: Dictionary = run.music
	if m.has("now_ms"):
		return float(m.now_ms) + (t - float(m.now_t))
	return float(run.mem.get("m0", 0.0)) + (t - run.t0)


static func begin(run, _rng: Rng) -> void:
	run.taps = true
	run.free = true
	run.hearts = false
	var c := chart(str(run.music.get("track", TRACK)))
	var loop: float = float(c.loop_ms)
	var beat: float = 60000.0 / float(c.bpm)
	var fall: float = beat * FALL_BEATS
	var window := window_ms(run)
	var m0: float = float(run.music.now_ms) + (run.t0 - float(run.music.now_t)) if run.music.has("now_ms") else 0.0
	var level_notes: Array = c.levels[str(run.level)]
	var from: float = m0 + COUNT_IN_MS + fall
	var span: float = SONG_MS - COUNT_IN_MS - fall - window
	var notes: Array = _stretch(level_notes, loop, from, from + span, run.t0 - m0)
	if notes.size() < FEWEST: # a quiet stretch of the tune: it plays on a little longer
		notes = _stretch(level_notes, loop, from, from + span + QUIET_MORE_MS, run.t0 - m0)
	var last: float = notes.back().t if not notes.is_empty() else run.t0 + SONG_MS
	run.mem = {"beat": beat, "fall": fall, "window": window, "start": run.t0 + (from - m0), "notes": notes, "next_beat": -2, "m0": m0,
		"flash": [-1e9, -1e9, -1e9, -1e9], "stray": [-1e9, -1e9, -1e9, -1e9], "rest_until": -1e9, "track": str(c.track)}
	run.needs = maxi(1, roundi(notes.size() / 2.0))
	run.lasts(last - run.t0 + window + TAIL_MS)
	print_verbose("beats: %s from %.0f ms, %d notes, window %.0f ms, needs %d" % [c.track, m0, notes.size(), window, run.needs])


## The chart's notes from `a` to `b` (music ms, unwrapped: a stretch may run past the loop's end into its start), each with the
## game time it reaches the line at (`shift` turns music ms into game time) and its music time to be judged by.
static func _stretch(level_notes: Array, loop: float, a: float, b: float, shift: float) -> Array:
	var out := []
	var lap := floorf(a / loop)
	while lap * loop <= b:
		for n in level_notes:
			var ms: float = lap * loop + float(n[0])
			if ms >= a and ms <= b:
				out.append({"t": ms + shift, "ms": ms, "lane": int(n[1]), "state": 0, "done_at": 0.0})
		lap += 1.0
	out.sort_custom(func(x, y): return x.ms < y.ms)
	return out


## Either side of a note, how early or late a press still strikes it: wider at an easy pace, a little tighter each level.
static func window_ms(run) -> float:
	var w: float = WINDOW_MS / sqrt(run.pace) * (1.0 - WINDOW_TIGHTER * (run.level - 1))
	return maxf(WINDOW_LEAST_MS, w)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var b := floori((music_ms(run, t) - float(mem.m0)) / mem.beat)
	if b >= mem.next_beat:
		mem.next_beat = b + 1
		run.pulse = t
		events.append({"type": "beat"})
	var now := music_ms(run, t)
	for n in mem.notes:
		if n.state == 0 and now > n.ms + mem.window:
			n.state = 2
			n.done_at = t
			if t >= mem.rest_until and run.hurt(t, events):
				mem.rest_until = t + MISS_REST_MS
				print_verbose("beats: a note in lane %d went past, %.0f ms after the line" % [n.lane, now - n.ms])


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return true
	var lane := LANES.find(d)
	var now := music_ms(run, t) # judged on the music's clock: a press on the sound is a press on the note
	var best = null
	for n in mem.notes:
		if n.state == 0 and n.lane == lane and absf(now - n.ms) <= mem.window and (best == null or absf(now - n.ms) < absf(now - best.ms)):
			best = n
	if best != null:
		best.state = 1
		best.done_at = t
		mem.flash[lane] = t
		run.win(null, 4)
		return true
	mem.stray[lane] = t
	if run.level >= 3 and t >= mem.rest_until and run.hurt(t):
		mem.rest_until = t + MISS_REST_MS
		print_verbose("beats: a stray beat in lane %d hurts" % lane)
	else:
		run.tell({"type": "sound", "name": "bump"})
	return true
