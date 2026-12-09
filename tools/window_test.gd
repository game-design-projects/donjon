## Checks the window the player makes, with a fake window and no screen: Settings.apply() any number of times leaves the
## window as the player has it (a maximized one stays maximized); only the start of a process and the WINDOW setting move
## it; what the player does to it is kept after they stop, and comes back; a kept place off every screen is brought back on one.
##   godot --headless --path . -s res://tools/window_test.gd
extends "res://tools/test_base.gd"

const WindowState = preload("res://src/menu/window_state.gd")

const SCREEN := Rect2i(0, 25, 1440, 875) # the usable part of one screen, under a menu bar

var _keys := ["window_mode", "window_rect", "vsync", "fps_cap"]
var _saved := {}
var Settings = null # loaded when the test runs: it reads the Store autoload, which a `-s` script is compiled before


## A window that remembers what it was asked, as the game's does.
class Fake extends RefCounted:
	var mode := "windowed"
	var rect := Rect2i(100, 100, 1180, 820)
	var screen_list := [Rect2i(0, 25, 1440, 875)]
	var calls := []

	func get_mode() -> String:
		return mode

	func set_mode(m: String) -> void:
		calls.append("mode " + m)
		mode = m

	func get_rect() -> Rect2i:
		return rect

	func set_rect(r: Rect2i) -> void:
		calls.append("rect %s" % r)
		rect = r

	func screens() -> Array:
		return screen_list


func _name() -> String:
	return "window_test"


func _run() -> void:
	Settings = load("res://src/menu/settings.gd")
	var store = root.get_node("Store")
	for k in _keys:
		_saved[k] = store.get_value(k)
		store.remove(k)
	_fit_brings_a_window_onto_a_screen()
	_rect_values_are_checked()
	_command_line_placement()
	_apply_leaves_the_window_alone(store)
	_the_setting_moves_it(store)
	_the_start_restores_what_was_kept(store)
	_a_players_change_is_kept_and_comes_back(store)
	_a_minimized_window_is_not_kept()
	_the_game_asking_for_a_mode_is_not_undone(store)
	_reset_goes_back_to_windowed(store)
	_headless_has_no_window(store)
	Settings.forget_window()
	Settings.window_backend = null
	for k in _keys:
		store.remove(k)
		if _saved[k] != null:
			store.set_value(k, _saved[k])
	_finish()


func _fresh(store, fake: Fake) -> void:
	Settings.forget_window()
	Settings.window_backend = fake
	for k in _keys:
		store.remove(k)
	fake.calls.clear()


func _fit_brings_a_window_onto_a_screen() -> void:
	var one := [SCREEN]
	_check(WindowState.fit(Rect2i(100, 100, 800, 600), one) == Rect2i(100, 100, 800, 600), "a window on the screen is not moved")
	var far := WindowState.fit(Rect2i(4000, 4000, 800, 600), one)
	_check(SCREEN.encloses(far) and far.size == Vector2i(800, 600), "a window kept off the screen (a monitor was unplugged) is brought back onto it, as big as it was (%s)" % far)
	var big := WindowState.fit(Rect2i(-300, -300, 3000, 2000), one)
	_check(SCREEN.encloses(big) and big.size.x <= SCREEN.size.x and big.size.y <= SCREEN.size.y, "one larger than the screen is cut to it (%s)" % big)
	_check(WindowState.fit(Rect2i(100, 0, 800, 600), one).position.y >= SCREEN.position.y + WindowState.TITLE_BAR, "its title bar stays in reach")
	var two := [SCREEN, Rect2i(1440, 0, 1920, 1080)]
	_check(WindowState.fit(Rect2i(2000, 200, 800, 600), two) == Rect2i(2000, 200, 800, 600), "a window on the second screen stays there")
	var half := WindowState.fit(Rect2i(1300, 200, 800, 600), two)
	_check(two[1].encloses(half), "one across two screens goes onto the one it covers more (%s)" % half)
	_check(WindowState.fit(Rect2i(10, 10, 1, 1), one).size == WindowState.MIN_SIZE, "a window cannot be kept smaller than the least size")


func _rect_values_are_checked() -> void:
	var r := Rect2i(12, 34, 900, 700)
	_check(WindowState.array_to_rect(WindowState.rect_to_array(r)) == r, "a rect goes to the store and back unchanged")
	_check(WindowState.is_valid_rect([]) and WindowState.is_valid_rect([1, 2, 300, 200]) and WindowState.is_valid_rect([1.0, 2.0, 300.0, 200.0]), "[] and four numbers are good")
	_check(not WindowState.is_valid_rect([1, 2, 3]) and not WindowState.is_valid_rect(["a", 2, 3, 4]) and not WindowState.is_valid_rect([1, 2, 0, 200]) and not WindowState.is_valid_rect("x") and not WindowState.is_valid_rect([1, 2, 1e9, 200]), "a wrong count, a word, no size, a text or a huge one are refused")
	_check(Settings.valid("window_rect", [1, 2, 300, 200]) and not Settings.valid("window_rect", [1, 2]), "and the setting asks the same")
	_check(WindowState.array_to_rect([1, 2]) == Rect2i() and not WindowState.array_to_rect(null).has_area(), "a damaged one reads as none")


func _command_line_placement() -> void:
	_check(WindowState.forced_by(["--position", "4000,4000"]) and WindowState.forced_by(["--resolution=800x600"]) and not WindowState.forced_by(["--path", "/x", "-s", "y.gd"]), "a command line that places the window is told from one that does not")


## Any number of apply() calls, the window as the player left it (here maximized by hand): not one call reaches it.
func _apply_leaves_the_window_alone(store) -> void:
	var fake := Fake.new()
	_fresh(store, fake)
	Settings.apply() # the process starts: nothing was kept, so nothing is set
	_check(fake.calls.is_empty(), "the first apply of a first run sets nothing (%s)" % [fake.calls])
	fake.mode = "maximized" # the player pressed the green button
	for i in 5:
		Settings.apply() # a new game, a scene, a load
	Settings.set_value("vsync", false)
	Settings.set_value("fps_cap", 60)
	Settings.set_value("sfx_volume", 3)
	Settings.set_value("vsync", true)
	Settings.set_value("fps_cap", 0)
	Settings.set_value("sfx_volume", 5)
	_check(fake.mode == "maximized" and fake.calls.is_empty(), "apply() again and again, and the other settings, leave a maximized window as it is (%s)" % [fake.calls])
	fake.mode = "fullscreen"
	Settings.apply()
	_check(fake.mode == "fullscreen" and fake.calls.is_empty(), "so does full screen, though the setting still says windowed")


func _the_setting_moves_it(store) -> void:
	var fake := Fake.new()
	_fresh(store, fake)
	Settings.apply()
	Settings.set_value("window_mode", "fullscreen")
	_check(fake.mode == "fullscreen" and fake.calls == ["mode fullscreen"], "the WINDOW setting set to FULLSCREEN puts the window there, once (%s)" % [fake.calls])
	Settings.apply()
	Settings.set_value("window_mode", "fullscreen")
	_check(fake.calls == ["mode fullscreen"], "and applying again does not (%s)" % [fake.calls])
	Settings.set_value("window_mode", "windowed")
	_check(fake.mode == "windowed" and fake.calls.size() == 2 and Settings.label("window_mode") == "WINDOWED", "set back to WINDOWED it goes back (%s)" % [fake.calls])
	fake.mode = "maximized"
	Settings._tracker.step(Settings._now() + 5.0) # (past the moment the game gives the system to get where it asked)
	Settings._tracker.step(Settings._now() + 7.0)
	_check(Settings.label("window_mode") == "MAXIMIZED" and Settings.get_value("window_mode") == "maximized" and store.get_value("window_mode") == "maximized", "the setting shows what the window really is after the player maximized it by hand, and keeps it")


func _the_start_restores_what_was_kept(store) -> void:
	var fake := Fake.new()
	_fresh(store, fake)
	store.set_value("window_mode", "maximized")
	store.set_value("window_rect", [300, 200, 900, 700])
	Settings.apply()
	_check(fake.rect == Rect2i(300, 200, 900, 700) and fake.mode == "maximized" and fake.calls == ["rect %s" % Rect2i(300, 200, 900, 700), "mode maximized"], "a new process puts the window back as kept: its place, then its mode (%s)" % [fake.calls])
	fake.calls.clear()
	for i in 3:
		Settings.apply()
	_check(fake.calls.is_empty(), "and only that once")
	var off := Fake.new()
	_fresh(store, off)
	store.set_value("window_mode", "windowed")
	store.set_value("window_rect", [5000, 5000, 900, 700])
	Settings.apply()
	_check(SCREEN.encloses(off.rect) and off.rect.size == Vector2i(900, 700) and off.mode == "windowed", "a kept place off every screen comes back onto one (%s)" % off.rect)
	var full := Fake.new()
	_fresh(store, full)
	store.set_value("window_mode", "fullscreen")
	Settings.apply()
	_check(full.mode == "fullscreen" and full.rect == Rect2i(100, 100, 1180, 820), "full screen kept with no place kept goes full screen and leaves the place")


func _a_players_change_is_kept_and_comes_back(store) -> void:
	var fake := Fake.new()
	_fresh(store, fake)
	Settings.apply()
	var tracker = Settings._tracker
	_check(tracker != null, "the window is watched once it has been started")
	fake.rect = Rect2i(200, 150, 1000, 700) # the player drags it
	tracker.step(10.0)
	fake.rect = Rect2i(220, 150, 1100, 700) # and keeps dragging
	tracker.step(10.5)
	tracker.step(11.0)
	_check(store.get_value("window_rect") == null, "nothing is written while they are still dragging (one write, not one per frame)")
	tracker.step(11.4)
	_check(store.get_value("window_rect") == [220, 150, 1100, 700] and store.get_value("window_mode") == "windowed", "a moment after they stop, the place and size are kept (%s)" % [store.get_value("window_rect")])
	var writes := 0
	var saver: Callable = tracker.save
	tracker.save = func(m, r):
		writes += 1
		saver.call(m, r)
	for t in [12.0, 13.0, 14.0]:
		tracker.step(t)
	_check(writes == 0, "and it is not written again while nothing changes")
	fake.mode = "maximized" # the player maximizes it: its place is the whole screen, but the kept place stays the windowed one
	fake.rect = SCREEN
	tracker.step(20.0)
	tracker.step(21.0)
	_check(store.get_value("window_mode") == "maximized" and store.get_value("window_rect") == [220, 150, 1100, 700], "maximized, the mode is kept and the windowed place is not lost")
	fake.mode = "fullscreen"
	tracker.step(30.0)
	tracker.flush(30.1) # as the window closes
	_check(store.get_value("window_mode") == "fullscreen", "a change just before the window closes is kept at once")
	# the next process
	var again := Fake.new()
	_fresh(store, again)
	store.set_value("window_mode", "windowed")
	store.set_value("window_rect", [220, 150, 1100, 700])
	Settings.apply()
	_check(again.rect == fake.rect or again.rect == Rect2i(220, 150, 1100, 700), "the kept window comes back the same (%s)" % again.rect)
	var a := Fake.new()
	a.mode = "windowed"
	a.rect = Rect2i(40, 60, 820, 640)
	var kept := {}
	var t := WindowState.Tracker.new(a, func(m, r): kept.merge({"mode": m, "rect": r}, true), "windowed", Rect2i(100, 100, 1180, 820))
	t.step(1.0)
	t.step(3.0)
	var b := Fake.new()
	WindowState.restore(b, kept.mode, kept.rect)
	_check(b.rect == a.rect and b.mode == a.mode, "what the tracker keeps, restore puts back exactly (%s)" % b.rect)


func _a_minimized_window_is_not_kept() -> void:
	var f := Fake.new()
	var kept := []
	var t := WindowState.Tracker.new(f, func(m, r): kept.append(m), "windowed", f.rect)
	f.mode = "minimized"
	f.rect = Rect2i(-32000, -32000, 160, 28)
	t.step(1.0)
	t.step(5.0)
	t.flush(6.0)
	_check(kept.is_empty(), "a window the player minimized is not kept as minimized or as a tiny one")


func _the_game_asking_for_a_mode_is_not_undone(store) -> void:
	var fake := Fake.new()
	_fresh(store, fake)
	Settings.apply()
	fake.mode = "windowed"
	Settings.set_value("window_mode", "fullscreen") # the call sets the fake at once, but a real window takes a moment: read it before it is there
	fake.mode = "windowed"
	_check(Settings.get_value("window_mode") == "fullscreen" and store.get_value("window_mode") == "fullscreen", "while the system is still getting to the mode the setting asked for, it is not overwritten with the old one")


func _reset_goes_back_to_windowed(store) -> void:
	var fake := Fake.new()
	_fresh(store, fake)
	store.set_value("window_mode", "maximized")
	Settings.apply()
	Settings.reset()
	_check(fake.mode == "windowed" and store.get_value("window_mode") == null and store.get_value("window_rect") == null, "RESET SETTINGS puts the window to the default and forgets its kept place")


func _headless_has_no_window(store) -> void:
	Settings.forget_window()
	Settings.window_backend = null
	store.set_value("window_mode", "fullscreen")
	Settings.apply()
	Settings.set_value("window_mode", "maximized")
	_check(Settings._tracker == null, "a headless run has no window to change or to watch")
