## Medusa (the gazer's trump): a gaze sweeps the box, a row at a time down and a column at a time across, and every square you
## step off turns to stone behind you. The stones crumble after a while, and never close you in, but each step costs room
## you will want when the gaze comes by. Plan the path, not the step.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 480.0 # between one line of the gaze and the next
const HIT_MS := 280.0
const JITTER_MS := 120
const LOW := 2 # the gaze sweeps between these lines, round the middle
const HIGH := 4
const WARN_MS := 620.0 # how long a line shows before it lands
const STONE_MS := 2300.0 # how long a stone stays
const MOST_STONES := 5
const MIN_ROOM := 7 # squares you can still walk over once a stone is down


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 200.0, "n": 0, "stones": [], "now": run.t0, "row": 2, "col": 4, "row_dir": 1, "col_dir": -1}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var mem: Dictionary = run.mem
	mem.now = t
	for s in mem.stones.duplicate():
		if t >= s.until:
			run.blocked.erase(s.k)
			mem.stones.erase(s)
	if t < mem.next:
		return
	var step := Kit.ms(run, STEP_MS, 300.0)
	mem.next = t + step + rng.int_range(0, JITTER_MS) # a line never comes on quite the beat
	var warn := Kit.warn(run, WARN_MS, 2)
	# a row on one beat, a column on the next, each moving on a square and turning round at the box's edge
	var row_turn: bool = mem.n % 2 == 0
	mem.n += 1
	var cells := []
	if row_turn:
		mem.row = _bounce(mem, "row_dir", mem.row)
		cells = Dodge.row_cells(mem.row)
	else:
		mem.col = _bounce(mem, "col_dir", mem.col)
		cells = Dodge.col_cells(mem.col)
	_clear_a_way(run, cells, warn)
	Kit.land(run, t, t + warn, cells, Kit.ms(run, HIT_MS, 220.0), "beam", {"at": cells[0], "mark": "eye", "mark_warn": true})


## The next line along: one more than the last, or one less once it has reached the edge.
static func _bounce(mem: Dictionary, key: String, at: int) -> int:
	var dir: int = mem.get(key, 1)
	if at + dir < LOW or at + dir > HIGH:
		dir = -dir
	mem[key] = dir
	return at + dir


## A stone you could not step round the gaze from is taken back: while you cannot reach a square off the line in the warning
## it gives, the oldest stone crumbles.
static func _clear_a_way(run, line: Array, warn: float) -> void:
	var steps := maxi(1, floori((warn - 80.0) / 200.0))
	while run.mem.stones.size() > 0 and _steps_off(run, line) > steps:
		var s: Dictionary = run.mem.stones.pop_front()
		run.blocked.erase(s.k)


static func _steps_off(run, line: Array) -> int:
	var dist := {run.soul: 0}
	var queue := [run.soul]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if not line.has(Dodge.index(c.x, c.y)):
			return dist[c]
		for d in Kit.DIRS:
			var n: Vector2i = c + d
			if Dodge.in_box(n.x, n.y) and not run.blocked.has(Dodge.index(n.x, n.y)) and not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	return 99


## Taking a step turns the square you leave to stone, unless that would leave you less room than MIN_ROOM. The step itself is
## the box's own.
static func key(run, d: Vector2i, _t) -> bool:
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
		return false
	var k := Dodge.index(run.soul.x, run.soul.y)
	run.blocked[k] = true
	if _room(run, to) < MIN_ROOM:
		run.blocked.erase(k)
		return false
	var mem: Dictionary = run.mem
	mem.stones.append({"k": k, "until": mem.get("now", 0.0) + Kit.ms(run, STONE_MS, 1400.0)})
	while mem.stones.size() > MOST_STONES:
		var old: Dictionary = mem.stones.pop_front()
		run.blocked.erase(old.k)
	return false


## How many squares can be walked to from `from`, stones in the way.
static func _room(run, from: Vector2i) -> int:
	var seen := {from: true}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in Kit.DIRS:
			var n: Vector2i = c + d
			if Dodge.in_box(n.x, n.y) and not run.blocked.has(Dodge.index(n.x, n.y)) and not seen.has(n):
				seen[n] = true
				queue.append(n)
	return seen.size()
