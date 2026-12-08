## Jump chain's bot: the first jump of a chain that takes every pawn (JumpChain.explore tells which ones can). Its slip (the WATCH
## card's mistake) jumps where no chain can take them all.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const JumpChain = preload("res://src/rules/minigames/jumpchain.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}
static var _memo := {}


## The jumps that can be made now, with the state each leaves and where it can all end from there.
static func _options(run) -> Array:
	var mem: Dictionary = run.mem
	var out := []
	for d in NAMES:
		var to: Vector2i = JumpChain.landing(run, run.soul, d, mem.pawns)
		if to.x < 0:
			continue
		var rest: Array = mem.pawns.duplicate()
		var over: Vector2i = run.soul + d
		rest.erase(Dodge.index(over.x, over.y))
		out.append([NAMES[d], JumpChain.explore(run, to, rest)])
	return out


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("all", []).is_empty() or mem.pending:
		return ""
	var id := "%s|%s|%d" % [run.soul, str(mem.pawns), hash(run.blocked.keys())]
	if not _memo.has(id):
		_memo[id] = ""
		for o in _options(run):
			if o[1].win:
				_memo[id] = o[0]
				break
	return _memo[id]


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("all", []).is_empty() or mem.pending:
		return ""
	for o in _options(run):
		if not o[1].win:
			return o[0]
	return ""
