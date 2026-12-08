## A monster's own attacks: each kind has four (data/kinds.json `attacks`): its signature dodge first, then three games of its own
## (docs/MONSTER_GAMES.md), the last of them its trump. This says which one it fights with on a turn of its own.
##
##   the opening   its first three own turns show its first three attacks in order: the signature, then the second, the third
##   the trump     its fourth comes the first own turn it fights at half its health or less ("cornered"); a friendly monster
##                 holds it back, and a clan's elite is furious enough to bring it out as its fourth turn whatever its health
##   after that    it goes round the ones it has shown, never the same twice running: the first three while it holds its
##                 trump back, all four once it has used it (any of the first three it had not shown yet come first)
##   test room     it simply goes round all four in order, so a tester sees every one in four turns
##   `attack=N`    (a flag, docs/DEVELOPMENT.md) every turn is its Nth attack, or the attack named N
##
## An own turn is a turn that is not a mini-game's (rules/stakes.gd `turn`: every `every`th is one when the flow rotates them in).
## Nothing here rolls a die: the same monster on the same turn always fights the same way, so a view can say what is coming.
extends RefCounted

const Content = preload("res://src/rules/content.gd")
const Kinds = preload("res://src/rules/kinds.gd")

const OPENING := 3 # how many attacks a monster shows before its trump
const TRUMP := 3 # the index of the trump among a kind's four
const CORNERED_AT := 0.5 # the share of its health at or under which it brings the trump out


## The attacks monster `m` has, in order (its signature first): its kind's, those the game knows (`known` is the set of attack
## ids that have a script, DodgeRun.MINI_GAMES); just its own `genre` when its kind has no list, or when `genre` is not the
## first of it (an old save, or a monster turned into something else).
static func list_of(m, known: Dictionary) -> Array:
	var own := str(m.genre)
	var k := Kinds.info(str(m.kind))
	var listed: Array = k.get("attacks", [])
	if listed.is_empty() or str(listed[0]) != own:
		return [own]
	return listed.map(func(g): return str(g)).filter(func(g): return known.has(g) and Content.table("encounter").genres.has(g))


## Its own turns before this one: `turn` counts every dodge it has fought, and with mini-games rotating in every `every`th is not
## its own (`every` 0: none is a mini-game's).
static func own_turn(turn: int, every: int) -> int:
	return turn - floori((turn + 1) / float(every)) if every > 0 else turn


## Whether it fights at half its health or less.
static func is_cornered(m) -> bool:
	return m.max_hp > 0 and float(m.hp) <= float(m.max_hp) * CORNERED_AT


## The own turn on which it brought its trump out, or would now: -1 while it holds it back. `mood` is Feelings.mood(m).
static func cornered_on(m, n: int, mood := "") -> int:
	if m.get("elite") == true:
		return mini(OPENING, int(m.cornered)) if int(m.cornered) >= 0 else (n if is_cornered(m) and n < OPENING else OPENING)
	if mood == "friendly":
		return -1 # it holds back the worst it has for someone it likes
	if int(m.cornered) >= 0:
		return int(m.cornered)
	return n if is_cornered(m) else -1


## Which of its `count` attacks (an index) it fights with on own turn `n`, given the own turn `cornered` it brought its trump out
## on (-1: not yet). `testing`: simply round all of them.
static func index_on(count: int, n: int, cornered: int, testing := false) -> int:
	if count <= 1:
		return 0
	if testing:
		return n % count
	var opening := mini(count, OPENING)
	if count <= TRUMP or cornered < 0 or n < cornered:
		return n if n < opening else n % opening
	if n == cornered:
		return TRUMP
	var unseen: Array = range(mini(cornered, opening), opening) # the first three it had not shown before its trump
	var k := n - cornered - 1
	if k < unseen.size():
		return unseen[k]
	return (k - unseen.size()) % count


## The attack monster `m` fights with on its turn `turn`. `opts`: "every" (mini-games rotate in every that many turns, 0 none),
## "mood" (Feelings.mood), "testing" (the test room), "forced" (the `attack=` flag: "1".."4" or an attack id), "known" (the
## attack ids that have a script).
static func pick(m, turn: int, opts := {}) -> String:
	var known: Dictionary = opts.get("known", {})
	var list := list_of(m, known)
	var forced := str(opts.get("forced", ""))
	if forced != "":
		if forced.is_valid_int():
			return str(list[clampi(int(forced) - 1, 0, list.size() - 1)])
		if known.has(forced):
			return forced
	var n := own_turn(turn, int(opts.get("every", 0)))
	var i := index_on(list.size(), n, cornered_on(m, n, str(opts.get("mood", ""))), bool(opts.get("testing", false)))
	return str(list[i])


## What a monster's own turn shows of its list, for the log and the test room: "2/4".
static func slot_of(m, genre: String, known: Dictionary) -> String:
	var list := list_of(m, known)
	var i := list.find(genre)
	return "%d/%d" % [i + 1, list.size()] if i >= 0 and list.size() > 1 else ""
