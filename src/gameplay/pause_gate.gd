## Hears Esc and a pad's Start before anything else in the run does, and hands them to the scene (gameplay.gd `take_pause_key`).
## It is the scene's last child: `_input` goes to the last child first, so a story's picture that takes every key, a text box
## that keeps the keyboard, the journal or a popup cannot swallow the one key that must always pause.
extends Node

var game # the gameplay scene


func _input(event: InputEvent) -> void:
	if game != null and game.take_pause_key(event):
		get_viewport().set_input_as_handled()
