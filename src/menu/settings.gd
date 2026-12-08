## What the player can change, kept in the Store one key each. A missing or damaged value falls back to its default, so an
## old file never breaks a new build. `set_value` checks, saves and applies at once; `apply` also runs when a scene starts.
extends RefCounted

const Mix = preload("res://src/audio/mix.gd")
const WindowState = preload("res://src/menu/window_state.gd")

## key -> default. The kind of value is the kind of the default.
const DEFAULTS := {
	"window_mode": "windowed", # windowed | maximized | fullscreen; kept as the player leaves it, however they changed it
	"window_rect": [], # [x, y, w, h] of the window when it was last windowed; [] until the player has moved or sized it
	"vsync": true,
	"fps_cap": 0, # 0 = no cap
	"crt": true, # the glow and scanlines over the picture
	"calm": false, # softer flashes and no colour split when something hits
	"shake": true, # the battle screen shakes when something hits
	"easy": false, # slower dodges
	"tips": true, # the first-time tips
	"story_cg": true, # a drawing over the screen at each moment of the story (view/story_cg.gd)
	"text_size": "normal", # the log and the speech box
	"seen_tips": [], # the tips already shown
	"sfx": true,
	"sfx_volume": 5, # 0..VOLUME_MAX, for the music too
	"voice_volume": 10, # 0..VOLUME_MAX: how loud monsters speak (their recorded lines and their made-up voices), under the volume above
}
const OPTIONS := {
	"window_mode": ["windowed", "maximized", "fullscreen"],
	"fps_cap": [0, 30, 60, 120, 144],
	"text_size": ["normal", "large"],
}
const VOLUME_MAX := 10
const VOLUMES := ["sfx_volume", "voice_volume"] # the settings that are a step from 0 to VOLUME_MAX
## Where the game before the rewrite kept every setting, as one JSON string. Read once, moved to the keys below, and removed.
const OLD_KEY := "donjon.settings"
const LABELS := {
	"window_mode": {"windowed": "WINDOWED", "maximized": "MAXIMIZED", "fullscreen": "FULLSCREEN"},
	"fps_cap": {0: "NO CAP", 30: "30", 60: "60", 120: "120", 144: "144"},
	"text_size": {"normal": "NORMAL", "large": "LARGE"},
}


static var _migrated := false
static var _window_started := false # the window was put back as kept, once, for this process
static var _tracker # the Tracker that writes the player's window down (window_state.gd)
static var _watch: Node # what ticks it, in the scene tree
## What the window is reached through: null picks the game's own (and none in a headless run); a test puts a fake one here.
static var window_backend = null


## The saved value if it is valid, else the default.
static func get_value(key: String):
	_migrate_old()
	if key == "window_mode" and _tracker != null:
		_tracker.flush(_now()) # what the player did to the window a moment ago counts
	var v = Store.get_value(key, DEFAULTS[key])
	return v if valid(key, v) else DEFAULTS[key]


## The first read of the settings takes in what the old game left under `donjon.settings`: each valid value whose key is not
## set yet moves to its own key, and the old string is removed (or a Reset would bring its values back).
static func _migrate_old() -> void:
	if _migrated:
		return
	_migrated = true
	var text = Store.get_value(OLD_KEY)
	if text == null:
		return
	var json := JSON.new()
	if json.parse(str(text)) == OK and json.data is Dictionary:
		var moved := 0
		for key in DEFAULTS:
			if json.data.has(key) and Store.get_value(key) == null and valid(key, json.data[key]):
				Store.set_value(key, int(json.data[key]) if DEFAULTS[key] is int else json.data[key])
				moved += 1
		print("settings: took %d values over from the old '%s'" % [moved, OLD_KEY])
	else:
		push_warning("settings: the old '%s' is not a JSON object, dropped" % OLD_KEY)
	Store.remove(OLD_KEY)


## Read the old string again on the next read (a test puts one in the Store).
static func forget_migration() -> void:
	_migrated = false


static func valid(key: String, v) -> bool:
	if not DEFAULTS.has(key):
		return false
	if key == "window_rect":
		return WindowState.is_valid_rect(v)
	if OPTIONS.has(key):
		return OPTIONS[key].has(int(v) if DEFAULTS[key] is int and (v is int or v is float) else v)
	if key in VOLUMES:
		return (v is int or v is float) and int(v) >= 0 and int(v) <= VOLUME_MAX
	return typeof(v) == typeof(DEFAULTS[key])


## Check, keep, save and apply one setting. False for an unknown key or a bad value.
static func set_value(key: String, v) -> bool:
	if not valid(key, v):
		push_warning("settings: ignored %s = %s" % [key, v])
		return false
	Store.set_value(key, int(v) if DEFAULTS[key] is int else v)
	print("settings: %s = %s" % [key, v])
	apply()
	if key == "window_mode":
		_put_window_mode(v) # the one setting that moves the window: the player asked for it here
	return true


## The next (dir = 1) or previous (-1) value of a setting: the following option, a flipped switch, a volume step.
static func cycled(key: String, dir := 1):
	var v = get_value(key)
	if DEFAULTS[key] is bool:
		return not v
	if OPTIONS.has(key):
		return OPTIONS[key][posmod(OPTIONS[key].find(v) + dir, OPTIONS[key].size())]
	return clampi(int(v) + dir, 0, VOLUME_MAX)


static func reset() -> void:
	for key in DEFAULTS:
		Store.remove(key)
	print("settings: back to the defaults")
	apply()
	_put_window_mode(DEFAULTS.window_mode)


static func label(key: String) -> String:
	var v = get_value(key)
	if LABELS.has(key):
		return LABELS[key].get(v, str(v))
	if key in VOLUMES:
		return "%d / %d" % [int(v), VOLUME_MAX]
	if v is bool:
		return "ON" if v else "OFF"
	return str(v)


## Put the settings to work: the volumes, the frame rate, vsync. It leaves the window alone, so it is safe to call whenever a
## scene starts (a window the player made bigger stays so); the first call of a process also puts the window back as it was
## kept (`start_window`), and the WINDOW setting moves it in `set_value`. A headless run has no window to change.
static func apply() -> void:
	Mix.set_levels(get_value("sfx"), float(get_value("sfx_volume")) / VOLUME_MAX)
	Mix.set_voice(float(get_value("voice_volume")) / VOLUME_MAX)
	Engine.max_fps = int(get_value("fps_cap"))
	var backend = _backend()
	if backend == null:
		return
	start_window()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if get_value("vsync") else DisplayServer.VSYNC_DISABLED)


static func _backend():
	if window_backend != null:
		return window_backend
	if DisplayServer.get_name() == "headless":
		return null
	return WindowState.Real.new()


## Once per process: the window goes back to the mode, size and place the player left it in (only what was kept: a first run
## leaves it as the project made it), kept on a screen that is there now; then it is watched, and what the player does to it
## is written down a moment after they stop. Not when the command line places the window itself (a tool's run, `--position`).
static func start_window() -> void:
	if _window_started:
		return
	_window_started = true
	var backend = _backend()
	if backend == null:
		return
	if WindowState.forced_by(OS.get_cmdline_args()):
		print("window: placed by the command line, so left alone and not kept")
		return
	var mode = Store.get_value("window_mode")
	var rect := WindowState.array_to_rect(Store.get_value("window_rect"))
	var kept: bool = mode != null and valid("window_mode", mode)
	if kept:
		WindowState.restore(backend, mode, rect)
	_tracker = WindowState.Tracker.new(backend, _remember_window, mode if kept else "", rect)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		_watch = _Watch.new()
		_watch.tracker = _tracker
		tree.root.add_child.call_deferred(_watch)


## The player changed the window with the system: keep what they left. (Not through set_value, which would move it again.)
static func _remember_window(mode: String, rect: Rect2i) -> void:
	Store.set_value("window_mode", mode)
	if rect.has_area():
		Store.set_value("window_rect", WindowState.rect_to_array(rect))


## The WINDOW setting was changed: the one time the game moves the window after it opened.
static func _put_window_mode(mode: String) -> void:
	var backend = _backend()
	if backend == null:
		return
	start_window()
	if backend.get_mode() != mode:
		print("window: the WINDOW setting asks for %s" % mode)
		backend.set_mode(mode)
	if _tracker != null:
		_tracker.expect(mode, _now())


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## For a test: forget that the window was put back, and stop watching it.
static func forget_window() -> void:
	_window_started = false
	_tracker = null
	if _watch != null and is_instance_valid(_watch):
		_watch.queue_free()
	_watch = null


## Ticks the tracker while the game runs, and writes a change down at once when the window is closed.
class _Watch extends Node:
	var tracker
	var _since_poll := 0.0

	func _process(delta: float) -> void:
		_since_poll += delta
		if _since_poll >= WindowState.POLL_S:
			_since_poll = 0.0
			tracker.step(Time.get_ticks_msec() / 1000.0)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_WM_CLOSE_REQUEST:
			tracker.flush(Time.get_ticks_msec() / 1000.0)
