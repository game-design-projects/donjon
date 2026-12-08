## The player's window: its mode, size and place. The player moves it with the system (drag an edge, the green button, the
## full-screen key) or with the WINDOW setting, and the game keeps what they did. It puts the window back only once, as the
## process starts (`restore`), and writes down what the player did to it (`Tracker`), a moment after they stop; nothing else
## in the game touches it, so a new game, a scene change or a load leaves the window as it is.
## Everything that talks to the window goes through a backend, so a test can give a fake one (`Real` is the game's).
extends RefCounted

const MODES := ["windowed", "maximized", "fullscreen"]
const MIN_SIZE := Vector2i(320, 240)
const TITLE_BAR := 32 # a window is kept this far under the top of its screen, so its title bar can still be grabbed
const SETTLE_S := 0.8 # a change is written down once the window has stopped changing for this long
const POLL_S := 0.25 # how often the window is looked at
const GRACE_S := 1.5 # after the game itself sets the mode, the window is let alone this long: the system takes a moment to get there

## Flags on the command line that say where the window goes: a run started with one of them is the launcher's, not the player's.
const FORCED_BY := ["--position", "--resolution", "--windowed", "-w", "--fullscreen", "-f", "--maximized", "-m"]


## The window of the game, through DisplayServer. "minimized" is only ever read, never set.
class Real extends RefCounted:
	func get_mode() -> String:
		match DisplayServer.window_get_mode():
			DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
				return "fullscreen"
			DisplayServer.WINDOW_MODE_MAXIMIZED:
				return "maximized"
			DisplayServer.WINDOW_MODE_MINIMIZED:
				return "minimized"
		return "windowed"

	func set_mode(mode: String) -> void:
		match mode:
			"fullscreen":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			"maximized":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
			_:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	func get_rect() -> Rect2i:
		return Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())

	func set_rect(r: Rect2i) -> void:
		DisplayServer.window_set_size(r.size)
		DisplayServer.window_set_position(r.position)

	## What each screen has free for windows (the menu bar and the dock left out).
	func screens() -> Array:
		var out := []
		for i in DisplayServer.get_screen_count():
			out.append(DisplayServer.screen_get_usable_rect(i))
		return out


## Watches the window and says what changed. It writes through `save` (a Callable taking the mode and the windowed rect) once
## the window has been still for SETTLE_S, so dragging an edge writes once, not every frame.
class Tracker extends RefCounted:
	var backend
	var save: Callable
	var _saved := {} # what was last written down: {mode, rect}
	var _seen := {} # what the window looked like at the last look
	var _since := 0.0 # when it first looked like that
	var _rect := Rect2i() # the last place and size the window had while windowed
	var _grace_until := -1.0

	func _init(b, saver: Callable, saved_mode := "", saved_rect := Rect2i()) -> void:
		backend = b
		save = saver
		_rect = saved_rect
		_saved = {"mode": saved_mode, "rect": saved_rect}
		_seen = _look()
		_since = 0.0
		if saved_mode == "": # nothing kept yet: the window as it opened is the baseline, and writes nothing
			_saved = _seen.duplicate()

	## What the window is now. A windowed window gives its place; a maximized or full-screen one keeps the last windowed place.
	func _look() -> Dictionary:
		var mode: String = backend.get_mode()
		if mode == "minimized":
			return _seen if not _seen.is_empty() else {"mode": _saved.mode, "rect": _rect}
		if mode == "windowed":
			_rect = backend.get_rect()
		return {"mode": mode, "rect": _rect}

	## The game set the window to `mode` itself (the WINDOW setting): that is the kept mode now, and the window is not read
	## for GRACE_S while the system gets there.
	func expect(mode: String, now: float) -> void:
		_saved = {"mode": mode, "rect": _rect}
		_seen = _saved.duplicate()
		_since = now
		_grace_until = now + GRACE_S

	## Look at the window at `now` (seconds). True when something was written down.
	func step(now: float) -> bool:
		if now < _grace_until:
			return false
		var looked := _look()
		if looked != _seen:
			_seen = looked
			_since = now
		if _seen == _saved or now - _since < SETTLE_S:
			return false
		return _write()

	## Write a change down at once, without waiting for it to settle (a menu is about to show the mode, the game is closing).
	func flush(now: float) -> bool:
		if now < _grace_until:
			return false
		_seen = _look()
		if _seen == _saved:
			return false
		return _write()

	func _write() -> bool:
		_saved = _seen.duplicate()
		print("window: kept %s %s" % [_saved.mode, _saved.rect])
		save.call(_saved.mode, _saved.rect)
		return true


## The saved rect as [x, y, w, h] and back. A bad or empty one is a Rect2i() with no size.
static func rect_to_array(r: Rect2i) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


static func array_to_rect(a) -> Rect2i:
	if not is_valid_rect(a) or (a as Array).is_empty():
		return Rect2i()
	return Rect2i(int(a[0]), int(a[1]), int(a[2]), int(a[3]))


## Empty (nothing kept yet), or four numbers with a size.
static func is_valid_rect(a) -> bool:
	if not a is Array:
		return false
	if a.is_empty():
		return true
	if a.size() != 4:
		return false
	for v in a:
		if not (v is int or v is float) or absf(float(v)) > 100000.0:
			return false
	return int(a[2]) >= 1 and int(a[3]) >= 1


## `r` moved and shrunk so that it lies on a screen: the one it overlaps most (the first when it overlaps none, as after a
## monitor was unplugged). Under a menu bar and over the dock, and its title bar in reach.
static func fit(r: Rect2i, screens: Array) -> Rect2i:
	if screens.is_empty():
		return r
	var best: Rect2i = screens[0]
	var best_area := -1
	for s in screens:
		var area: int = r.intersection(s).get_area()
		if area > best_area:
			best = s
			best_area = area
	var size := Vector2i(clampi(r.size.x, MIN_SIZE.x, maxi(MIN_SIZE.x, best.size.x)), clampi(r.size.y, MIN_SIZE.y, maxi(MIN_SIZE.y, best.size.y - TITLE_BAR)))
	var pos := Vector2i(
		clampi(r.position.x, best.position.x, maxi(best.position.x, best.end.x - size.x)),
		clampi(r.position.y, best.position.y + TITLE_BAR, maxi(best.position.y + TITLE_BAR, best.end.y - size.y)))
	return Rect2i(pos, size)


## Whether the command line fixes the window itself.
static func forced_by(args) -> bool:
	for a in args:
		if str(a).split("=")[0] in FORCED_BY:
			return true
	return false


## Put the window back as it was kept: its place and size first (kept inside a screen), then its mode. An empty `rect` leaves
## place and size alone.
static func restore(backend, mode: String, rect: Rect2i) -> void:
	var now: String = backend.get_mode()
	if not rect.has_area() and mode == now:
		return
	if now != "windowed":
		backend.set_mode("windowed")
	if rect.has_area():
		var fitted := fit(rect, backend.screens())
		print("window: back to %s at %s (kept %s)" % [mode, fitted, rect])
		backend.set_rect(fitted)
	else:
		print("window: back to %s" % mode)
	if mode != "windowed":
		backend.set_mode(mode)
