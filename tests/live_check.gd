extends SceneTree
# Used by update.yml after the upload: runs the installed game version and lets its own update window find, download
# and verify the release, exactly like a phone does. EXPECT is the number of the release.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var LB = load("res://scripts/live_boot.gd")
	var want: int = int(OS.get_environment("EXPECT"))
	if not LB.enabled() or want <= 0:
		print("CHECK FAIL: this version has no updater, or EXPECT is missing")
		return quit(1)
	LB.wipe()
	for attempt in 3:
		var ui = load("res://scripts/live_ui.gd").new()
		root.add_child(ui)
		ui.start(false)
		await wait(ui, "check", 30.0)
		if ui.state == "offer" and int(ui.info["n"]) == want:
			ui._download()
			await wait(ui, "load", 120.0)
			if LB.have_n() == want:
				print("CHECK OK: the game found, downloaded and verified version ", ui.info["ver"])
				LB.wipe()
				return quit()
		print("attempt %d: %s | %s" % [attempt + 1, ui.title.text, ui.text.text])
		ui.queue_free()
		await create_timer(5.0).timeout
	print("CHECK FAIL")
	quit(1)

func wait(ui: Node, state: String, secs: float) -> void:
	var end: int = Time.get_ticks_msec() + int(secs * 1000.0)
	while ui.state == state and Time.get_ticks_msec() < end:
		await process_frame
