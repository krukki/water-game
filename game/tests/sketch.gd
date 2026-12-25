extends SceneTree
## Starts sketches.gd, which needs the rest of the game to be there first.

func _initialize() -> void:
	(func():
		load("res://tests/sketches.gd").new().draw(OS.get_cmdline_user_args()[0])
		quit()).call_deferred()
