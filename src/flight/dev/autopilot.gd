extends SceneTree
## Flies whole runs by injecting pad input, to prove that every house can be delivered.
## Usage: godot --headless --fixed-fps 60 --path . -s src/flight/dev/autopilot.gd -- region level [shots_dir] [flags]
## level is 0..2. Flags: "idle" never steers, "miss" misses each first drop, "short" keeps only two presents,
## "pause" pauses once in every phase and checks that everything stands still.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var driver: Node = (load("res://src/flight/dev/autopilot_driver.gd") as GDScript).new()
	root.add_child(driver)
	quit(0 if await driver.call("run", OS.get_cmdline_user_args()) else 1)
