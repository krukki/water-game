extends SceneTree
## Runs every test_* method in tests/test_*.gd. Fails if fewer ran than expected.
## godot --headless --audio-driver Dummy --path game -s tests/run.gd -- [filter] [expected]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var filter := args[0] if args.size() > 0 else ""
	var expected := int(args[1]) if args.size() > 1 else 1
	var count := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or not file.ends_with(".gd") or (filter and not file.contains(filter)):
			continue
		var script := load("res://tests/" + file) as GDScript
		if script == null or not script.can_instantiate():
			print("FAIL cannot load ", file)
			failures += 1
			continue
		for method in script.get_script_method_list():
			if not method.name.begins_with("test_"):
				continue
			var suite: Object = script.new()
			suite.tree = self
			await suite.call(method.name)
			count += 1
			for problem in suite.problems:
				print("FAIL ", file, " ", method.name, ": ", problem)
			failures += suite.problems.size()
	print("%d tests, %d failures, %d expected" % [count, failures, expected])
	quit(1 if failures > 0 or count < expected else 0)
