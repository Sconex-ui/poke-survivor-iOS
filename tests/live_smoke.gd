extends SceneTree
# Used by update.yml: installed IPA + update. Opens the menu and a run and checks that the scripts are alive.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not ProjectSettings.load_resource_pack(OS.get_environment("PATCH"), true):
		print("SMOKE FAIL: the update does not load")
		return quit(1)
	for sc in ["res://scenes/menu.tscn", "res://scenes/main.tscn"]:
		var p = load(sc)
		var n = p.instantiate() if p != null else null
		if n == null or n.get_script() == null or not n.get_script().can_instantiate():
			print("SMOKE FAIL: ", sc)
			return quit(1)
		root.add_child(n)
		for i in 60:
			await process_frame
		if not n.is_inside_tree():
			print("SMOKE FAIL: closed ", sc)
			return quit(1)
		n.queue_free()
		for i in 3:
			await process_frame
	print("SMOKE OK")
	quit()
