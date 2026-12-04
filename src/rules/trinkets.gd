## The clans' trinkets: a lord whose test you pass gives you its clan's (the Burrow's orange, the Old Stone's ceramic tile, the
## Crew's dagger, the Coil's green snake egg), and it is yours on every later run. Each is a small help in a fight, smaller than
## a keepsake: a number here and one line where it applies. Hold all of them and the last champion's fight sets your soul on
## fire (rules/dodge_run.gd `burning`). `held` is the clans whose trinket is held (flow.trinkets; menu/progress.gd keeps it).
extends RefCounted

const Content = preload("res://src/rules/content.gd")

const ORANGE_MAX_HP := 2 # the Burrow's: more health from the start
const TILE_GUARD := 1 # the Old Stone's: taken off every hit of a monster's first attack
const DAGGER_DAMAGE := 1 # the Crew's: added to every strike that lands
const EGG_MERCY := 0.05 # the Coil's: added to the odds that a monster takes mercy


static func table() -> Dictionary:
	return Content.table("trinkets")


static func clans() -> Array:
	return table().trinkets.keys()


static func known(clan: String) -> bool:
	return table().trinkets.has(clan)


static func name_of(clan: String) -> String:
	return str(table().trinkets[clan].name)


static func text_of(clan: String) -> String:
	return str(table().trinkets[clan].text)


static func colour(clan: String) -> Color:
	return Color(str(table().trinkets[clan].colour))


## Whether every clan's trinket is held.
static func all(held: Array) -> bool:
	return clans().all(func(clan): return held.has(clan))


## The ones held, in the clans' own order (whatever order they were won in).
static func sorted(held: Array) -> Array:
	return clans().filter(func(clan): return held.has(clan))


## "THE ORANGE and THE DAGGER", for a line that says what is carried ("" with none).
static func words(held: Array) -> String:
	var names := sorted(held).map(func(clan): return name_of(clan))
	if names.is_empty():
		return ""
	return str(names[0]) if names.size() == 1 else "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]


## A clan's ending, for the end of a run that ended in its hall: {id, route, text, tail}; `id` names its story CG.
static func ending(clan: String) -> Dictionary:
	var e: Dictionary = table().trinkets[clan].ending
	return {"id": "end_" + clan, "route": str(e.route), "text": str(e.text), "tail": str(table().lines.tail) % [name_of(clan), text_of(clan)]}
