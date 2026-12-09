## Rhythm: it stomps on the beat. A new stomp every other beat, shown two beats ahead, landing on the beat. Now and then a stomp
## sends a shock down onto your square, and the squares you would step to are lit until the last moment before it lands.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const BEAT_MS := 520.0
const SHOCK := 0.3 # of the stomps, how many send a shock onto your square
const SHOCK_HIT_MS := 240.0
const GAP_MS := Vector2(70.0, 125.0) # how long before a shock lands the squares beside yours clear (Kit.squeeze)


static func begin(run, rng: Rng) -> void:
	run.mem = {"offset": rng.real()} # where in a beat the first one falls, as a share of it


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var beat_ms := BEAT_MS / sqrt(run.intensity * run.pace)
	var b := floori((t - run.t0) / beat_ms + run.mem.offset)
	if b <= run.beat:
		return
	run.beat = b
	run.pulse = t
	events.append({"type": "beat"})
	events.append({"type": "sound", "name": "tick"})
	if b % 2 == 1:
		return
	var pattern: int = (b * 5 + run.foe_turn % 3) % Dodge.stomp_count()
	run.add_hazard(t, Dodge.stomp_cells(pattern, run.soul), beat_ms * 2.0, 240.0, "stomp", {"beat_hit": true})
	if rng.chance(SHOCK):
		var gap := Kit.squeeze_gap(run, GAP_MS.x + (GAP_MS.y - GAP_MS.x) * rng.real())
		var k := Dodge.index(run.soul.x, run.soul.y)
		Kit.squeeze(run, t, Kit.squeeze_at(t, gap), [k], SHOCK_HIT_MS, "goo", gap, 160.0, {"at": k})
