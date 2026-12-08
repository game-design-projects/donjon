## Battleship (the captain's game, docs/MONSTER_GAMES.md): a sea of four squares by four, with the captain's ships hidden in it,
## each two squares long. Left, right and down take your sights to another square (round the edge and back); up fires at the
## square they are on. A miss leaves a splash, a hit a burst; both squares of a ship hit, and it sinks. All sunk: something done
## right, and a new sea. A limited number of shots to do it in: out of them, the captain sails away (a hit) and the sea is new. A
## shot at a square already fired at is a shot wasted. One ship at level 1 and 2, two from level 3.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const SIDE := 4
const SHIPS := [1, 1, 2, 2, 2]
const SHOTS := [10, 10, 13, 12, 12] # by level
const DONE_MS := 450.0


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	print_verbose("battleship: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "board": [], "ships": [], "sunk": [], "left": 0, "cx": 1, "cy": 1, "pending": false,
		"done_at": -1e9, "shot_at": -1e9, "shot": -1, "out_at": -1e9, "owed": false, "charged": false}
	_lay(run)


static func _lay(run) -> void:
	var mem: Dictionary = run.mem
	mem.board = []
	mem.board.resize(SIDE * SIDE)
	mem.board.fill(0)
	mem.ships = []
	mem.sunk = []
	for i in SHIPS[run.level - 1]:
		for tries in 50:
			var along: bool = mem.rng.chance(0.5)
			var x: int = mem.rng.int_range(0, SIDE - (2 if along else 1))
			var y: int = mem.rng.int_range(0, SIDE - (1 if along else 2))
			var cells := [y * SIDE + x, y * SIDE + x + (1 if along else SIDE)]
			if mem.ships.all(func(s): return not s.has(cells[0]) and not s.has(cells[1])):
				mem.ships.append(cells)
				mem.sunk.append(false)
				break
	mem.left = SHOTS[run.level - 1]
	mem.pending = false
	mem.shot = -1


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	if mem.pending and t - float(mem.done_at) >= DONE_MS:
		_lay(run)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.board.is_empty() or mem.pending:
		return true
	if d.y < 0:
		_fire(run, t)
		return true
	if d.x != 0:
		mem.cx = posmod(int(mem.cx) + d.x, SIDE)
	else:
		mem.cy = posmod(int(mem.cy) + d.y, SIDE)
	run.tell({"type": "sound", "name": "tick"})
	return true


static func _fire(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var k: int = int(mem.cy) * SIDE + int(mem.cx)
	mem.left -= 1
	mem.shot = k
	mem.shot_at = t
	if mem.board[k] == 0:
		var hit := false
		for s in mem.ships:
			hit = hit or s.has(k)
		mem.board[k] = 2 if hit else 1
		run.tell({"type": "sound", "name": "hit" if hit else "bump"})
		for i in mem.ships.size():
			if not mem.sunk[i] and mem.ships[i].all(func(c): return mem.board[c] == 2):
				mem.sunk[i] = true
				run.tell({"type": "sound", "name": "good"})
	else:
		run.tell({"type": "sound", "name": "bump"}) # wasted
	if mem.sunk.all(func(x): return x):
		mem.pending = true
		mem.done_at = t
		run.win(null, 2, "good")
	elif mem.left <= 0:
		mem.out_at = t
		mem.owed = true # the hit lands with the next update
		mem.pending = true
		mem.done_at = t
