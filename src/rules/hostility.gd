## How hostile the run is to the monster you are fighting: its "heat", 0 on a friend's run, 0.5 neutral, 1 on the hate route.
## It is how hard that monster's attacks press: the same attack comes denser and faster as the run turns on you (`tempo`, a
## multiplier on the dodge's pace, rules/pace.gd), and the box's frame glows warmer with it (view/overlay.gd). The floor sets
## the rest. Its parts, all from what the game already keeps:
##   the route     how many you slew of all you finished (the header's ROUTE), counted fully once ROUTE_FIGHTS are done
##   the clan      its clan's anger (ANGRY, FURIOUS, ENRAGED) adds, its favour (FRIENDLY, TRUSTED, DEVOTED) takes away
##   the halls     halls gone cold add, beloved halls take a little away (rules/warmth.gd)
##   the monster   an angry one adds; a friendly or a frightened one takes away
##   the setting   EASY DODGE takes EASY away
## The top of the whole game is B5F at heat 1: there the attacks are a rhythm game's hardest charts (docs/ATTACKS.md).
## `route=hate|neutral|kind` (a flag, docs/DEVELOPMENT.md) sets the heat outright, for the test room.
extends RefCounted

const Clans = preload("res://src/rules/clans.gd")
const Feelings = preload("res://src/rules/feelings.gd")
const Warmth = preload("res://src/rules/warmth.gd")

const NEUTRAL := 0.5
const ROUTE := 0.2 # all slain: + this; all spared: - this
const ROUTE_FIGHTS := 6
const CLAN := 0.07 # a rank of its clan's anger adds this, a rank of its favour takes it away (three ranks each)
const HALLS := [0.08, 0.05, 0.02, 0.0, -0.04] # by Warmth level: cold, shut, wary, kind, beloved
const MOOD := {"angry": 0.05, "friendly": -0.06, "afraid": -0.03}
const EASY := 0.25
const TEMPO_SPAN := 0.2 # heat 1 runs this much faster than neutral, heat 0 this much slower
const PICKS := {"hate": 1.0, "neutral": 0.5, "kind": 0.0} # the `route=` flag


## The heat of a fight with `m` now, 0 to 1. `pick` is the `route=` flag's word ("" to read the run).
static func heat(state, m, easy: bool, pick := "") -> float:
	if PICKS.has(pick):
		return float(PICKS[pick])
	var h := NEUTRAL
	var spared := int(state.tally.spared)
	var slain := int(state.tally.slain)
	if spared + slain > 0:
		var share := float(slain) / (spared + slain) # 0 all spared, 1 all slain
		h += ROUTE * (share * 2.0 - 1.0) * minf(1.0, float(spared + slain) / ROUTE_FIGHTS)
	h += CLAN * Clans.rank(Clans.hostility_of(state, m.species))
	h -= CLAN * Clans.favour_rank(Clans.favour_of(state, m.species))
	h += float(HALLS[clampi(Warmth.level(Warmth.of(state)), 0, HALLS.size() - 1)])
	h += float(MOOD.get(Feelings.mood(m), 0.0))
	if easy:
		h -= EASY
	return clampf(h, 0.0, 1.0)


## What the heat does to the dodge's pace: 1 at neutral, 1 + TEMPO_SPAN on the hate route, 1 - TEMPO_SPAN on a friend's.
static func tempo(h: float) -> float:
	return 1.0 + TEMPO_SPAN * (clampf(h, 0.0, 1.0) - NEUTRAL) * 2.0
