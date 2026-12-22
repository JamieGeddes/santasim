extends SceneTree
## Usage: godot --path . -s tools/capture.gd -- res://scene.tscn /abs/out.png [frames]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		printerr("Need a scene path and an output path")
		quit(1)
		return
	if DisplayServer.get_name() == "headless":
		printerr("capture.gd needs a window: run it without --headless")
		quit(1)
		return
	await process_frame
	var game := root.get_node("Game")
	if (game.get("orders") as Array).is_empty():
		game.call("start_run", "village")
	change_scene_to_file(args[0])
	for i in (int(args[2]) if args.size() > 2 else 60):
		await process_frame
	await RenderingServer.frame_post_draw
	quit(0 if root.get_texture().get_image().save_png(args[1]) == OK else 1)
