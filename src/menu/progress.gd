## What is kept between runs, whichever slot is played: the achievements earned, the embers, the boons bought with them (the
## features achievements and legacy), and the writing read on the walls (rules/lore.gd). One key each in the Store, so a damaged value counts as nothing, and `nosave` keeps it in memory.
extends RefCounted

const Achievements = preload("res://src/rules/achievements.gd")
const Legacy = preload("res://src/rules/legacy.gd")
const Lore = preload("res://src/rules/lore.gd")
const Trinkets = preload("res://src/rules/trinkets.gd")

const EARNED_KEY := "achievements"
const EARNED_AT_KEY := "achievements_at" # id -> when it was earned, in Unix seconds; one earned before this was kept has no entry
const EMBERS_KEY := "embers"
const RANKS_KEY := "legacy_ranks"
const LORE_KEY := "lore_read"
const TRINKETS_KEY := "trinkets" # the clans whose lord gave its trinket (rules/trinkets.gd)
const TRINKETS_GREY_KEY := "trinkets_grey" # the ones spent on the last champion: held, but no help until mended
const GOLD_MELTED_KEY := "gold_melted" # the true ending was reached: the hoard is in the walls
const RELIC_KEY := "relic" # VEXALITH'S RELIC is held: everyone believes what you type (stages/envoy_say.gd)
const PAID_KEY := "legacy_paid" # run seed -> what that run has paid so far: a run left, loaded and left again pays only what is new


static func earned() -> Array:
	var v = Store.get_value(EARNED_KEY, [])
	return v.filter(func(id): return Achievements.known(str(id))) if v is Array else []


static func earn(id: String) -> void:
	var all := earned()
	if not all.has(id):
		all.append(id)
		Store.set_value(EARNED_KEY, all)
		var at = Store.get_value(EARNED_AT_KEY, {})
		if not at is Dictionary:
			at = {}
		at[id] = int(Time.get_unix_time_from_system())
		Store.set_value(EARNED_AT_KEY, at)
		print("progress: earned %s, %d of %d" % [id, all.size(), Achievements.ids().size()])


## Every one earned -> when, in Unix seconds (0 for one earned before the day was kept).
static func earned_at() -> Dictionary:
	var at = Store.get_value(EARNED_AT_KEY, {})
	var out := {}
	for id in earned():
		var v = at.get(id, 0) if at is Dictionary else 0
		out[str(id)] = int(v) if v is float or v is int else 0
	return out


## What is known across runs that a counted achievement counts (Achievements.progress).
static func facts() -> Dictionary:
	return {"lore": lore_read().size()}


## The pieces of writing read on any run, by id.
static func lore_read() -> Array:
	var v = Store.get_value(LORE_KEY, [])
	return v.filter(func(id): return Lore.known(str(id))).map(func(id): return str(id)) if v is Array else []


static func read_lore(id: String) -> void:
	var all := lore_read()
	if Lore.known(id) and not all.has(id):
		all.append(id)
		Store.set_value(LORE_KEY, all)
		print("progress: read the writing %s, %d of %d" % [id, all.size(), Lore.total()])


## The clans whose trinket is held, on every run.
static func trinkets() -> Array:
	var v = Store.get_value(TRINKETS_KEY, [])
	return v.filter(func(clan): return Trinkets.known(str(clan))).map(func(clan): return str(clan)) if v is Array else []


static func keep_trinket(clan: String) -> void:
	var all := trinkets()
	var grey := trinkets_grey()
	if grey.has(clan): # mended: it is whole again
		grey.erase(clan)
		Store.set_value(TRINKETS_GREY_KEY, grey)
	if Trinkets.known(clan) and not all.has(clan):
		all.append(clan)
		Store.set_value(TRINKETS_KEY, all)
		print("progress: kept the trinket of %s, %d of %d" % [clan, all.size(), Trinkets.clans().size()])


static func trinkets_grey() -> Array:
	var v = Store.get_value(TRINKETS_GREY_KEY, [])
	return v.filter(func(clan): return Trinkets.known(str(clan))).map(func(clan): return str(clan)) if v is Array else []


## Every trinket held was spent on bringing the last champion back: all of them are grey now.
static func spend_trinkets() -> void:
	var grey := trinkets_grey()
	for clan in trinkets():
		if not grey.has(clan):
			grey.append(clan)
	Store.set_value(TRINKETS_GREY_KEY, grey)
	Store.set_value(TRINKETS_KEY, [])
	print("progress: %d trinkets spent, grey until mended" % grey.size())


static func gold_melted() -> bool:
	return Store.get_value(GOLD_MELTED_KEY, false) == true


## The true ending: the hoard is melted for good, and every trinket is whole again.
static func melt_gold() -> void:
	Store.set_value(GOLD_MELTED_KEY, true)
	Store.set_value(TRINKETS_KEY, Trinkets.clans())
	Store.set_value(TRINKETS_GREY_KEY, [])
	print("progress: the hoard is melted")


static func relic() -> bool:
	return Store.get_value(RELIC_KEY, false) == true


static func keep_relic() -> void:
	Store.set_value(RELIC_KEY, true)
	print("progress: VEXALITH'S RELIC is kept")


static func embers() -> int:
	var v = Store.get_value(EMBERS_KEY, 0)
	return maxi(0, int(v)) if v is float or v is int else 0


static func ranks() -> Dictionary:
	var v = Store.get_value(RANKS_KEY, {})
	var out := {}
	if v is Dictionary:
		for id in v:
			if Legacy.known(str(id)) and (v[id] is float or v[id] is int):
				out[str(id)] = clampi(int(v[id]), 0, Legacy.top_rank(str(id)))
	return out


## A run has ended, or been left for good, having earned `total` by now. What is new. A second end of the same run pays the difference.
static func pay(run_seed: int, total: int) -> int:
	var paid = Store.get_value(PAID_KEY, {})
	if not paid is Dictionary:
		paid = {}
	var key := str(run_seed)
	var new_embers := maxi(0, total - int(paid.get(key, 0)))
	paid[key] = maxi(total, int(paid.get(key, 0)))
	Store.set_value(PAID_KEY, paid)
	Store.set_value(EMBERS_KEY, embers() + new_embers)
	print("progress: run %s paid %d new embers, %d now" % [key, new_embers, embers()])
	return new_embers


## Buy the next rank of a boon. "bought", "poor" or "full".
static func buy(id: String) -> String:
	var all := ranks()
	var rank: int = all.get(id, 0)
	var cost := Legacy.next_cost(id, rank)
	if cost < 0:
		return "full"
	if embers() < cost:
		return "poor"
	all[id] = rank + 1
	Store.set_value(RANKS_KEY, all)
	Store.set_value(EMBERS_KEY, embers() - cost)
	print("progress: %s to rank %d for %d embers, %d left" % [id, rank + 1, cost, embers()])
	return "bought"
