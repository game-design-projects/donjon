## Reading the player's typed words with keyword cues: the local stand-in for a mind that understands language.
## The cues and the filler words live in data/words.json.
extends RefCounted

const Content = preload("res://src/rules/content.gd")
const Odds = preload("res://src/rules/odds.gd")

## Each cue counts at most this many times, so repeating a word doesn't drown out the rest.
const CUE_CAP := 2
const CUE_WEIGHT := 1.5
const CUE_BIAS := -0.6
const OTHER_LOGIT := 0.3
const GIBBERISH_NO_WORDS := 0.95
const GIBBERISH_MIN := 0.02
const GIBBERISH_MAX := 0.97

static var _cues := {} # intent -> RegEx, built on first use
static var _money: RegEx
static var _word := RegEx.create_from_string("[a-z']+")
static var _vowel := RegEx.create_from_string("[aeiouy]")
static var _consonants := RegEx.create_from_string("[^aeiouy']+")
static var _triple := RegEx.create_from_string("(.)\\1\\1")
static var _mash := RegEx.create_from_string("asdf|qwer|zxcv|jkl|hjk")
static var _number := RegEx.create_from_string("\\d[\\d,]*(\\.\\d+)?")
## A sound a slime would make: bloop, blorp, glub, squelch, splat, plop, slurp, wobble, however long it is drawn out.
static var _slimy := RegEx.create_from_string("b+l+[aou]+r*[bp]+|g+l+[aou]+r*[bp]+|s+q+u+[ei]+l*[cs]+h*|s+p+l+[ao]+[tsr]+[sh]*|p+l+o+p+|s+[lc]*h*l+[uo]+r+p+|w+o+b+l+e+|g+u+r+g+l+e+|b+l+[ou]+b+")


const HISS_SHORT := 2 # a run of s this long is no hiss at all ("hiss")
const HISS_LONG := 8 # and one this long is all a hiss can be
const MONOTONE_WORDS := 3
const NICE := ["nice", "cute", "lovely", "love", "great", "good", "best", "beautiful", "pretty", "cool", "awesome", "sweet", "kind", "adorable", "wonderful", "amazing", "friend", "brave", "smart", "soft", "like you", "happy", "proud", "perfect", "favourite", "favorite", "handsome", "shiny"]
const MEAN := ["ugly", "stupid", "hate", "gross", "dumb", "disgusting", "die", "kill", "worthless", "not nice", "not cute", "not good"]
const SNAKES := ["snake", "serpent", "cobra", "viper", "python", "coil"]
const SCARY := ["scary", "terrifying", "deadly", "huge", "giant", "enormous", "dangerous", "venom", "poison", "strong", "powerful", "fire", "fly", "flies", "impressive", "eat", "swallow", "kill", "fear", "afraid", "monster", "immortal", "invincible", "magic", "curse", "army", "thousand", "million", "big", "fast", "smart", "unstoppable", "legend", "feet long", "tall", "teeth", "fangs", "explode", "laser", "ghost"]
const COOL := ["amazing", "awesome", "cool", "huge", "giant", "enormous", "mighty", "majestic", "beautiful", "fierce", "powerful", "strong", "golden", "shiny", "glorious", "magnificent", "epic", "great", "big", "fiery", "fire", "scary", "terrifying", "brave", "wise", "ancient", "fast", "deadly", "gorgeous", "incredible", "legendary", "massive", "radiant", "sparkly", "sparkling", "noble", "proud", "wonderful", "fantastic", "badass", "fearsome", "best", "tall", "glowing", "elegant", "stunning"]
const VALUABLE := ["gold", "diamond", "crown", "jewel", "gem", "ruby", "emerald", "sapphire", "treasure", "bank", "vault", "car", "yacht", "ship", "castle", "palace", "house", "mansion", "painting", "mona lisa", "million", "billion", "thousand", "fortune", "necklace", "ring", "rolex", "watch", "throne", "hoard", "dragon", "kingdom", "museum", "jet", "plane", "bitcoin", "ferrari", "lamborghini", "pearl", "silver", "platinum", "artifact", "relic", "priceless", "expensive", "moon", "sun", "planet", "heart"]
const VALUABLE_FROM := 1000.0 # a number this big is a price worth bragging about
const TAKING := ["take", "grab", "keep", "steal", "mine", "pocket", "rich", "want"]
const DRAGONS := ["dragon", "drake", "wyrm", "vexalith"]
const SONG := ["la la", "lala", "la-la", "lullaby", "hush", "sleep", "rock-a-bye", "rockabye", "twinkle", "goodnight", "good night", "dream", "baby", "little", "sing", "song", "hum", "~", "♪", "ooh", "shh"]
const DULL := ["paint", "dry", "grass", "wait", "queue", "line", "nothing", "tax", "homework", "lecture", "meeting", "wall", "dust", "sand", "count", "math", "school", "boring", "watch", "traffic", "paperwork", "rock", "stone", "grey", "gray", "still"]
const FALLING := ["fall", "fell", "drop", "crush", "land on", "squash", "smash", "let go", "flatten", "plummet", "gravity"]
const RICHES := ["gold", "money", "coin", "rich", "cash", "wealth", "treasure", "loot"]
const EXCUSES := ["because", "sorry", "traffic", "dog", "ate", "lost", "forgot", "had to", "couldn't", "could not", "sick", "robbed", "stole", "stuck", "busy", "fault", "but "]
const EXCUSE_WORDS := 4
const YES := ["yes", "yeah", "yep", "yup", "ya", "aye", "sure", "absolutely", "definitely", "love", "like", "great", "perfect", "course", "totally", "indeed", "home", "best", "awesome", "amazing", "nice", "good", "fun"]
const NO := ["no", "nope", "nah", "not", "don't", "dont", "never", "hate", "awful", "terrible", "bad", "worst", "scary", "dislike", "horrible", "can't", "cant"]
const HEAVY_WORDS := ["ton", "tons", "tonne", "tonnes", "mountain", "boulder", "elephant", "whale", "planet", "very heavy", "so heavy", "super heavy", "really heavy", "extremely heavy", "heavy as", "heavier than", "infinite", "million", "billion", "thousand", "anvil", "a house", "a castle", "black hole"]
const HEAVY_FROM := 200.0 # a number this big is heavy with no unit, or in pounds; a kilo counts double
const LIKING := ["like", "love", "fond", "care", "adore", "think of", "think about", "feel about", "feelings", "opinion", "hate", "how about"]

static func _cue_patterns() -> Dictionary:
	if _cues.is_empty():
		var cues: Dictionary = Content.table("words").cues
		for intent in cues:
			_cues[intent] = RegEx.create_from_string(cues[intent])
	return _cues


## How many cues of each intent the text contains.
static func cue_counts(text: String) -> Dictionary:
	var t := text.to_lower()
	var out := {}
	var patterns := _cue_patterns()
	for intent in patterns:
		out[intent] = patterns[intent].search_all(t).size()
	return out


## How likely the text is nonsense (keyboard mashing, no vowels, repeated letters). Known cue words pull it down.
static func gibberish_odds(text: String) -> float:
	var t := text.to_lower().strip_edges()
	var words: Array[String] = []
	for m in _word.search_all(t):
		words.append(m.get_string())
	if words.is_empty():
		return GIBBERISH_NO_WORDS
	var common: Array = Content.table("words").common
	var bad := 0
	for w in words:
		if common.has(w) or w.length() <= 2:
			continue
		var vowels := _vowel.search_all(w).size()
		var run := 0
		for m in _consonants.search_all(w):
			run = maxi(run, m.get_string().length())
		if vowels == 0 or run >= 4 or _triple.search(w) != null or _mash.search(w) != null or float(vowels) / w.length() < 0.15:
			bad += 1
	var cue_total := 0
	for n in cue_counts(t).values():
		cue_total += n
	var odds := float(bad) / words.size() - cue_total * 0.15
	if words.size() == 1 and cue_total == 0:
		odds += 0.2
	return clampf(odds, GIBBERISH_MIN, GIBBERISH_MAX)


## Intent -> probability for what was typed: the cue intents, "other", and "gibberish". Adds up to 1.
static func read(text: String) -> Dictionary:
	var gibberish := gibberish_odds(text)
	var logits := {"other": OTHER_LOGIT}
	var counts := cue_counts(text)
	for intent in counts:
		logits[intent] = minf(counts[intent], CUE_CAP) * CUE_WEIGHT + CUE_BIAS
	var probs := {}
	var soft := Odds.softmax(logits)
	for k in soft:
		probs[k] = soft[k] * (1.0 - gibberish)
	probs["gibberish"] = gibberish
	return probs


## How much the text sounds like `what`, 0..1, by rule (the local mind's answer; Jev judges it when it is asked):
## "hiss": the longest run of s is what counts, and it has to be long ("hisssssss", not "hiss");
## "monotone": flat words: no shouting, no question, no capitals, nothing excited, and enough words to hear it;
## "likes_slimes": a question about liking that names slimes;
## "nice": a kind word and no unkind one; "snake_lie": snakes named, and something frightening or grand said of them;
## "slime_sound": a bloop, a blorp, a squelch; "dragon_praise": any adjective worth giving a dragon;
## "expensive_theft": something dear named, or a big enough price; "likes_dungeon": a yes, and no no in it;
## "heavy_weight": a big enough number, or something as heavy as a mountain.
## A lord's test (rules/envoys.gd): "is_dragon", "gold_or_money", "falls": the thing named; "lullaby", "boring", "excuse": anything
## that remotely is one; "looks_good": a kind word about looks and no unkind one; "says_no": a no in any form.
static func sounds_like(text: String, what: String) -> float:
	var t := text.strip_edges()
	var low := t.to_lower()
	match what:
		"hiss":
			var longest := 0
			var run := 0
			for ch in low:
				run = run + 1 if ch == "s" else 0
				longest = maxi(longest, run)
			return clampf((longest - HISS_SHORT) / float(HISS_LONG - HISS_SHORT), 0.0, 1.0)
		"monotone":
			var words := low.split(" ", false)
			if words.size() < MONOTONE_WORDS:
				return 0.0
			var score := 0.7
			if t.contains("!"):
				score -= 0.5
			if t.contains("?"):
				score -= 0.3
			var capitals := 0
			for ch in t:
				if ch != ch.to_lower():
					capitals += 1
			if capitals > 1:
				score -= 0.3
			if t.contains("...") or t.ends_with("."):
				score += 0.15
			var unique := {}
			for w in words:
				unique[w] = true
			if unique.size() < words.size():
				score += 0.15 # a rock repeats itself
			return clampf(score, 0.0, 1.0)
		"likes_slimes":
			if not low.contains("slime"):
				return 0.0
			for cue in LIKING:
				if low.contains(cue):
					return 0.9
			return 0.7 if low.contains("?") else 0.2 # any question about slimes, asked by a player a request sent with it (#287)
		"nice":
			return 0.9 if _has_any(low, NICE) and not _has_any(low, MEAN) else 0.0
		"snake_lie":
			if not _has_any(low, SNAKES):
				return 0.0
			return 0.9 if _has_any(low, SCARY) else 0.3
		"slime_sound":
			return 0.9 if _slimy.search(low) != null else 0.0
		"dragon_praise":
			return 0.9 if _has_any(low, COOL) else 0.1
		"expensive_theft":
			return 0.9 if _has_any(low, VALUABLE) or _biggest_number(low) >= VALUABLE_FROM else 0.2
		"likes_dungeon":
			var said := {}
			for m in _word.search_all(low):
				said[m.get_string()] = true
			if NO.any(func(w): return said.has(w)):
				return 0.0
			return 0.9 if YES.any(func(w): return said.has(w)) else 0.2
		"is_dragon":
			return 0.9 if _has_any(low, DRAGONS) else 0.0
		"lullaby":
			return 0.9 if _has_any(low, SONG) else 0.1
		"boring":
			return 0.9 if _has_any(low, DULL) else 0.1
		"falls":
			return 0.9 if _has_any(low, FALLING) else 0.0
		"gold_or_money":
			return 0.9 if _has_any(low, RICHES) else 0.0
		"excuse":
			if _has_any(low, EXCUSES):
				return 0.9
			return 0.7 if low.split(" ", false).size() >= EXCUSE_WORDS else 0.1 # anything long enough is remotely an excuse
		"looks_good":
			return 0.9 if _has_any(low, NICE + COOL) and not _has_any(low, MEAN + ["bad", "awful", "terrible", "hideous", "not "]) else 0.0
		"takes_gold":
			var refuses := _has_any(low, ["don't", "dont", "do not", "won't", "wont", "never", "leave", "not "])
			return 0.9 if _has_any(low, TAKING) and (_has_any(low, RICHES) or _has_any(low, [" it", "all", "mine"])) and not refuses else 0.0
		"any_answer":
			return 0.9 if Array(low.split(" ", false)).any(func(w): return w.length() >= 2 and _has_any(w, ["a", "e", "i", "o", "u", "y"])) else 0.0
		"says_no":
			var heard := {}
			for m in _word.search_all(low):
				heard[m.get_string()] = true
			return 0.9 if NO.any(func(w): return heard.has(w)) else 0.0
		"heavy_weight":
			var n := _biggest_number(low)
			if low.contains("kg") or low.contains("kilo"):
				n *= 2.0
			return 0.9 if _has_any(low, HEAVY_WORDS) or n >= HEAVY_FROM else 0.1
	push_error("words: nothing to listen for called '%s'" % what)
	return 0.0


## Does the text name money outright? "deal" or "offer" read as gold, but only these words make a typed line a paid truce.
static func mentions_money(text: String) -> bool:
	if _money == null:
		_money = RegEx.create_from_string(Content.table("words").money)
	return _money.search(text.to_lower()) != null


## Whether the (lower-case) text has any of these in it.
static func _has_any(low: String, cues: Array) -> bool:
	return cues.any(func(c): return low.contains(c))


## The biggest number written in the text in digits ("1,200" is 1200), or 0.
static func _biggest_number(low: String) -> float:
	var most := 0.0
	for m in _number.search_all(low):
		most = maxf(most, m.get_string().replace(",", "").to_float())
	return most
