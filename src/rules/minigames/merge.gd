## Merge (the slime's game, docs/MONSTER_GAMES.md): blobs of slime sit on a board four squares by four. An arrow tilts the
## board: every blob slides that way as far as it goes, and two blobs of one size that meet become one blob a size bigger (each
## blob joins once a tilt). Every tilt that moves something lets a new little blob drip in, and drips keep coming by themselves
## too; a board with no room left for a drip spills over you (a hit) and its little blobs drain away. A blob grown to full size
## (`BIG`) is something done right, and the slime takes it back. A tilt takes a moment, and keys in it count for nothing. One
## square of the tray's edge is a drain: tilt that way while blobs lie in its line and they slide out and are lost (a hit). A
## higher level drips faster and asks a bigger blob, and from level 3 a stone that never joins sits on the board.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const N := 4 # the board's side
const LASTS_MS := 8000.0
const NEEDS := [2, 2, 2, 2, 2] # full-grown blobs, by level
const BIG := [3, 3, 4, 4, 4] # the size a blob is full-grown at, by level: 3 is four little ones, 4 is eight
const TILT_MS := 240.0 # a tilt takes this long; keys meanwhile do nothing
const DRIP_MS := [1500.0, 1300.0, 1150.0, 1000.0, 850.0] # by level, divided by the press and the level's speed
const DRIP_LEAST_MS := 380.0
const STONE_FROM := 3
const START := 4 # blobs on the board when it starts
const STONE := -1 # a stone's size


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = NEEDS[run.level - 1]
	run.lasts(LASTS_MS)
	var board := []
	board.resize(N * N)
	board.fill(0)
	var mem := {"board": board, "rng": Rng.new(rng.int_range(1, 1 << 30)), "drip": run.t0 + drip_ms(run), "joined": {}, "dripped": -1,
		"spilt_at": -1e9, "tilted_at": -1e9, "tilt": Vector2i.ZERO, "grown_at": -1e9, "grown": -1}
	run.mem = mem
	var side: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][mem.rng.int_range(0, 3)]
	mem.drain = {"side": side, "line": mem.rng.int_range(0, N - 1)}
	if run.level >= STONE_FROM:
		board[_empty(run)[mem.rng.int_range(0, N * N - 1)]] = STONE
	for i in START:
		_drop(run, -1.0)


## How often a drip comes. Not slowed by an easy pace: the drips are what the blobs grow from, so fewer would make it harder.
static func drip_ms(run) -> float:
	return maxf(DRIP_LEAST_MS, DRIP_MS[run.level - 1] / (run.intensity * run.LEVEL_SPEED[run.level]))


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if t >= mem.drip:
		mem.drip = t + drip_ms(run)
		if not _drop(run, t):
			_spill(run, t, events)


## The arrows tilt the board.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("board"):
		return true
	if t - float(mem.tilted_at) < TILT_MS:
		return true
	var lost := drained(mem.board, mem.drain, d)
	if not lost.is_empty():
		for k in lost:
			mem.board[k] = 0
		mem.lost_at = t
		mem.owed = true # lost down the drain: the hit lands with the next update
	var res := tilt(mem.board, d)
	if not res.moved and lost.is_empty():
		run.tell({"type": "sound", "name": "bump"})
		return true
	mem.board = res.board
	mem.joined = {}
	for k in res.joined:
		mem.joined[k] = t
		if mem.board[k] >= BIG[run.level - 1]:
			mem.board[k] = 0 # full-grown: the slime takes it back
			mem.grown_at = t
			mem.grown = k
			run.win(null, 1, "good")
	mem.tilted_at = t
	mem.tilt = d
	if res.joined.is_empty():
		run.tell({"type": "sound", "name": "tick"})
	if not _drop(run, t):
		_spill(run, t)
	return true


## The squares whose blobs a tilt along `d` loses down the drain: in its line, from the drain back to the first stone.
static func drained(board: Array, drain: Dictionary, d: Vector2i) -> Array:
	if d != drain.side:
		return []
	var out := []
	for i in N:
		var k := _cell(int(drain.line), i, d)
		if board[k] == STONE:
			break
		if board[k] > 0:
			out.append(k)
	return out


## The board after tilting it along `d`: {board, moved, joined: [the squares where blobs joined]}. Pure, for the bot too.
static func tilt(board: Array, d: Vector2i) -> Dictionary:
	var out := board.duplicate()
	var joined := []
	var moved := false
	for line in N:
		var cells := []
		for i in N:
			cells.append(_cell(line, i, d))
		# cells[0] is the far end, where things slide to
		var vals := []
		for k in cells:
			vals.append(out[k])
		var res := []
		var res_joined := []
		var stones := {}
		for i in N:
			if vals[i] == STONE:
				stones[i] = true
		var i := 0
		var write := 0
		var segment_start := 0
		var merged_last := false
		while i < N:
			if stones.has(i):
				while res.size() < i:
					res.append(0)
				res.append(STONE)
				write = i + 1
				segment_start = write
				merged_last = false
				i += 1
				continue
			if vals[i] > 0:
				if res.size() > segment_start and res[-1] == vals[i] and not merged_last:
					res[-1] = vals[i] + 1
					res_joined.append(res.size() - 1)
					merged_last = true
				else:
					res.append(vals[i])
					merged_last = false
			i += 1
		while res.size() < N:
			res.append(0)
		for j in N:
			if out[cells[j]] != res[j]:
				moved = true
			out[cells[j]] = res[j]
		for j in res_joined:
			joined.append(cells[j])
	return {"board": out, "moved": moved, "joined": joined}


## The `i`th square from the far end of line `line`, tilting along `d`.
static func _cell(line: int, i: int, d: Vector2i) -> int:
	if d.x != 0:
		var c := i if d.x < 0 else N - 1 - i
		return line * N + c
	var r := i if d.y < 0 else N - 1 - i
	return r * N + line


static func _empty(run) -> Array:
	var out := []
	for k in N * N:
		if run.mem.board[k] == 0:
			out.append(k)
	return out


## A little blob drips onto an empty square. False when there is none.
static func _drop(run, t: float) -> bool:
	var empty := _empty(run)
	if empty.is_empty():
		return false
	var k: int = empty[run.mem.rng.int_range(0, empty.size() - 1)]
	run.mem.board[k] = 1
	run.mem.dripped = k
	run.mem.dripped_at = t
	return true


## No room: the board spills over you and its little blobs drain away.
static func _spill(run, t: float, events = null) -> void:
	run.hurt(t, events)
	run.mem.spilt_at = t
	for k in N * N:
		if run.mem.board[k] == 1:
			run.mem.board[k] = 0
	print_verbose("merge: no room, it spilt")
