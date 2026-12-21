extends SceneTree
## Minimal test runner. Finds tests/test_*.gd and calls every test_* method.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var filter := "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	var passed := 0
	var failed := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")) or (filter != "" and filter not in file):
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			printerr("FAIL %s: does not compile" % file)
			failed += 1
			continue
		var suite: Node = script.new()
		root.add_child(suite)
		for method in suite.get_method_list():
			var title: String = method["name"]
			if not title.begins_with("test_"):
				continue
			var result: Variant = await suite.call(title)
			if result is String and result == "":
				passed += 1
			else:
				failed += 1
				printerr("FAIL %s.%s: %s" % [file, title, result])
		suite.queue_free()
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 or passed == 0 else 0)
