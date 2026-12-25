extends SceneTree
# Pruebas de los cambios de movil: esquiva, menu Dev, salir de la app, continuar partida, vibracion y bateria.
const SV = preload("res://scripts/save_data.gd")
const MAIN = preload("res://scripts/main.gd")
const SNAP = preload("res://scripts/run_snapshot.gd")
const MOB = preload("res://scripts/mobile.gd")
const DSP = preload("res://scripts/display.gd")
const EXP = preload("res://scripts/expansion_ui.gd")
const L = preload("res://scripts/lang.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _initialize() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "CodexPokeSurvivorReview":
		push_error("Tests require an isolated review save directory.")
		quit(2)
		return
	call_deferred("run")

func new_game(mode: String = "normal"):
	SV.run_mode = mode
	var g = MAIN.new()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	return g

func drop(g) -> void:
	g.queue_free()
	await process_frame
	await process_frame

func touch(pos: Vector2, on: bool, idx: int = 1) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = pos
	ev.pressed = on
	return ev

func run() -> void:
	SV.loaded = true
	SV.load_dex()
	SV.d = SV.default_data()
	SV.run_dex = 4
	SV.d["selected"] = 4
	for dx in [4, 7, 25]:
		SV.add_owned(dx, false)
	SNAP.clear()
	# PART=dash|dev|leave|resume|modes|misc|back|gacha|list|home|prestige|codes|bond|now|machines ejecuta solo una parte (con otro HOME se pueden lanzar a la vez)
	var part: String = OS.get_environment("PART")
	for nm in ["dash", "dev", "leave", "resume", "modes", "misc", "back", "gacha", "list", "home", "prestige", "codes", "bond", "now", "machines", "filter", "second", "log", "balance", "clock", "news"]:
		if part == "" or part == nm:
			await call("t_" + nm)
	print("MOBILE FAILURES: ", failures)
	quit(1 if failures > 0 else 0)

func t_dash() -> void:
	var g = await new_game()
	var c: Vector2 = g.hud.dash_rect().get_center()
	g.stick._input(touch(c, true))
	check(g.stick._id == -1, "dash button does not grab the joystick")
	g.stick._input(touch(Vector2(200, 400), true, 0))
	check(g.stick._id == 0, "joystick still works elsewhere")
	g._unhandled_input(touch(c, true))
	check(g.dash_req, "touching the button asks for a dash")
	g.stick.axis = Vector2.RIGHT
	var p0: Vector2 = g.player.position
	g._update_player(0.016)
	check(g.dash_t > 0.0 and g.player.invuln >= 0.3 and g.dash_cd > 2.9, "dash starts, protects and goes on cooldown")
	for i in range(14):
		g._update_player(0.016)
	var gone: float = g.player.position.distance_to(p0)
	check(gone > 80.0 and gone < 160.0, "dash covers a short distance (%d)" % int(gone))
	g.dash_req = true
	g._update_player(0.016)
	check(g.dash_t <= 0.0, "no second dash during the cooldown")
	g.dash_cd = 0.0
	g.root_t = 1.0
	g.dash_req = true
	g._update_player(0.016)
	check(g.dash_t <= 0.0, "no dash while rooted")
	g.root_t = 0.0
	# un fotograma larguisimo no atraviesa una roca
	var rock = null
	for key in g.chunks:
		for p in g.chunks[key]["props"]:
			if p.solid and p.kind == "rock":
				rock = p
	if rock != null:
		g.player.position = rock.position - Vector2(rock.r + 40.0, 0.0)
		g.dash_cd = 0.0
		g._dash_try(Vector2.RIGHT)
		g._update_player(0.18)
		check(g.player.position.distance_to(rock.position) >= rock.r, "a long frame cannot dash inside a rock")
	for sz in [Vector2i(1280, 960), Vector2i(1560, 720), Vector2i(1280, 720)]:
		root.size = sz
		await process_frame
		for ins in [Vector4.ZERO, Vector4(59, 0, 59, 21)]:
			DSP.force = ins
			var r: Rect2 = g.hud.dash_rect()
			var clash := false
			for o in [g.hud.z_rect(), g.hud.dyn_rect(), g.hud.act_rect(), g.hud.pause_rects()[0]]:
				clash = clash or r.intersects(o)
			g.slots.info = [{}, {}, {}, {}, {}, {}]
			for o in g.slots._rects():
				clash = clash or r.intersects(o)
			g.slots.info = []
			var vp: Vector2 = g.get_viewport_rect().size
			check(not clash and Rect2(Vector2.ZERO, vp).encloses(r), "dash button is clear of the others at %s insets %s" % [vp, ins])
	DSP.force = Vector4.ZERO
	await drop(g)

func t_dev() -> void:
	SV.d["codes"] = {"dev": true}
	var g = await new_game()
	var dev = g.pause_ui.dev
	g.pause_ui.open()
	g.pause_ui.set_tab(2)
	check(dev.visible and not g.pause_ui.opt_root.visible, "dev tab opens")
	var hp: float = g.player.hp
	dev.toggle_god()
	g._hurt_player(50.0)
	check(g.player.hp == hp, "no damage: on")
	dev.toggle_god()
	g._hurt_player(5.0)
	check(g.player.hp < hp, "no damage: off again")
	dev.set_speed(2.0)
	g.pause_ui.close()
	g._process(0.016)
	check(is_equal_approx(Engine.time_scale, 2.0), "game speed applies while playing")
	g.paused = true
	g._process(0.016)
	check(is_equal_approx(Engine.time_scale, 1.0), "menus stay at normal speed")
	g.paused = false
	dev.set_speed(1.0)
	g._process(0.016)
	check(is_equal_approx(Engine.time_scale, 1.0), "speed back to normal")
	var lv: int = g.player.level
	dev.add_levels(5)
	check(g.player.level == lv + 5 and g.pending_levels >= 5, "levels added with their cards")
	var t: float = g.run_time
	dev.skip_time(60.0)
	check(is_equal_approx(g.run_time, t + 60.0), "time skipped")
	dev.spawn_boss()
	check(g._boss_alive(), "boss spawned")
	var n: int = g.enemies.size()
	dev.spawn_horde()
	check(g.enemies.size() > n and g.enemies.size() <= g.ENEMY_CAP, "horde spawned within the limit")
	dev.clear_enemies()
	check(not g._boss_alive() and g.enemies.is_empty(), "enemies cleared")
	var co: int = int(SV.d["coins"])
	var ti: int = int(SV.d["tickets"])
	dev.add_wallet("coins", 1000)
	dev.add_wallet("tickets", 10)
	check(int(SV.d["coins"]) == co + 1000 and int(SV.d["tickets"]) == ti + 10, "coins and tickets added")
	dev.toggle_overlay()
	g.choosing = false
	g.pending_levels = 0
	g._process(0.016)
	check(g.hud.dev_text.contains("FPS"), "stats overlay shows")
	await drop(g)

func t_leave() -> void:
	SNAP.clear()
	var g = await new_game()
	g._app_left()
	check(g.paused and not FileAccess.file_exists(SNAP.PATH), "leaving in the first seconds pauses without a save")
	g.paused = false
	g.run_time = 100.0
	g.stick._id = 0
	g.stick.axis = Vector2.RIGHT
	g._app_left()
	check(g.paused and g.stick.axis == Vector2.ZERO and FileAccess.file_exists(SNAP.PATH), "leaving pauses, frees the joystick and saves")
	g.paused = false
	g.choosing = true
	g._app_left()
	check(not g.paused, "leaving with cards open does not stack the pause menu")
	g.choosing = false
	g._finish_run()
	check(not FileAccess.file_exists(SNAP.PATH), "finishing the run removes the save")
	await drop(g)

func t_resume() -> void:
	SV.d["start_item"] = "leftovers"
	SV.d["inventory"] = {"leftovers": 2}
	var g = await new_game()
	check(int(SV.d["inventory"]["leftovers"]) == 1, "new run uses one starting item")
	g.run_time = 400.0
	g.kills = 77
	g.coins = 55
	g.player.level = 21
	g.player.xp = 12.0
	g.player.xp_next = g._xp_need(21)
	g._apply_pevo("5")
	g.stat_lv["atk"] = 3
	g.player.moves.append(g._new_move("water-gun", 3))
	g.player.moves.append(g._new_move("tackle", g._max_lvl(g._new_move("tackle", 1))))
	g._evolve(g.player.moves[-1])
	g.pending_levels = 2
	g.dir_map = true
	g.dir_done = {"wave": true, "rift": true, "meowth": true, "boss": true, "map": true}
	g.boss_idx = 1
	g.runx.collect("sphere:sleep")
	g.kec.kc["fortune"] = 1
	g.player.position = g._free_spot(Vector2(900.0, -500.0), 14.0)
	g.alpha._make_ally({"dex": 25, "types": ["electric"], "name": "Pikachu", "pos": g.player.position})
	g.player.hp = 41.0
	var b = g._spawn_boss(g.boss_run[1])
	b.hp = roundf(b.max_hp * 0.4)
	var old: Dictionary = {}
	for k in SNAP.MAIN_KEYS:
		old[k] = var_to_str(SNAP._clean(g.get(k)))
	var cast: Array = g.cast_run.map(func(t): return var_to_str(t["list"]))
	var mv: String = var_to_str(SNAP._clean(g.player.moves))
	var pos: Vector2 = g.player.position
	var frac: float = b.hp / b.max_hp
	var bdex: int = b.dex
	var spd: float = g._spd()
	var atk: float = g._atk()
	var terr := []
	for i in range(40):
		terr.append(g.ground.terrain(i * 3 - 60, i - 20))
	var t0: int = Time.get_ticks_usec()
	check(SNAP.save(g), "run saved")
	print("INFO: save took %.2f ms, %d bytes" % [float(Time.get_ticks_usec() - t0) / 1000.0, FileAccess.get_file_as_bytes(SNAP.PATH).size()])
	await drop(g)
	SV.run_dex = 7
	var snap: Dictionary = SNAP.peek()
	check(not snap.is_empty(), "save can be read back")
	SNAP.arm(snap)
	g = await new_game(SV.run_mode)
	var bad: Array = []
	for k in SNAP.MAIN_KEYS:
		# pdex: la partida reanudada ya ha hecho aparecer enemigos nuevos
		if k == "cast_run":   # "bio" es una cache que crece al aparecer enemigos: se compara el reparto
			for i in range(cast.size()):
				if var_to_str(g.cast_run[i]["list"]) != cast[i]:
					bad.append(k)
		elif k != "run_pdex_s" and var_to_str(SNAP._clean(g.get(k))) != old[k]:
			bad.append(k)
	check(bad.is_empty(), "run state is identical %s" % [bad])
	check(var_to_str(SNAP._clean(g.player.moves)) == mv, "moves, levels and evolved moves are identical")
	check(g.player.dex == 5 and g.player.level == 21 and g.player.hp == 41.0 and g.runx.species == 5, "evolved Pokémon, level and health are back")
	check(is_equal_approx(g._spd(), spd) and is_equal_approx(g._atk(), atk), "speed and damage match")
	check(g.player.position == pos, "same position")
	var terr2 := []
	for i in range(40):
		terr2.append(g.ground.terrain(i * 3 - 60, i - 20))
	check(terr == terr2, "same map")
	check(int(SV.d["inventory"]["leftovers"]) == 1 and String(SV.d["start_item"]) == "leftovers", "resuming does not use another starting item")
	check(g.runx.spheres.has("sleep") and int(g.kec.kc.get("fortune", 0)) == 1, "spheres and Kecleon items are back")
	var rb = null
	for e in g.enemies:
		if e.boss:
			rb = e
	check(rb != null and rb.dex == bdex and absf(rb.hp / rb.max_hp - frac) < 0.01, "live boss is back with its health")
	check(is_instance_valid(g.legend) and g.legend.alpha and g.legend.dex == 25, "ally is back")
	check(g.ret_cd > 2.0 and g.player.invuln > 2.0, "3-2-1 countdown before the action")
	g.set_process(true)
	for i in range(5):
		await process_frame
	g.ret_cd = 0.0
	for i in range(30):
		await process_frame
	check(g.choosing and g.cards.open and g.pending_levels == 2, "pending level cards are offered again")
	g.set_process(false)
	g._on_card_chosen(0)
	g._finish_run()
	check(SNAP.peek().is_empty(), "a resumed run cannot be continued after it ends")
	await drop(g)

func t_modes() -> void:
	SV.d["team"] = [4, 7, 25]
	for md in ["type", "daily", "rush", "tower", "rifts", "team", "coop"]:
		SV.run_dex = 4
		var g = await new_game(md)
		g.run_time = 130.0
		if md == "team":
			g._swap_team(1)
		if md == "tower":
			g.tw_floor = 7
			g.tw_init = true
		if md == "rush":
			g.rush_i = 3
		var dex: int = g.player.dex
		var bio: int = g.biome_off
		var mv: String = var_to_str(SNAP._clean(g.player.moves))
		var ok: bool = SNAP.save(g)
		await drop(g)
		var snap: Dictionary = SNAP.peek()
		ok = ok and not snap.is_empty()
		if ok:
			SNAP.arm(snap)
			g = await new_game(SV.run_mode)
			ok = g.mode == md and g.player.dex == dex and g.biome_off == bio and var_to_str(SNAP._clean(g.player.moves)) == mv and g.run_time == 130.0
			if md == "team":
				ok = ok and g.team.size() == 3 and g.team_cur == 1 and g._pdex() == 7
				g._swap_team(2, true)
				ok = ok and g._pdex() == 25
			if md == "tower":
				ok = ok and g.tw_floor == 7 and g.pending_levels == 0
			if md == "rush":
				ok = ok and g.rush_i == 3
			g.set_process(true)
			g.ret_cd = 0.0
			for i in range(20):
				await process_frame
			ok = ok and not g.player.dead
			await drop(g)
		check(ok, "continue works in mode " + md)
	SNAP.clear()
	for md in ["party", "chal", "weekly"]:
		SV.run_chal = {"id": 1}
		var g = await new_game(md)
		g.run_time = 100.0
		check(not SNAP.save(g), "no save in mode " + md)
		await drop(g)

func t_misc() -> void:
	await t_cards()
	await t_notch()
	t_files()
	t_haptics()

# Subir de nivel siempre deja elegir mientras quede algo que elegir
func t_cards() -> void:
	var g = await new_game()
	g.set_process(false)
	var skipped := 0
	for i in 400:
		if not g._picks_useful(g._offer()):
			skipped += 1
	check(skipped == 0, "level-ups never skip the cards (%d of 400)" % skipped)
	check(not g._picks_useful([{"cat": "stat", "id": "heal"}]), "with everything maxed the random bonus stays")
	drop(g)
	await process_frame

# El resumen de pausa queda dentro de la zona segura
func t_notch() -> void:
	for ins in [Vector4(94, 0, 94, 33), Vector4(120, 20, 0, 0)]:
		DSP.force = ins
		var g = await new_game()
		g.set_process(false)
		g.pause_ui.open()
		for i in 4:
			await process_frame
		var vp: Vector2 = root.get_visible_rect().size
		var safe := Rect2(ins.x, ins.y, vp.x - ins.x - ins.z, vp.y - ins.y - ins.w)
		var bad: Array = []
		for c in [g.pause_ui.head_row, g.pause_ui.stat_sc, g.pause_ui.sum_sc, g.pause_ui.sum_back, g.pause_ui.sum_quit, g.pause_ui.tab_bar]:
			if not safe.encloses(c.get_global_rect()):
				bad.append([c, c.get_global_rect()])
		check(g.pause_ui.visible and bad.is_empty(), "pause summary clears the notch %s %s" % [ins, bad])
		drop(g)
		await process_frame
	DSP.force = Vector4.ZERO

func t_files() -> void:
	var f := FileAccess.open(SNAP.PATH, FileAccess.WRITE)
	f.store_string("garbage garbage garbage")
	f.close()
	check(SNAP.peek().is_empty(), "a damaged save is ignored")
	SNAP.clear()
	check(SNAP.peek().is_empty(), "no save, nothing to continue")

func t_haptics() -> void:
	SV.d["settings"]["vibration"] = true
	MOB._until = 0.0
	check(MOB.haptic("dash"), "light buzz")
	check(MOB.haptic("boss"), "a strong buzz overrides a light one")
	check(not MOB.haptic("hurt"), "a light one does not cut a strong one")
	SV.d["settings"]["vibration"] = false
	MOB._until = 0.0
	check(not MOB.haptic("boss"), "vibration switch is respected")
	SV.d["settings"]["fps_cap"] = 30
	MOB.apply_fps()
	check(Engine.max_fps == 30 and MOB.fps_scale() == 0.5, "battery mode caps at 30")
	SV.d["settings"]["fps_cap"] = 0
	MOB.apply_fps()
	check(Engine.max_fps == 0, "max uses the screen rate")

func tap(c: Control) -> void:
	var p: Vector2 = root.get_final_transform() * c.get_global_rect().get_center()
	for on in [true, false]:
		var ev := InputEventMouseButton.new()   # Godot convierte el dedo en raton para los botones
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = p
		ev.global_position = p
		ev.pressed = on
		Input.parse_input_event(ev)
		await process_frame
		await process_frame

func exit_btn(n: Node, words: Array) -> Button:
	for b in n.find_children("*", "Button", true, false):
		if b.is_visible_in_tree():
			for w in words:
				if b.text.contains(w) or b.text.contains(L.t(w)):
					return b
	return null

# iOS no tiene boton "atras" del sistema: el de cada pantalla tiene que responder al dedo
func t_back() -> void:
	for ins in [Vector4.ZERO, Vector4(94, 0, 94, 33)]:
		DSP.force = ins
		var m = load("res://scenes/menu.tscn").instantiate()
		root.add_child(m)
		for i in 10:
			await process_frame
		var bad: Array = []
		for n in m.screens.keys():
			if n in ["main", "test"]:
				continue
			m._show(n)
			for i in 4:
				await process_frame
			# Ajustes tapa la barra de arriba y trae su propio "Cerrar"
			var b: Button = exit_btn(m.screens[n], ["Cerrar"]) if n == "settings" else m.back_btn
			if b != null:
				await tap(b)
			if m.cur == n:
				bad.append(n)
		check(bad.is_empty(), "every menu screen can be left by touch %s %s" % [ins, bad])
		m._show("main")
		bad = []
		for sec in ["home", "bag", "dress", "mastery", "profile", "weekly"]:
			var ui = EXP.open(m)
			ui.section = sec
			ui.refresh()
			for i in 4:
				await process_frame
			await tap(exit_btn(ui, ["Volver"]))
			if m.get_node_or_null("ExpansionUI") != null:
				bad.append(sec)
				ui.close()
				await process_frame
		check(bad.is_empty(), "Backpack & Wardrobe can be left by touch %s %s" % [ins, bad])
		check(m.screens["main"].is_visible_in_tree() and m.main_play_btn.is_visible_in_tree(), "the home screen comes back")
		await drop(m)
		# Ajustes abiertos desde la pausa
		var g = await new_game()
		g.pause_ui.open()
		g._open_settings()
		for i in 6:
			await process_frame
		var c: Button = exit_btn(g, ["Cerrar"])
		var found: bool = c != null
		if found:
			await tap(c)
		check(found and not g.settings_open, "settings opened during a run can be closed by touch")
		# Casino Rocket
		var out := [false]
		var cas = load("res://scripts/rocket_casino.gd").open(root, 4, func(): out[0] = true)
		for i in 4:
			await process_frame
		await tap(exit_btn(cas, ["Salir del casino  ➜"]))
		for i in 90:
			if out[0]:
				break
			await process_frame
		check(out[0], "the casino can be left by touch")
		await drop(g)
	DSP.force = Vector4.ZERO

# Menu Dev de la portada: cambia el guardado, y "Undo all" lo deja como estaba
func t_home() -> void:
	var m = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	for i in 10:
		await process_frame
	SV.d["selected"] = 4
	check(m.codes_top.is_visible_in_tree() and not m.codes_top.get_global_rect().intersects(m.main_play_btn.get_global_rect()), "the Codes button is on the home screen")
	await tap(m.codes_top)
	check(m.cur == "codes" and not m.codes_ui.dev_row.visible, "it opens the Codes page, without a trace of the Dev menu")
	m.codes_ui.edit.text = "I am a CHEATER "
	await tap(m.codes_ui.ok_btn)
	check(m.cur == "dev", "iamacheater opens the Dev page")
	for i in 4:
		await process_frame
	var h = m.dev_home
	var before := ""
	var coins: int = int(SV.d["coins"])
	await tap(h.first_btn)
	check(int(SV.d["coins"]) == coins + 1000, "a tap adds 1000 coins")
	for w in h.WALLET:
		var was: int = int(SV.d.get(w[1], 0))
		h.add_wallet(w[1], 10)
		check(int(SV.d[w[1]]) == was + 10 and h.labels[w[1]].text.ends_with(h._num(was + 10)), "wallet: %s" % w[0])
	h.upgrades(1)
	check(SV.up_total(4) == SV.UPGRADES.size() and SV.up_total(7) == 0, "upgrades +1, only the selected Pokemon")
	h.upgrades(1)
	check(SV.up_level("tm", 4) == 1 and SV.up_level("hp", 4) == 2, "upgrades stop at their maximum")
	h.mastery(1)
	check(SV.mastery_level(int(SV.mastery(4)["pts"])) == 1, "mastery +1")
	h.mastery(5)
	check(SV.is_master(4) and not SV.is_master(7), "mastery max")
	h.all_owned = true
	h.upgrades(99)
	h.mastery(5)
	check(SV.up_total(7) == h._up_max() and SV.is_master(7), "all owned Pokemon")
	h.upgrades(-99)
	h.mastery(-5)
	check(SV.up_total(7) == 0 and SV.mastery_level(int(SV.mastery(7)["pts"])) == 0, "levels reset")
	h.unlock_pokemon(true)
	check(SV.owned_count() == SV.dex_list.size() and bool(SV.d["owned"]["25"]["shiny"]), "all Pokemon unlocked")
	h.unlock_tms()
	h.unlock_z()
	h.unlock_trails()
	h.unlock_diff()
	check(h.GP.locked_ids().is_empty() and not SV.zm_types(4).is_empty() and SV.has_trail("lava") and SV.diff_unlocked() == 2, "TMs, Z-Moves, trails and difficulties")
	h.add_items()
	check(int(SV.d["inventory"]["leftovers"]) >= 5 if SV.d["inventory"].has("leftovers") else SV.d["inventory"].size() == h.TD.ITEMS.size() - 1, "backpack items")
	h.fill_eggs()
	check(SV.eggs().size() == SV.EGG_MAX, "eggs filled")
	h.hatch_eggs()
	check(SV.eggs().is_empty(), "eggs hatched")
	# todas las pantallas aguantan la coleccion completa
	for n in m.screens.keys():
		if n != "test" and n != "dev":
			m._show(n)
			await process_frame
	m.cur = "dev"
	h.restore()
	m._show("dev")
	before = var_to_str(SV.d)
	h.add_wallet("coins", 5)
	h.unlock_pokemon(false)
	h.restore()
	check(var_to_str(SV.d) == before, "Undo all restores the save")
	SV.loaded = false
	SV.ensure()
	check(int(SV.d["coins"]) == int(str_to_var(before)["coins"]), "changes are written to disk")
	await tap(m.back_btn)
	check(m.cur == "main", "Back leaves the Dev page")
	await drop(m)


func swipe(from: Vector2, dy: float) -> void:
	var xf: Transform2D = root.get_final_transform()
	for i in 12:
		var ev: InputEventMouse = InputEventMouseMotion.new() if i > 0 and i < 11 else InputEventMouseButton.new()
		ev.position = xf * (from + Vector2(0.0, dy * float(mini(i, 10)) / 10.0))
		ev.global_position = ev.position
		if ev is InputEventMouseButton:
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = i == 0
		else:
			ev.button_mask = MOUSE_BUTTON_MASK_LEFT
			ev.relative = xf.basis_xform(Vector2(0.0, dy / 10.0))
		Input.parse_input_event(ev)
		await process_frame
	await process_frame

# Lista de Pokemon: una sola lista continua
# The run clock stands still in rift fights; hordes get no crowd bonus
func t_news() -> void:
	var PN = load("res://scripts/patchnotes.gd")
	var all: Array = PN.all()
	var ok := true
	var seen := {}
	var last := "9999"
	for e in all:
		ok = ok and String(e["date"]) <= last and not seen.has(e["ver"]) and PN.text(e["title"]) != ""
		last = String(e["date"])
		seen[e["ver"]] = true
		var n := 0
		for k in ["new", "changes", "fixes"]:
			for ln in e.get(k, []):
				n += 1
				ok = ok and PN.text(ln).length() > 5 and (not ln is Array or ln.size() == 2)
		ok = ok and n > 0
	check(ok, "what's new: every version has notes, newest first (%d versions)" % all.size())
	for v in ["7.1 iOS 1", "7.1 iOS 2", "7.2.5", "7.2.6", "7.2.6.1", "7.2.6.2", "7.2.6.3", "7.2.6.4", "7.2.6.5", "7.2.6.6", "7.2.6.7", "7.1"]:
		check(seen.has(v), "what's new lists " + v)
	SV.d["stats"]["runs"] = 3
	var old: String = PN.UPD.APP_VERSION
	PN.UPD.APP_VERSION = "7.2.6.7"
	SV.d["notes_seen"] = "7.2.6.6"
	check(PN.should_show() and not PN.should_show(), "it opens once after an update")
	PN.UPD.APP_VERSION = old
	var m = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m._show("news")
	await process_frame
	check(m.news_btns.size() == all.size(), "the screen lists all versions")
	for i in all.size():
		m._news_select(i)
	await process_frame
	check(m.news_box.get_child_count() >= 2, "each version opens")
	m.queue_free()
	await process_frame


func t_clock() -> void:
	var g = await new_game()
	g.dev_god = true
	g.diff = 2
	g.run_time = 200.0
	g._open_rift()
	g._arena_begin()
	var hp0: float = float(g._scale_at(g._dt())["hp"])
	var f0: float = g.fight_t()
	g.ret_cd = 0.0
	g.choosing = false
	for i in 60:
		g._process(0.05)
	check(is_equal_approx(g.run_time, 200.0) and g.fight_t() > f0, "rift fight: run clock stops, fight timers go on (+%.2f s)" % (g.fight_t() - f0))
	check(is_equal_approx(hp0, float(g._scale_at(g._dt())["hp"])), "enemies don't grow during a rift fight")
	g.mode = "rifts"
	check(not g._clock_held(), "rift time trial still counts in rifts")
	g.mode = "normal"
	g._arena_end(true)
	g.choosing = false
	g.ret_cd = 0.0
	check(g.arena == null, "the rift closes")
	var t1: float = g.run_time
	for i in 10:
		g._process(0.05)
	check(g.run_time > t1, "run clock goes on after the rift")
	# crowd bonus
	g.set_process(false)
	for x in g.enemies.duplicate():
		x.dead = true
		x.queue_free()
	g._cleanup_enemies()
	g.run_time = 425.0
	var def: Dictionary = g._bag_at(425.0)[0]
	g.horde_defs = [def]
	g.event_id = "horde"
	var hp := []
	for n in 2:
		hp.append(g._spawn_one().max_hp)
		while g.enemies.size() < 60:
			g._spawn_one()
	check(hp[0] > 0.0 and is_equal_approx(hp[0], hp[1]), "hordes: no crowd bonus (%d with few, %d with many enemies)" % [hp[0], hp[1]])
	g.event_id = ""


func t_balance() -> void:
	var g = await new_game()
	g.dev_god = false
	var e = g._spawn_one()
	for df in 3:
		g.diff = df
		g.stat_lv["fang"] = 8
		g.player.max_hp = 400.0
		g.player.hp = 1.0
		g.steal_left = g._steal_rate()
		for i in 20:
			e.dead = false
			e.max_hp = 1.0e9
			e.hp = 1.0e9
			g._hit_enemy(e, 1.0e5, Color.WHITE, Vector2.RIGHT, 0.0, "normal", 0, 0, 0.0)
		check(g.player.hp > 1.0 and g.player.hp <= 1.0 + [60.0, 40.0, 25.0][df], "life steal is limited (difficulty %d: +%.0f of 400)" % [df, g.player.hp - 1.0])
		g.stat_lv["def"] = 50
		check(is_equal_approx(g._reduction(), g.RED_CAP[df]), "damage reduction stops at its cap (difficulty %d)" % df)
		g.drop_next.clear()
		var got := 0
		for i in 50:
			got += 1 if g._drop_ok("item") else 0
		check(got == 1, "one random item at a time (difficulty %d)" % df)
	g.stat_lv["def"] = 0
	# late boss
	var b: Dictionary = {"dex": 149, "name": "Dragonite", "hp": 9000.0, "spd": 50.0, "dmg": 40.0, "xp": 500.0, "behavior": "chase"}
	g.diff = 0
	g.run_time = 1380.0
	var weak = g._spawn_boss(b.duplicate(true))
	g.diff = 2
	var strong = g._spawn_boss(b.duplicate(true))
	var normal = g._spawn_one()
	check(strong.max_hp > weak.max_hp * 3.0 and strong.max_hp > normal.max_hp * 2.0, "late Nightmare bosses outlast normal enemies (%d, normal %d)" % [strong.max_hp, normal.max_hp])
	var early = g._spawn_boss(b.duplicate(true), 600.0)
	check(is_equal_approx(early.max_hp, roundf(roundf(9000.0 * 2.0) * g.DIFF_BOSS[2])), "bosses before minute 15 are unchanged")
	# far enemies come back
	for x in g.enemies.duplicate():
		x.dead = true
		x.queue_free()
	g._cleanup_enemies()
	var f = g._spawn_one()
	f.behavior = "chase"
	f.position = g.player.position + Vector2(5000.0, 0.0)
	g.diff = 0
	g._catch_up(1.0)
	check(f.position.distance_to(g.player.position) > 4000.0, "Normal: enemies left behind stay there")
	g.diff = 2
	g._catch_up(1.0)
	check(f.position.distance_to(g.player.position) < 1500.0, "Nightmare: enemies left behind come back")
	# shots hit the same enemies as a full search would
	for x in g.enemies.duplicate():
		x.dead = true
	g._cleanup_enemies()
	var mv: Dictionary = g._new_move("confusion", 1)
	var ok := true
	for i in 60:
		var t = g._spawn_one()
		t.max_hp = 1.0e9
		t.hp = 1.0e9
		t.position = g.player.position + Vector2(randf_range(-300.0, 300.0), randf_range(-300.0, 300.0))
	var cells := {}
	var mr := 0.0
	for t in g.enemies:
		var k := Vector2i(floori(t.position.x / g.SHOT_CELL), floori(t.position.y / g.SHOT_CELL))
		if not cells.has(k):
			cells[k] = []
		cells[k].append(t)
		mr = maxf(mr, t.radius)
	for i in 300:
		var p0: Vector2 = g.player.position + Vector2(randf_range(-350.0, 350.0), randf_range(-350.0, 350.0))
		var p1: Vector2 = p0 + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 60.0)
		var near: Array = g._cell_enemies(cells, p0, p1, 8.0 + mr)
		for t in g.enemies:
			if Geometry2D.get_closest_point_to_segment(t.position, p0, p1).distance_to(t.position) <= t.radius + 8.0 and not near.has(t):
				ok = false
	check(ok, "the fast search misses no hit")
	# experience is never lost when orbs join
	for o in g.orbs.duplicate():
		o.queue_free()
	g.orbs.clear()
	for i in 200:
		g._spawn_orb(g.player.position + Vector2(600.0 + randf() * 200.0, 0.0), "xp", 10.0)
	var total := 0.0
	for o in g.orbs:
		total += o.value
	check(is_equal_approx(total, 2000.0) and g.orbs.size() < 100, "joined orbs keep all experience (%d orbs)" % g.orbs.size())
	# background pictures
	var SPR = load("res://scripts/sprites.gd")
	var path := "res://assets/pokemon/9/Attack.png"
	SPR.cache.erase(path)
	check(not SPR.ready(path), "a missing picture is not waited for")
	for i in 200:
		await process_frame
		SPR.pump()
		if SPR.cache.has(path):
			break
	check(SPR.ready(path) and SPR.jobs.is_empty(), "it arrives in the background")
	await drop(g)


func t_log() -> void:
	var RL = load("res://scripts/run_log.gd")
	for i in [1, 2, 3, 4]:
		DirAccess.remove_absolute(RL.DIR + "%d.txt" % i)
	var g = await new_game()
	g.set_process(true)
	g.dev_god = false
	g.rl.span = 0.5
	var hp0: float = g.player.hp
	g._hurt_player(5.0)
	g._collect("coin", 5.0)
	var e = g._spawn_one()
	g._damage_enemy(e, 1.0e6)
	for i in 180:
		await create_timer(0.01).timeout
	check(g.rl.rows.size() >= 2, "rows are recorded during play")
	var hits := 0
	var hurt := 0.0
	var dmg := 0.0
	var coin := 0
	var split_ok := true
	for r in g.rl.rows:
		hits += r["hits"]
		hurt += r["hurt"]
		dmg += r["dmg"]
		coin += int(r["got"].get("coin", 0))
		var sum := 0.0
		for k in r["g"]:
			sum += float(r["g"][k]) / 1000.0
		split_ok = split_ok and absf(sum - float(r["ms"])) < float(r["ms"]) * 0.1
	check(hits >= 1 and hurt > 0.0 and dmg > 0.0 and coin == 1, "hits, damage and pickups are counted")
	var tm: int = Time.get_ticks_usec()
	for i in 26000:
		g.rl.mark("test")
	var per: float = float(Time.get_ticks_usec() - tm) / 1000000.0
	print("INFO: the log costs %.3f ms per frame" % per)
	check(per < 0.2, "the log itself costs next to nothing")
	check(split_ok, "the parts of a frame add up to the whole frame")
	var n0: int = g.rl.cur.get("n", 0)
	g.paused = true
	await process_frame
	var n1: int = g.rl.cur.get("n", 0)
	for i in 20:
		await process_frame
	check(g.rl.cur.get("n", 0) - n1 <= 1, "pauses are not measured")
	g.paused = false
	for i in 300:
		g.rl.rows.append(g.rl.rows[0].duplicate(true))
	g.rl._row()
	g.rl.cur["n"] = 1
	g.rl._close_row()
	check(g.rl.span == 1.0 and g.rl.rows.size() < 200, "long runs are joined into fewer rows")
	g.rl.finish()
	var t: String = RL.read(1)
	check(t.begins_with("PKS RUN LOG") and t.contains("[BALANCE]") and t.contains("END died=") and t.length() < 120000, "the log is saved at the end")
	check(not t.contains(String(SV.d.get("nick", "")) + " ") or String(SV.d.get("nick", "")) == "", "it doesn't contain the player's name")
	await drop(g)
	for i in 3:
		var g2 = await new_game()
		g2.set_process(true)
		g2.rl.span = 0.1
		for j in 30:
			await create_timer(0.01).timeout
		await drop(g2)
	check(FileAccess.file_exists(RL.DIR + "3.txt") and not FileAccess.file_exists(RL.DIR + "4.txt"), "only the last 3 runs are kept")
	var m = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	for i in 6:
		await process_frame
	m.set_tab = 3
	m._show("settings")
	await process_frame
	var bs: Array = m.find_children("*", "Button", true, false).filter(func(b): return ["Copy run log", "Copy last 3 runs"].has(b.text))
	check(bs.size() == 2, "Settings offers both copy buttons")
	m.queue_free()
	await process_frame


func t_second() -> void:
	var dx: int = int(SV.d["selected"])
	var keep: Dictionary = SV.d.duplicate(true)
	SV.run_mode = "normal"
	SV.d["pup"][str(dx)] = {"moves": 1, "tm": 1}
	SV.d["ptm2"] = {}
	var first: String = SV.start_move_of(dx)
	var pool: Array = SV.tm_pool(dx)
	pool.erase(first)
	var want: String = String(pool[pool.size() - 1])
	var seen := {}
	for i in 12:
		var r = await new_game()
		seen[String(r.player.moves[1]["id"])] = true
		await drop(r)
	check(seen.size() > 1, "without a choice the second move is random")
	SV.d["pban"][str(dx)] = [want]
	var m = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	for i in 6:
		await process_frame
	m._show("up")
	for i in 4:
		await process_frame
	by_fk(m, "tm2elegir").pressed.emit()
	for i in 4:
		await process_frame
	check(by_fk(m, "tm2:") != null and by_fk(m, "tm2:" + first) == null, "Upgrades offers a second move, without the first one")
	by_fk(m, "tm2:" + want).pressed.emit()
	for i in 4:
		await process_frame
	check(SV.second_move_of(dx) == want and by_fk(m, "tm2:" + want).text.begins_with("✔") and not SV.ban_list(dx).has(want), "the choice is saved, marked and no longer banned")
	var same := true
	for i in 6:
		var r2 = await new_game()
		same = same and r2.player.moves.size() == 2 and String(r2.player.moves[0]["id"]) == first and String(r2.player.moves[1]["id"]) == want
		await drop(r2)
	check(same, "every run starts with exactly the two chosen moves")
	SV.tm_set(dx, want)
	check(SV.start_move_of(dx) == want and SV.second_move_of(dx) == first, "choosing the second one as first swaps them")
	SV.ban_toggle(dx, first, 3)
	check(SV.second_move_of(dx) == "", "banning it makes it random again")
	SV.second_set(dx, first)
	SV.run_mode = "weekly"
	check(SV.second_move_of(dx) == "", "the weekly challenge ignores it")
	SV.run_mode = "normal"
	m.queue_free()
	SV.d["owned"][str(dx)]["shiny"] = true
	SV.d["dress"] = {}
	SV.d.erase("shiny_v2")
	SV.d["shiny_on"] = false
	SV._migrate_upgrades()
	check(SV.show_shiny(dx), "an older save shows shiny colours from now on")
	SV.d["shiny_on"] = false
	SV._migrate_upgrades()
	check(not SV.show_shiny(dx), "and switching them off stays off")
	for on in [false, true]:
		SV.set_dress(dx, "shiny", 1 if on else 0)
		var g = await new_game()
		check(bool(g.player.shiny) == on, "in a run the Pokemon is %s" % ("shiny" if on else "normal"))
		await drop(g)
	SV.d = keep
	await process_frame


func t_filter() -> void:
	var keep_owned: Dictionary = SV.d["owned"]
	SV.d["owned"] = {}
	for i in range(0, 200, 2):
		SV.add_owned(int(SV.dex_list[i]["dex"]), i % 10 == 0)
	var m = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	for i in 10:
		await process_frame
	m._show("dex")
	for i in 4:
		await process_frame
	var all: int = m._dex_filtered().size()
	var marks := true
	for k in m.dex_cards:
		marks = marks and (m.dex_cards[k].get_node_or_null("Shiny") != null) == bool(SV.d["owned"].get(str(k), {}).get("shiny", false))
	check(marks and m.dex_cards.values().any(func(c): return c.has_node("Shiny")), "exactly the shinies have the shiny icon in the list")
	var side: Array = []
	for i in [0, 2]:
		m.dex_sel = int(SV.dex_list[i]["dex"])
		m._dex_detail()
		side.append(m.dex_namebar.find_child("Shiny", false, false) != null)
	check(side == [true, false], "and next to the name in the details")
	await tap(m.dex_fbtn)
	for i in 4:
		await process_frame
	check(m.dex_pop != null and m.dex_pop.is_visible_in_tree(), "a tap opens the filter window")
	var press := func(n: String): (m.dex_pop.find_child(n, true, false) as Button).pressed.emit()
	var ok := func(f: Callable) -> bool:
		var l: Array = m._dex_filtered()
		return not l.is_empty() and l.all(f) and l.size() == SV.dex_list.filter(func(p): return SV.smeta.has(str(int(p["dex"]))) and f.call(p)).size()
	var own := func(p): return SV.d["owned"].get(str(int(p["dex"])), {})
	press.call("FShiny")
	check(ok.call(func(p): return bool(own.call(p).get("shiny", false))) and m._dex_filtered().size() == 20, "Shiny shows exactly the shinies you own")
	press.call("FNoShiny")
	check(ok.call(func(p): return SV.owns(int(p["dex"])) and not own.call(p)["shiny"]) and m._dex_filtered().size() == 80, "No shiny yet replaces Shiny")
	press.call("FNoShiny")
	check(m._dex_filtered().size() == all, "a second tap turns a filter off")
	press.call("FRar4")
	press.call("FRar5")
	check(ok.call(func(p): return int(p["rarity"]) >= 4), "two rarities show both")
	press.call("FType_fire")
	press.call("FType_water")
	check(ok.call(func(p): return int(p["rarity"]) >= 4 and (p["types"].has("fire") or p["types"].has("water"))), "types and rarities work together")
	press.call("FMissing")
	check(ok.call(func(p): return int(p["rarity"]) >= 4 and not SV.owns(int(p["dex"])) and (p["types"].has("fire") or p["types"].has("water"))), "Missing hides the ones you own")
	press.call("FMine")
	check(not m.dex_missing and m.dex_only_owned and m._dex_filter_n() == 4, "Mine only replaces Missing")
	var n: int = m._dex_filtered().size()
	check((m.dex_pop.find_child("FDone", true, false) as Button).text.contains(str(n)), "the button shows how many are left")
	var fits := true
	for c in m.dex_pop.find_children("F*", "Button", true, false):
		var r: Rect2 = c.get_global_rect()
		fits = fits and r.position.x >= 0.0 and r.end.x <= m.size.x
	check(fits, "no chip leaves the screen sideways")
	await tap(m.dex_pop.find_child("FDone", true, false))
	for i in 3:
		await process_frame
	check(m.dex_pop == null and m.dex_list_now.size() == n and m.dex_fbtn.text.contains("(4)") and m.dex_own_btn.button_pressed, "closing applies the filters")
	m._dex_filter_open()
	press.call("FClear")
	press.call("FStar")
	m._go_back()
	for i in 3:
		await process_frame
	check(m.dex_pop == null and m.cur == "dex", "Back closes only the filter window")
	check(m.dex_list_now.is_empty() and m.dex_hint.visible, "an empty result says so")
	m._dex_filter_open()
	press.call("FClear")
	m._dex_filter_close()
	check(m.dex_list_now.size() == all and m._dex_filter_n() == 0, "Clear filters brings everything back")
	SV.d["owned"] = keep_owned
	m.queue_free()
	await process_frame


func t_list() -> void:
	var m = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	for i in 10:
		await process_frame
	m._show("dex")
	for i in 4:
		await process_frame
	var sc: ScrollContainer = m.dex_scroll
	check(sc.scroll_vertical == 0, "the list opens at the top")
	var total: int = m._dex_filtered().size()
	var seen := {}
	var most := 0
	var gaps := 0
	var worst := 0
	var y := 0
	while true:
		sc.scroll_vertical = y
		var t0: int = Time.get_ticks_usec()
		await process_frame
		worst = maxi(worst, Time.get_ticks_usec() - t0)
		most = maxi(most, m.dex_cards.size())
		# cada hueco visible tiene su tarjeta
		for i in total:
			var ry: float = floorf(i / 6.0) * m.DEX_ROW - sc.scroll_vertical
			if ry + 126.0 > 0.0 and ry < sc.size.y:
				var c = m.dex_cards.get(int(m.dex_list_now[i]["dex"]))
				if c == null or absf(c.position.y - sc.scroll_vertical - ry) > 1.0 or not c.is_inside_tree():
					gaps += 1
				seen[int(m.dex_list_now[i]["dex"])] = true
		if sc.scroll_vertical < y:
			break
		y += 400
	check(seen.size() == total and total > 1000 and gaps == 0, "all %d Pokemon in one list, no gaps" % total)
	check(most < 90, "only the visible cards are loaded (at most %d)" % most)
	print("INFO: slowest scroll frame %.1f ms" % (worst / 1000.0))
	sc.scroll_vertical = 0
	await process_frame
	var sel0: int = m.dex_sel
	await swipe(sc.get_global_rect().get_center() + Vector2(0, 100), -200.0)
	check(sc.scroll_vertical > 150 and m.dex_sel == sel0, "a finger moves the list and opens nothing")
	sc.scroll_vertical = 5000
	await process_frame
	await process_frame
	var pick: int = 0
	for k in m.dex_cards:
		if sc.get_global_rect().encloses(m.dex_cards[k].get_global_rect()):
			pick = k
			break
	await tap(m.dex_cards[pick])
	check(m.dex_sel == pick and sc.scroll_vertical == 5000, "a tap far down opens that Pokemon, the list stays")
	for i in 80:
		await process_frame
	check(m.dex_cards.values().all(func(b): return not b.has_meta("art")), "every picture gets loaded")
	m._refresh_dex()
	await process_frame
	check(sc.scroll_vertical == 5000 and not m.dex_cards.is_empty(), "refreshing keeps the place")
	for i in 30:
		m._dex_step(1)
		await process_frame
	check(m.dex_cards.has(m.dex_sel) and sc.get_global_rect().grow(2.0).encloses(m.dex_cards[m.dex_sel].get_global_rect()), "the arrows keep the selected one in view")
	sc.scroll_vertical = 0
	m._dex_step(-1)
	m.dex_only_owned = true
	m.dex_top = true
	m._refresh_dex()
	for i in 3:
		await process_frame
	check(m.dex_cards.size() == 3 and sc.scroll_vertical == 0, "a filter starts at the top")
	# mando: bajar fila a fila
	m.dex_only_owned = false
	m.dex_top = true
	m._refresh_dex()
	await process_frame
	m.dex_cards[int(m.dex_list_now[0]["dex"])].grab_focus()
	for i in 20:
		for on in [true, false]:
			var ev := InputEventAction.new()
			ev.action = "ui_down"
			ev.pressed = on
			Input.parse_input_event(ev)
			await process_frame
	var f: Control = root.gui_get_focus_owner()
	check(f != null and f == m.dex_cards.get(int(m.dex_list_now[120]["dex"])), "controller: 20 times down is 20 rows down")
	await drop(m)

# Resultados del gacha: Aceptar siempre alcanzable, tambien con 100 tiradas y con muesca
func t_gacha() -> void:
	var m = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	for i in 10:
		await process_frame
	m._show("gacha")
	for ins in [Vector4.ZERO, Vector4(94, 0, 94, 33)]:
		DSP.force = ins
		for n in [1, 10, 100]:
			SV.d["tickets"] = 100
			var res: Array = SV.pull(1, n, "t1")
			if n == 100:
				res[60]["shiny"] = true
			SV.last_crystal = "fire"
			m._show_pulls(res)
			for i in 4:
				await process_frame
			var ok: Button = null
			for b in m.gacha_result.find_children("*", "Button", true, false):
				ok = b
			var view := Rect2(Vector2.ZERO, m.get_viewport_rect().size)
			view.size.y -= ins.w
			var sc: ScrollContainer = m.gacha_result.find_child("PullScroll", true, false)
			check(res.size() == n and view.encloses(ok.get_global_rect()) and view.encloses((sc.get_parent().get_parent() as Control).get_global_rect()), "x%d results fit, Accept is on screen (bottom inset %d)" % [n, int(ins.w)])
			if n == 100:
				for i in 60:
					await process_frame
				var pvs: Array = sc.get_child(0).get_children().map(func(c): return c.get_child(0))
				check(pvs.all(func(p): return not p.is_processing() and not p.hold), "x100: every picture is shown and stands still")
				var ranks: Array = pvs.map(func(p): return 10 if p.shiny else int(SV.dex_by[p.dex]["rarity"]))
				var want: Array = ranks.duplicate()
				want.sort()
				want.reverse()
				check(ranks == want, "x100: shinies first, then from legendary to common")
				# un gesto encima de los dibujos llega a la lista
				var wh := InputEventMouseButton.new()
				wh.button_index = MOUSE_BUTTON_WHEEL_DOWN
				wh.pressed = true
				wh.factor = 1.0
				wh.position = root.get_final_transform() * (sc.get_child(0).get_child(2).get_child(0) as Control).get_global_rect().get_center()
				wh.global_position = wh.position
				Input.parse_input_event(wh)
				wh = wh.duplicate()
				wh.pressed = false
				Input.parse_input_event(wh)
				await process_frame
				await process_frame
				check(sc.scroll_vertical > 0, "x100: scrolling works over the pictures")
				sc.scroll_vertical = 0
				await swipe(sc.get_global_rect().get_center(), -150.0)
				check(sc.scroll_vertical > 100, "x100: a finger moves the results")
				check(sc.size.y > 380.0, "x100: the box uses the screen height (%d)" % int(sc.size.y))
				sc.scroll_vertical = 99999
				await process_frame
				var cells: Array = sc.get_child(0).get_children()
				check(cells.size() == 100 and sc.get_global_rect().grow(1.0).encloses((cells[99] as Control).get_global_rect()), "x100: the last result can be scrolled to")
				sc.scroll_vertical = 0
			await tap(ok)
			check(not m.gacha_result.visible and m.cur == "gacha", "x%d: Accept closes the results" % n)
	DSP.force = Vector4.ZERO
	await drop(m)


# --- Prestigio ---
const PR = preload("res://scripts/prestige.gd")
const PRUN = preload("res://scripts/prestige_run.gd")

func pr_max(dx: int) -> void:
	var u := {}
	for id in PR.STATS:
		u[id] = int(SV.up_def(id)["max"])
	u["revive"] = 1
	u["wslot"] = 1
	SV.d["pup"][str(dx)] = u

func pr_set(dx: int, id: String, stars: int = 0) -> void:
	PR.set_stars(dx, stars)
	SV.d["prestige"][str(dx)]["ch"] = {"id": id, "done": false}
	SV.d["prestige"][str(dx)]["last"] = id

# Partida normal con un reto concreto
func pr_game(id: String):
	SV.run_dex = 4
	pr_max(4)
	pr_set(4, id)
	var g = await new_game()
	return g

func t_prestige() -> void:
	SV.d["prestige"] = {}
	SV.run_dex = 4
	check(PR.LIST.size() == 18 and PR.STATS.size() == 11, "18 challenges, 11 upgrades")
	var bad := ""
	for c in PR.LIST:
		for s in range(1, 10):
			var up: bool = PR.goal(c["id"], s + 1) >= PR.goal(c["id"], s) if c["id"] != "speed" else PR.goal(c["id"], s + 1) <= PR.goal(c["id"], s)
			if not up:
				bad += " " + String(c["id"])
		if PR.goal(c["id"], 1) != int(c["a"]) or PR.goal(c["id"], 10) != int(c["b"]) or PR.desc(c["id"], 3).contains("%s"):
			bad += " " + String(c["id"])
	check(bad == "", "targets go steadily from star 1 to star 10" + bad)
	# requisitos
	check(PR.challenge(4).is_empty() and not PR.can_prestige(4), "no challenge before the upgrades are maxed")
	pr_max(4)
	SV.d["pup"]["4"]["size"] = 0
	check(PR.challenge(4).is_empty(), "one missing upgrade is enough to wait")
	pr_max(4)
	var ch: Dictionary = PR.challenge(4)
	check(not ch.is_empty() and PR.challenge(4) == ch and PR.challenge(7).is_empty(), "maxed: one fixed challenge, only for that Pokemon")
	check(not PR.prestige(4), "no prestige without the challenge")
	# cambiar por monedas
	SV.d["coins"] = 999
	check(not PR.swap(4) and int(SV.d["coins"]) == 999, "a swap needs 1000 coins")
	SV.d["coins"] = 1000000
	var rep := false
	for i in 200:
		var old: String = PR.challenge(4)["id"]
		PR.swap(4)
		rep = rep or String(PR.challenge(4)["id"]) == old
	check(not rep and int(SV.d["coins"]) == 800000, "200 swaps: 1000 coins each, never the same twice in a row")
	# prestigio
	PR.complete(4)
	check(not PR.swap(4) and PR.can_prestige(4), "a finished challenge stays finished")
	var last: String = PR.challenge(4)["id"]
	var before: Dictionary = SV.d.duplicate(true)
	check(PR.prestige(4) and PR.stars(4) == 1 and PR.stars(7) == 0, "prestige gives one star to that Pokemon")
	check(PR.progress(4)[0] == 0 and SV.up_level("revive", 4) == 1 and SV.up_level("wslot", 4) == 1, "11 upgrades reset, the others stay")
	var after: Dictionary = SV.d.duplicate(true)
	for k in ["pup", "prestige"]:
		before.erase(k)
		after.erase(k)
	check(var_to_str(before) == var_to_str(after), "nothing else in the save changes")
	pr_max(4)
	check(String(PR.challenge(4)["id"]) != last and not PR.done(4), "the next star has another challenge")
	SV.loaded = false
	SV.ensure()
	check(PR.stars(4) == 1 and not PR.challenge(4).is_empty(), "stars and challenge are on disk")
	# bonus
	SV.d["pup"] = {}
	SV.run_mode = "normal"
	PR.set_stars(4, 0)
	var p0: Dictionary = SV.perks()
	PR.set_stars(4, 10)
	var p1: Dictionary = SV.perks()
	check(is_equal_approx(p1["atk"], p0["atk"] * 1.6) and is_equal_approx(p1["hp"], p0["hp"] + 120.0) and is_equal_approx(p1["coins"], p0["coins"] * 1.8) and is_equal_approx(p1["xp"], p0["xp"] * 1.4), "10 stars: +60% damage, +120 health, +80% coins, +40% XP")
	SV.run_mode = "weekly"
	var w1: Dictionary = SV.perks()
	PR.set_stars(4, 0)
	check(var_to_str(w1) == var_to_str(SV.perks()), "no bonus in the weekly challenge")
	SV.run_mode = "normal"
	PR.set_stars(4, 10)
	SV.run_dex = 7
	check(var_to_str(SV.perks()) == var_to_str(p0), "no bonus for another Pokemon")
	SV.run_dex = 4
	pr_max(4)
	check(PR.challenge(4).is_empty() and not PR.can_prestige(4), "10 stars is the end")

	# --- cada reto, con los avisos reales del juego ---
	for mode in ["weekly", "rush", "daily"]:
		pr_set(4, "kills")
		var gm = await new_game(mode)
		check(gm.prun.state == "", "no tracker in " + mode)
		await drop(gm)
	var g = await pr_game("loyal")
	for id in ["surf", "thunder", "psychic", "ember"]:
		if g._slot_list().size() < 2 and MAIN.MD.MOVES.has(id) and String(g.player.moves[0]["id"]) != id:
			g.player.moves.append(g._new_move(id, 1))
			g._arrange(g.player.moves[0])
	g._prun_tick(100.0)
	g.prun.event("dash")
	g._on_reroll() if g.rerolls > 0 else null
	check(g.prun.state == "on" and g.hud.prestige["text"] == "1:40 / 6:00", "Loyal: counts, other actions are fine")
	if g._slot_list().size() > 1:
		g._set_active(1 - g.player.slot)
	check(g._slot_list().size() > 1 and g.prun.state == "fail", "Loyal: switching by hand fails")
	g._prun_tick(400.0)
	check(not PR.done(4) and not g.player.dead, "a failed challenge is not completed and the run goes on")
	await drop(g)
	g = await pr_game("loyal")
	g._prun_tick(359.0)
	check(not PR.done(4), "not done one second early")
	g._prun_tick(1.1)
	check(PR.done(4) and g.prun.state == "done", "done at 6:00, while still playing")
	g._set_active(0)
	SV.loaded = false
	SV.ensure()
	check(PR.done(4), "and saved right away")
	await drop(g)

	g = await pr_game("nodash")
	g._dash_try(Vector2.RIGHT)
	check(g.prun.state == "fail", "No Dash: dashing fails")
	await drop(g)
	g = await pr_game("noreroll")
	g.rerolls = 1
	g.choosing = true
	g.cards.open = true
	g._on_reroll()
	check(g.prun.state == "fail", "No Second Thoughts: rerolling fails")
	await drop(g)
	g = await pr_game("healthy")
	g.player.hp = g.player.max_hp * 0.31
	g._prun_tick(1.0)
	check(g.prun.state == "on", "Healthy: 31% is fine")
	g.player.hp = g.player.max_hp * 0.29
	g._prun_tick(1.0)
	check(g.prun.state == "fail", "Healthy: 29% fails")
	await drop(g)
	g = await pr_game("minimal")
	while g.player.moves.size() < 2:
		g.player.moves.append(g.player.moves[0].duplicate(true))
	g._prun_tick(1.0)
	var two: bool = g.prun.state == "on"
	var stuck := [0, 0]
	for k in 2:
		g.prun.state = "on" if k == 0 else "fail"
		for i in 500:
			var o: Array = g._offer()
			if o.size() != 4 or o.all(func(c): return String(c["cat"]) == "new"):
				stuck[k] += 1
	g.prun.state = "on"
	check(stuck[0] == 0 and stuck[1] > 0, "Minimalist: never only new moves (0 of 500, otherwise %d)" % stuck[1])
	g.player.moves.append(g.player.moves[0].duplicate(true))
	g._prun_tick(1.0)
	check(two and g.prun.state == "fail", "Minimalist: 2 moves fine, 3 fail")
	await drop(g)
	g = await pr_game("raw")
	g.selected_power = "dyna"
	g._dyn_start()
	check(g.prun.state == "fail", "Raw Power: Dynamax fails")
	await drop(g)
	g = await pr_game("raw")
	g.selected_power = "tera"
	g._dyn_start()
	var tera_ok: bool = g.prun.state == "on"
	g._z_start()
	check(tera_ok and g.prun.state == "fail", "Raw Power: Z-Moves fail, Tera is allowed")
	await drop(g)
	g = await pr_game("untouched")
	g._prun_tick(40.0)
	g.player.invuln = 0.0
	var hp0: float = g.player.hp
	g._hurt_player(5.0)
	check(g.player.hp < hp0 and g.prun.n == 0.0 and g.prun.state == "on", "Untouched: a hit restarts the count")
	g._prun_tick(45.1)
	check(PR.done(4), "Untouched: 45 s without a hit")
	await drop(g)
	g = await pr_game("restless")
	for i in 100:
		g.player_vel = Vector2(150, 0) if i % 10 else Vector2.ZERO
		g._prun_tick(0.1)
	check(g.prun.n > 9.5, "Restless: turning around does not break it")
	g.player_vel = Vector2.ZERO
	for i in 5:
		g._prun_tick(0.1)
	check(g.prun.n == 0.0 and g.prun.state == "on", "Restless: standing still restarts it")
	await drop(g)

	g = await pr_game("spree")
	for i in 39:
		g.prun.event("kill", ["fire"])
	g._prun_tick(31.0)
	g.prun.event("kill", ["fire"])
	check(g.prun.state == "on" and g.prun.n == 1.0, "Killing Spree: only the last 30 s count")
	for i in 39:
		g.prun.event("kill", ["fire"])
	check(PR.done(4), "Killing Spree: 40 within 30 s")
	await drop(g)
	# derrotas y criticos de verdad
	for id in ["kills", "type", "speed", "crits"]:
		g = await pr_game(id)
		g._spawn_one(0.0, true)
		var e = g.enemies[-1]
		if id == "type":
			check(g.prun.type != "", "Type Expert: a type is chosen (%s)" % g.prun.type)
			g.prun.type = String(e.types[0])
		g.perks["crit"] = 1.0
		var tries := 0
		while (not e.dead or (id == "crits" and g.prun.n == 0.0)) and tries < 100:
			tries += 1
			e.max_hp = 1e9
			e.hp = 1e9 if id == "crits" and g.prun.n == 0.0 else 1.0
			if id == "crits":
				g._hit_enemy(e, 50.0, Color.WHITE, Vector2.RIGHT, 0.0, "normal", 0, 0, 0.0)
			else:
				g._damage_enemy(e, 9999.0)
		check(e.dead and g.prun.n >= 1.0, "%s: a real defeat counts" % PR.title(id))
		if id != "crits":
			check(g.prun.n == 1.0, "%s: only once" % PR.title(id))
		await drop(g)
	g = await pr_game("speed")
	g._prun_tick(301.0)
	check(g.prun.state == "fail", "Speedrunner: too late fails")
	await drop(g)
	g = await pr_game("speed")
	for i in 200:
		g.prun.event("kill", [])
	check(PR.done(4), "Speedrunner: 200 in time")
	await drop(g)
	for pair in [["chests", "chest"], ["bosses", "boss"], ["rifts", "rift"], ["evolves", "evolve"], ["crits", "crit"]]:
		g = await pr_game(pair[0])
		for i in PR.goal(pair[0], 1) - 1:
			g.prun.event(pair[1])
		var early: bool = PR.done(4)
		g.prun.event(pair[1])
		check(not early and PR.done(4), "%s: done exactly at its target" % PR.title(pair[0]))
		await drop(g)
	g = await pr_game("level")
	g.player.level = 14
	g._prun_tick(0.1)
	var l14: bool = PR.done(4)
	g.player.level = 15
	g._prun_tick(0.1)
	check(not l14 and PR.done(4), "Fast Learner: level 15")
	await drop(g)

	# --- continuar partida ---
	g = await pr_game("kills")
	for i in 123:
		g.prun.event("kill", [])
	g._prun_tick(50.0)
	g.run_time = 50.0
	g._snap_save()
	await drop(g)
	check(not SNAP.peek().is_empty(), "run saved")
	g = await resume_game()
	check(g.prun.state == "on" and g.prun.n == 123.0 and absf(g.prun.t - 50.0) < 0.1, "Continue run keeps the progress")
	g._snap_save()
	await drop(g)
	PR.swap(4, true)
	g = await resume_game()
	check(g.prun.state == "", "a swapped challenge does not take over an older run")
	await drop(g)
	SNAP.clear()

	# --- pantallas ---
	PR.set_stars(4, 3)
	pr_max(4)
	SV.d["selected"] = 4
	SV.d["coins"] = 50000
	var m = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	for i in 10:
		await process_frame
	m.up_dex = 4
	m._show("up")
	for i in 5:
		await process_frame
	var sw = by_fk(m.up_box, "prswap")
	var pb = by_fk(m.up_box, "prestige")
	check(sw != null and pb != null and pb.disabled, "Upgrades: swap offered, Prestige locked")
	await tap(sw)
	check(int(SV.d["coins"]) == 49000, "Upgrades: swap costs 1000")
	m.dev_home.ch_complete()
	m._refresh_up()
	await process_frame
	await tap(by_fk(m.up_box, "prestige"))
	check(m.pr_pop != null and PR.stars(4) == 3, "Prestige asks first")
	m._go_back()
	await process_frame
	check(m.pr_pop == null and PR.stars(4) == 3 and m.cur == "up", "Back cancels it")
	await tap(by_fk(m.up_box, "prestige"))
	var yes: Button = null
	for b in m.pr_pop.find_children("*", "Button", true, false):
		yes = b
	for i in 3:
		await process_frame
	await tap(yes)
	check(PR.stars(4) == 4 and PR.progress(4)[0] == 0 and m.pr_pop == null, "confirming gives the star")
	# menu Dev
	var h = m.dev_home
	m._show("dev")
	h.restore()
	var b0 := var_to_str(SV.d)
	h.prestige(1)
	check(PR.stars(4) == 5 and PR.stars(7) == 0, "Dev: +1 star")
	h.prestige(10)
	check(PR.stars(4) == 10, "Dev: max")
	h.prestige(-10)
	check(PR.stars(4) == 0, "Dev: reset")
	h.upgrades(99)
	var c0: String = PR.challenge(4)["id"]
	h.ch_swap()
	check(String(PR.challenge(4)["id"]) != c0, "Dev: free swap")
	h.ch_complete()
	check(PR.can_prestige(4), "Dev: complete challenge")
	h.restore()
	check(var_to_str(SV.d) == b0, "Dev: Undo all covers prestige")
	await drop(m)

func resume_game():
	SNAP.arm(SNAP.peek())
	var g = MAIN.new()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	return g

const CO = preload("res://scripts/codes.gd")

func t_codes() -> void:
	SV.d = SV.default_data()
	SV.d["selected"] = 4
	SV.add_owned(4)
	SV.add_owned(7)
	SV.run_dex = 4
	SV.run_mode = "normal"
	# menu Dev en la pausa
	var g = await new_game()
	g.pause_ui.open()
	g.pause_ui.set_tab(2)
	check(not g.pause_ui.tab_btns[2].visible and not g.pause_ui.dev.visible, "no Dev tab without the code")
	CO.enter(CO.DEV_CODE)
	g.pause_ui.open()
	g.pause_ui.set_tab(2)
	check(g.pause_ui.tab_btns[2].visible and g.pause_ui.dev.visible, "Dev tab with the code")
	await drop(g)
	CO.set_dev(false)
	check(not CO.dev_on(), "the Dev menu can be hidden again")
	# descubrir
	check(CO.LIST.size() == 13 and CO.check().is_empty(), "a new player has found none of the 13 codes")
	check(CO.enter("missingno") == "" and not CO.used("missingno"), "a code does nothing before it is discovered")
	var st: Dictionary = SV.d["stats"]
	var reach := {
		"kanto": func(ok): _own_upto(150 if ok else 149),
		"all": func(ok): _own_all(ok),
		"masters": func(ok): _masters(10 if ok else 9),
		"stars": func(ok): PR.set_stars(4, 10 if ok else 9),
		"hours": func(ok): st["total_time"] = 25 * 3600 - (0 if ok else 1),
		"level": func(ok): st["best_level"] = 60 if ok else 59,
		"daily": func(ok): st["dailyPlays"] = 50 if ok else 49,
		"runs": func(ok): st["runs"] = 151 if ok else 150,
		"kills": func(ok): st["kills"] = 250000 if ok else 249999,
		"bosses": func(ok): st["bosses"] = 750 if ok else 749,
		"judgeTime": func(ok): st["judgeTime"] = 180 if ok else 179,
		"arceus": func(ok): st["arceus"] = 1 if ok else 0,
		"tk_water": func(ok): st["tk_water"] = 10000 if ok else 9999,
	}
	var bad := ""
	for c in CO.LIST:
		reach[c["need"]].call(false)
		CO.check()
		var early: bool = CO.found(c["code"])
		reach[c["need"]].call(true)
		if early or not CO.check().has(c["code"]):
			bad += " " + String(c["code"])
	SV.d["mastery"] = {}
	check(bad == "", "every milestone reveals its code, one short does not" + bad)
	# canjear
	SV.d["eggs"] = []
	SV.d["inventory"] = {}
	bad = ""
	for c in CO.LIST:
		var g0: Dictionary = c["gift"]
		var w0 := [int(SV.d["coins"]), int(SV.d["tickets"]), int(SV.d.get("tickets10", 0)), int(SV.d.get("gold_coins", 0))]
		var r: String = CO.enter(" " + String(c["code"]).to_upper() + "!")
		var w1 := [int(SV.d["coins"]) - w0[0], int(SV.d["tickets"]) - w0[1], int(SV.d.get("tickets10", 0)) - w0[2], int(SV.d.get("gold_coins", 0)) - w0[3]]
		if r != "ok" or w1 != [int(g0.get("coins", 0)), int(g0.get("t1", 0)), int(g0.get("t10", 0)), int(g0.get("gold", 0))]:
			bad += " " + String(c["code"])
		if g0.has("shiny") and not bool(SV.d["owned"][str(int(g0["shiny"]))]["shiny"]):
			bad += " shiny:" + String(c["code"])
		var coins: int = int(SV.d["coins"])
		if CO.enter(c["code"]) != "again" or int(SV.d["coins"]) != coins or CO.reward_text(c).contains("%"):
			bad += " twice:" + String(c["code"])
	check(bad == "", "every code pays out exactly once" + bad)
	check(CO.owned_of("ab").size() == 6 and CO.owned_of("nat").size() == 5 and SV.has_trail("lava") and SV.d["inventory"].size() > 5, "6 abilities, 5 natures, trails and items")
	check(SV.eggs().size() == SV.EGG_MAX and int(SV.d["codes"]["eggs"]) == 3, "eggs: 6 in the bag, 3 wait for room")
	SV.d["eggs"] = []
	CO.check()
	check(SV.eggs().size() == 3 and SV.eggs().all(func(e): return bool(e["shiny"]) or not bool(SV.smeta[str(int(e["dex"]))].get("sh", 0))), "the rest arrive later, all shiny")
	# naturalezas y habilidades
	PR.set_stars(4, 0)
	var p0: Dictionary = SV.perks()
	CO.equip("nat", 4, "adamant")
	var p1: Dictionary = SV.perks()
	check(is_equal_approx(p1["atk"], p0["atk"] * 1.15) and is_equal_approx(p1["spd"], p0["spd"] * 0.95), "nature: Adamant changes damage and speed")
	for id in CO.NATURES:
		CO.equip("nat", 4, id)
		if var_to_str(SV.perks()) == var_to_str(p0):
			bad += " " + String(id)
	check(bad == "", "every nature has an effect" + bad)
	SV.run_dex = 7
	check(var_to_str(SV.perks()) == var_to_str(p0), "only on the Pokemon that has it")
	SV.run_dex = 4
	var own: String = CO.PR.L.t("x") + MAIN.AB.of(4)
	CO.equip("ab", 4, "creator")
	check(MAIN.AB.of(4) == "creator" and MAIN.AB.of(7) != "creator" and not own.contains("creator"), "secret ability replaces its own")
	SV.run_mode = "weekly"
	check(MAIN.AB.of(4) != "creator" and is_equal_approx(SV.perks()["atk"], 1.0), "neither counts in the weekly challenge")
	SV.run_mode = "normal"
	CO.set_fx("snorlaxdiet", true)
	check(CO.fx_on("giant") and not CO.fx_on("tiny"), "tiny and huge exclude each other")
	g = await new_game()
	var red: float = g._reduction()
	check(red >= 0.2 and g._regen() >= g.player.max_hp * 0.01, "the ability works in a run")
	var rad: float = g.player.radius
	g._egg_look()
	check(is_equal_approx(g.player.scale.x, 1.8) and g.player.radius == rad and g.player.sprite.self_modulate != Color.WHITE, "effects only change the looks")
	g._spawn_one(0.0, true)
	g._damage_enemy(g.enemies[-1], 1e9)
	check(root.get_node_or_null("CodeFilter") != null, "screen filter is on")
	await drop(g)
	for c in CO.LIST:
		CO.set_fx(c["code"], false)
	CO.apply_filter(root)
	await process_frame
	await process_frame
	check(root.get_node_or_null("CodeFilter") == null, "and off")
	CO.equip("ab", 4, "bottomless")
	g = await new_game()
	check(is_equal_approx(g._reduction(), red - 0.35), "Bottomless Stomach: more damage taken")
	await drop(g)
	SV.save()
	SV.loaded = false
	SV.ensure()
	check(CO.equipped("ab", 4) == "bottomless" and CO.used("godslayer"), "everything is on disk")
	# pantallas
	var m = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	for i in 10:
		await process_frame
	m._show("codes")
	for i in 3:
		await process_frame
	m.codes_ui.edit.text = "nope"
	await tap(m.codes_ui.ok_btn)
	check(m.cur == "codes" and m.codes_ui.note.text == "Nothing happens…", "a wrong code says so")
	m.dex_sel = 4
	m._show("dex")
	for i in 3:
		await process_frame
	var ob: OptionButton = m.dex_detail.find_child("Pick_ab", true, false)
	check(ob != null and ob.item_count == 7 and ob.selected > 0, "the Pokemon page offers the secret abilities")
	ob.item_selected.emit(0)
	check(CO.equipped("ab", 4) == "", "and can go back to its own")
	await drop(m)

func _own_upto(n: int) -> void:
	SV.d["owned"] = {}
	for dx in range(1, n + 1):
		SV.add_owned(dx)

func _own_all(all: bool) -> void:
	SV.d["owned"] = {}
	for p in SV.dex_list:
		SV.add_owned(int(p["dex"]))
	if not all:
		SV.d["owned"].erase(str(int(SV.dex_list[-1]["dex"])))

func _masters(n: int) -> void:
	SV.d["mastery"] = {}
	for dx in range(1, n + 1):
		SV.d["mastery"][str(dx)] = {"pts": 100000}

func t_now() -> void:
	const SI = preload("res://scripts/stat_info.gd")
	SV.run_dex = 4
	var g = await new_game()
	g.set_process(false)
	# cada carta anuncia lo que de verdad pasa al elegirla, y mirarla no cambia nada
	var bad := ""
	for sid in SI.OF_STAT:
		var c := {"cat": "stat", "id": sid, "key": "", "title": "", "desc": "", "tag": "", "color": Color.WHITE}
		var before: String = var_to_str(SI.nums(g))
		var said: Array = SI.card(g, c)
		if var_to_str(SI.nums(g)) != before or said.size() != 1:
			bad += " peek:" + String(sid)
		g.cards.show_cards([c], "")
		g.choosing = true
		g._on_card_chosen(0)
		var k: String = SI.OF_STAT[sid]
		var after: String = SI.now(g, k)
		if int(said[0]["good"]) != 0 and not said[0]["t"].contains(".") and not said[0]["t"].ends_with(after):
			bad += " %s: %s, really %s" % [sid, said[0]["t"], after]
	check(bad == "", "stat cards announce the real new value" + bad)
	check(SI.card(g, {"cat": "stat", "id": "heal"}).is_empty(), "nothing on the healing card")
	await drop(g)
	g = await new_game()
	g.set_process(false)
	g.perks["def"] = 0.24
	g.perks["atk"] = 1.0
	g.base_atk = g.player.atk
	g.ab_fx = {}
	check(SI.card(g, {"cat": "stat", "id": "def"})[0]["t"] == "Defense 24% → 30%", "Defense 24% → 30%")
	check(SI.card(g, {"cat": "stat", "id": "atk"})[0]["t"] == "Damage 100% → 110%", "Damage 100% → 110%")
	var cd: Dictionary = SI.card(g, {"cat": "stat", "id": "cd"})[0]
	check(int(cd["good"]) == 1, "less cooldown counts as better")
	bad = ""
	for it in MAIN.TD.ITEMS:
		var before: String = var_to_str(SI.nums(g))
		var said: Array = SI.card(g, {"cat": "itemtake", "id": it["id"]})
		if var_to_str(SI.nums(g)) != before or g.item != "":
			bad += " " + String(it["id"])
		if ["choiceband", "quickclaw", "luckyegg", "assaultvest", "scopelens", "bigorb", "amuletcoin", "leftovers", "choicescarf"].has(it["id"]) and said.size() != 1:
			bad += " silent:" + String(it["id"])
	check(bad == "", "items: value shown, nothing changed by looking" + bad)
	bad = ""
	for r in MAIN.TOWER_RISKS + MAIN.TOWER_LEGENDS:
		var before: String = var_to_str(SI.nums(g))
		var said: Array = SI.card(g, {"cat": "trisk", "id": r["id"]})
		if var_to_str(SI.nums(g)) != before or not g.tw_risk.is_empty():
			bad += " " + String(r["id"])
		for k in {"atk": 1, "cd": 1, "taken": 1, "def": 1, "maxhp": 1}:
			if r["fx"].has(k) and said.is_empty():
				bad += " silent:" + String(r["id"])
	check(bad == "", "Tower pacts too" + bad)
	var gl: Array = SI.card(g, {"cat": "trisk", "id": "glass"})
	check(gl.size() == 2 and int(gl[0]["good"]) == -1 and int(gl[1]["good"]) == 1, "a pact shows the price as well as the gain")
	bad = ""
	for id in g.kec.ITEMS:
		var before: String = var_to_str([SI.nums(g), g.kec.kc])
		SI.shop(g, id)
		if var_to_str([SI.nums(g), g.kec.kc]) != before:
			bad += " " + String(id)
	check(bad == "" and SI.shop(g, "infinity").size() == 1 and SI.shop(g, "shellplate").size() == 1, "Kecleon's shop" + bad)
	check(g.kec.ITEMS.keys().all(func(id): return g.kec.KIND_COL.has(g.kec.KIND.get(id, ""))), "every shop item has a colour, so the shop can draw it")
	# movimientos: +45% dos veces no es +90%
	bad = ""
	for id in MAIN.MD.MOVES:
		if not MAIN.MD.LADDERS.has(String(MAIN.MD.MOVES[id]["kind"])):
			continue
		g.player.moves = [g._new_move(id, 1)]
		while int(g.player.moves[0]["lvl"]) < g._max_lvl(g.player.moves[0]):
			var mv: Dictionary = g.player.moves[0]
			var before: String = var_to_str(mv)
			var said: Array = SI.card(g, {"cat": "up", "id": id})
			if var_to_str(mv) != before:
				bad += " " + String(id)
			var txt: String = MAIN.MD.LADDERS[mv["kind"]][int(mv["lvl"]) - 1]["t"]
			if txt.contains("% daño") and mv.has("dmg") and said.is_empty():
				bad += " silent:" + String(id)
			g._level_up_move(mv)
		if MAIN.MD.EVO.has(id):
			SI.card(g, {"cat": "evo", "id": id})
			if bool(g.player.moves[0]["evolved"]):
				bad += " evolved:" + String(id)
	check(bad == "", "every move upgrade" + bad)
	g._evolve(g.player.moves[0])
	check(bool(g.player.moves[0]["evolved"]) or not MAIN.MD.EVO.has(g.player.moves[0]["id"]), "evolving still works")
	g.player.buffs["atk"] = {"n": 2, "amount": 0.15, "t": 5.0, "ts": [5.0, 5.0]}
	check(g._buff_text().contains("+30%"), "active boosts show their percentage")
	var sum: Array = g.pause_summary()["all"]
	check(sum.any(func(s): return s[0] == "Defense" and s[1] == "24%"), "pause: defense")
	await drop(g)
	# mejoras permanentes: el texto coincide con lo que se aplica
	check(SI.upgrade("atk", 3, 10) == "Now: +12% → +16%" and SI.upgrade("cd", 8, 8) == "Now: -24%" and SI.upgrade("moves", 0, 1) == "", "permanent upgrades")
	SV.d["codes"] = {}
	SV.run_mode = "normal"
	PR.set_stars(4, 0)
	bad = ""
	for id in SI.UP_PER:
		SV.d["pup"]["4"] = {}
		var p0: float = float(SV.perks()[id])
		SV.d["pup"]["4"] = {id: 2}
		var got: float = float(SV.perks()[id]) - p0
		var want: float = 2.0 * float(SI.UP_PER[id][0]) * (0.01 if String(SI.UP_PER[id][1]).contains("%%") else 1.0)
		if not is_equal_approx(got, want):
			bad += " %s %s %s" % [id, got, want]
	check(bad == "", "and they match what a run applies" + bad)

# n tandas de 100 con la coleccion que toque; devuelve cuentas
func _many(mach: int, sets: int, own: Callable, use: String = "t1") -> Dictionary:
	var out := {"n": 0, "leg": 0, "shiny": 0, "new": 0, "bad": 0}
	for i in sets:
		SV.d["owned"] = {}
		own.call()
		SV.d["pity"] = {}
		SV.d["tickets"] = 1000
		SV.d["tickets10"] = 100
		for r in SV.pull(mach, 100, use):
			out["n"] += 1
			out["leg"] += 1 if int(r["rarity"]) == 5 else 0
			out["shiny"] += 1 if bool(r["shiny"]) else 0
			out["new"] += 1 if bool(r["new"]) and not bool(r["shiny"]) else 0
	return out

func _own_half() -> void:
	for i in range(0, SV.dex_list.size(), 2):
		SV.add_owned(int(SV.dex_list[i]["dex"]))

func t_machines() -> void:
	SV.d = SV.default_data()
	SV.d["selected"] = 4
	SV.add_owned(4)
	seed(7)
	check(SV.region_pool(SV.M_WORLD).size() == SV.smeta.keys().filter(func(k): return SV.dex_by.has(int(k)) and SV.dex_list.has(SV.dex_by[int(k)])).size() and SV.region_pool(SV.M_WORLD).size() > 1000, "World holds every available Pokemon (%d)" % SV.region_pool(SV.M_WORLD).size())
	check(SV.region_pool(SV.M_SHINY).all(func(p): return bool(SV.smeta[str(int(p["dex"]))]["sh"])), "Shiny only holds Pokemon with a shiny look")
	check(SV.region_pool(SV.M_TYPE).all(func(p): return p["types"].has(SV.day_type())) and SV.DAY_TYPES.size() == 18 and MAIN.MD.TYPE_NAME.has(SV.day_type()), "Daily type only holds today's type (%s)" % SV.day_type())
	for m in SV.MACHINES:
		var sum := 0.0
		for x in SV.pull_rates(m):
			sum += float(x)
		check(is_equal_approx(sum, 100.0), "machine %d: odds add up to 100" % m)
	# precio exacto y nada a credito
	var bad := ""
	for m in SV.MACHINES:
		var c: int = SV.pull_cost(m)
		for q in [[1, "t1", "tickets", c], [10, "t1", "tickets", 10 * c], [10, "t10", "tickets10", c], [100, "t1", "tickets", 100 * c], [100, "t10", "tickets10", 10 * c]]:
			SV.d["tickets"] = 0
			SV.d["tickets10"] = 0
			SV.d[q[2]] = int(q[3]) - 1
			var refused: bool = SV.pull(m, q[0], q[1]).is_empty() and int(SV.d[q[2]]) == int(q[3]) - 1
			SV.d[q[2]] = q[3]
			var got: Array = SV.pull(m, q[0], q[1])
			if not refused or got.size() != int(q[0]) or int(SV.d[q[2]]) != 0:
				bad += " %d:%s" % [m, q]
			var pool_ok := {}
			for p in SV.region_pool(m):
				pool_ok[int(p["dex"])] = true
			if not got.all(func(r): return pool_ok.has(int(r["dex"]))):
				bad += " pool %d" % m
	check(bad == "", "every pull costs exactly what the button says" + bad)
	# probabilidades reales
	var half := func(): _own_half()
	var w: Dictionary = _many(SV.M_WORLD, 20, half)
	var l: Dictionary = _many(SV.M_LEGEND, 20, half)
	var s: Dictionary = _many(SV.M_SHINY, 20, half)
	var nw: Dictionary = _many(SV.M_NEW, 20, half)
	print("world ", w, " legend ", l, " shiny ", s, " new ", nw)
	check(l["leg"] > w["leg"] * 1.8 and l["leg"] > 100 and l["leg"] < 230, "Legend gives far more legendaries")
	check(l["leg"] > nw["leg"] * 1.8 and l["leg"] > s["leg"] * 1.8, "and more than any other machine")
	check(s["shiny"] > 80 and s["shiny"] < 170 and w["shiny"] < 45, "Shiny gives far more shinies")
	check(nw["new"] > nw["n"] * 0.68 and nw["new"] > w["new"] * 1.2, "Newcomer gives far more new Pokemon")
	SV.d["pity"] = {str(SV.M_LEGEND): 44}
	SV.d["tickets"] = 2
	check(int(SV.pull(SV.M_LEGEND, 1, "t1")[0]["rarity"]) == 5 and int(SV.d["pity"][str(SV.M_LEGEND)]) == 0, "Legend: a legendary after 45 pulls at the latest")
	SV.d["tickets"] = 100
	SV.d["pity"] = {}
	SV.pull(2, 100, "t1")
	check(int(SV.d["tickets"]) == 0 and not SV.d["pity"].has("10"), "region machines cost the same as before")
	SV.d["owned"] = {}
	_own_all(true)
	check(is_equal_approx(SV.shiny_rate(SV.M_SHINY), 0.10) and is_equal_approx(SV.shiny_rate(1), 0.05), "a full collection raises the shiny odds")
	SV.d["tickets"] = 400
	check(SV.pull(SV.M_NEW, 100, "t1").size() == 100, "Newcomer still works with everything owned")
	var t0: int = Time.get_ticks_msec()
	SV.d["owned"] = {}
	SV.d["tickets"] = 100
	SV.pull(SV.M_WORLD, 100, "t1")
	var ms: int = Time.get_ticks_msec() - t0
	check(ms < 1500, "x100 on World takes %d ms" % ms)
	# pagina
	SV.d["tickets"] = 30
	SV.d["tickets10"] = 2
	var m = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	for i in 10:
		await process_frame
	m._show("gacha")
	for i in 3:
		await process_frame
	for id in SV.MACHINES:
		var b: Button = m.gacha_box.find_child("Machine%d" % id, true, false)
		b.pressed.emit()
		for i in 3:
			await process_frame
		check(m.gacha_region == id and m.tab_sel.name == "Machine%d" % id, "machine %d opens" % id)
	m.gacha_region = SV.M_LEGEND
	m._refresh_gacha()
	SV.d["tickets"] = 30
	m._do_pull(10, "t1")
	check(int(SV.d["tickets"]) == 10, "pulling from the page charges 20 tickets")
	m._do_pull(10, "t1")
	check(int(SV.d["tickets"]) == 10, "and refuses when there are too few")
	m.slots_ui.running = false
	await drop(m)

# Une con cartas de verdad: elige la tarjeta de a y luego la de b
func bond(g, a: String, b: String) -> bool:
	g.bonds += 1
	g._offer_bond()
	for id in [a, b]:
		var ix := -1
		for i in g.cards.items.size():
			if String(g.cards.items[i]["id"]) == id:
				ix = i
		if not g.cards.open or ix < 0:
			g.cards.hide_cards()
			g.choosing = false
			g.bonds = 0
			g.bond_first = ""
			return false
		g._on_card_chosen(ix)
	return true

func t_bond() -> void:
	var g = await new_game("tower")
	g.set_process(false)
	var ids: Array = []
	g.player.moves = []
	g.bond_pairs = []
	for id in ["ember", "water-gun", "vine-whip", "thunder-shock", "gust", "bubble", "scratch", "tackle", "quick-attack", "razor-leaf"]:
		if MAIN.MD.MOVES.has(id) and ids.size() < 6:
			ids.append(id)
			g.player.moves.append(g._new_move(id, 1))
	check(g.player.moves.size() == 6, "six moves to play with")
	check(bond(g, ids[0], ids[1]) and g._slot_list().size() == 5, "first bond: a pair")
	check(bond(g, ids[0], ids[2]) and g.bond_pairs.size() == 1 and g.bond_pairs[0].size() == 3, "second bond adds a third move")
	check(bond(g, ids[3], ids[0]) and g.bond_pairs[0].size() == 4 and g._slot_list().size() == 3, "third bond: 4 moves in one slot, 3 slots left")
	check(g._active_group().size() == 4 and g.bonds == 0, "all four are active and the bond is spent")
	check(not bond(g, ids[4], ids[0]) and not bond(g, ids[0], ids[4]), "a fifth move is not offered")
	check(bond(g, ids[4], ids[5]) and g.bond_pairs.size() == 2 and g._bond_options().is_empty(), "the other two pair up, then nothing is left to bond")
	var fired := {}
	g.set_process(true)
	g._spawn_one(0.0, false)
	g.player.slot = 0
	for i in g._slot_list().size():
		if g._slot_list()[i].size() == 4:
			g.player.slot = i
	for m in g._active_group():
		m["t"] = 0.0
	for i in 90:
		await process_frame
		for m in g._active_group():
			if float(m["t"]) > 0.0:
				fired[String(m["id"])] = 1
	check(fired.size() == 4, "all four fire")
	check(g._forget_slot(g.player.slot).size() == 4 and g.bond_pairs.size() == 1, "forgetting the slot forgets the whole bond")
	await drop(g)
	# 2 + 2, y fusion dentro de un vinculo de 4
	g = await new_game()
	g.set_process(false)
	g.player.moves = []
	g.bond_pairs = []
	var ra: String = MAIN.FUS.R[0][2]
	var rb: String = MAIN.FUS.R[0][3]
	var o: Array = ids.filter(func(x): return x != ra and x != rb).slice(0, 2)
	for id in [o[0], ra, o[1], rb]:
		g.player.moves.append(g._new_move(id, 1))
	check(bond(g, o[0], ra) and bond(g, o[1], rb) and g.bond_pairs.size() == 2, "two pairs")
	check(bond(g, o[0], o[1]) and g.bond_pairs.size() == 1 and g.bond_pairs[0].size() == 4 and g._slot_list().size() == 1, "two pairs join into one of four")
	var snap: Dictionary = str_to_var(var_to_str({"p": g.bond_pairs}))
	check(g._slot_list_of(g.player.moves, snap["p"])[0].size() == 4, "a saved bond of four loads again")
	check(not g._fuse_ready(), "no fusion before two are maxed")
	for m in g.player.moves:
		m["evolved"] = true
		m["lvl"] = g._max_lvl(m)
	g._do_fuse()
	var gr: Array = g._active_group()
	check(gr.size() == 3 and g.bond_pairs[0].size() == 3 and gr.any(func(m): return m.has("parts")), "two fuse and stay bonded with the other two")
	check(gr.any(func(m): return String(m.get("recipe", "")) == String(MAIN.FUS.R[0][0])), "the pair that has a recipe is the one that fuses")
	check(g._bond_weight(gr) == 4, "a fusion counts as two moves")
	g.player.moves.append(g._new_move(ids[4] if not [ra, rb].has(ids[4]) and not o.has(ids[4]) else ids[5], 1))
	check(g._bond_options().is_empty(), "so the bond stays full")
	g.set_process(true)
	for i in 60:
		await process_frame
	check(not g._fuse_ready(), "only one fusion per run")
	await drop(g)

func by_fk(n: Node, key: String) -> Button:
	for b in n.find_children("*", "Button", true, false):
		if b.get_meta("fk", "") == key and not b.is_queued_for_deletion():
			return b
	return null
