extends SceneTree
## Menjalankan alat pembuat setelah autoload siap:
##   godot --headless --path . -s tools/godot/run.gd -- build_assets
##   godot --headless --path . -s tools/godot/run.gd -- build_data
##   godot --headless --path . -s tools/godot/run.gd -- build_levels [area ...]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var tool_script: GDScript = load("res://tools/godot/%s.gd" % args[0])
	tool_script.new().run(args.slice(1))
	quit()
