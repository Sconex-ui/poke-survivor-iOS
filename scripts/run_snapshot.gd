extends RefCounted
# Continuar partida: guarda una foto de la partida en curso para poder seguir si el sistema cierra la app.
# Se guarda: Pokemon (y su evolucion), nivel, movimientos, vinculos, objetos, estadisticas, botin, tiempo, reparto, jefes vivos y aliados.
# No se guarda: los enemigos normales, los proyectiles ni lo que hay en el suelo.
# Dentro de una grieta, una cueva o la arena de un jefe (y durante un poder) no se hace foto: se conserva la ultima de antes de entrar.

const SV = preload("res://scripts/save_data.gd")
const VERSION := 1
const PATH := "user://run.save"
const TMP := "user://run.save.tmp"
const EVERY := 15.0
const MIN_TIME := 5.0
# Los retos y el semanal quedan fuera: cuentan medidas de la partida entera (y el semanal es de un solo intento).
const MODES := ["normal", "type", "daily", "rush", "tower", "rifts", "team", "coop"]

static var resume_data: Dictionary = {}   # foto elegida en el menu: main.gd la consume al arrancar

const MAIN_KEYS := ["mode", "diff", "mods", "run_time", "held_t", "kills", "coins", "tickets", "tickets10", "gcoins_run", "gold_gcoins_run", "hw_candy_run", "hw_gengar_done",
	"stat_lv", "item", "item2", "item3", "item4", "item_bag", "run_item_block", "chests_no_item", "rerolls", "revives", "bans", "banned", "balls", "ball_last",
	"bonds", "bond_pairs", "bond_first", "fused_once", "fused_away", "fuse_asked", "base_spd", "base_atk", "reap_kills", "rc_bonus", "nh_last", "nh_max",
	"pevo_done", "pevo_dex", "ab_fx", "selected_power", "selected_form", "selected_tera", "power_pending", "z_type", "z_used", "z_cd", "dyn_used", "dyn_cd", "run_dens",
	"pending_levels", "pending_items", "world_seed", "biome_off", "cast_run", "boss_run", "boss_idx", "dir_done", "dir_gap", "dir_map", "dir_warned", "dir_log", "late_warned",
	"mini_last", "mini_chk", "surge_t", "next_event_t", "last_event", "thief_t", "thief_cycle", "wl_t", "wl_cd", "rift_check", "rift_miss", "wx_check",
	"adapt_k", "adapt_taken", "adapt_next", "adapt_adj", "adapt_prev_hp", "run_eter", "run_notes", "run_bosses", "run_chests", "run_rifts", "run_dmg", "run_kills_by", "run_pdex_s", "run_pdex_k",
	"sash_t", "sitrus_t", "ab_first_t", "ab_sturdy_t", "wp_t", "legend_msg_t",
	"rush_i", "rush_rest", "tw_floor", "tw_t", "tw_init", "tw_shield", "tw_risk", "tw_surge", "tw_clears", "tw_log", "tw_final", "team", "team_cur", "team_bonus"]
const PLAYER_KEYS := ["hp", "max_hp", "spd", "atk", "types", "level", "xp", "xp_next", "moves", "slot"]
const SUBS := ["runx", "kec", "munch", "mew", "sec", "meteor", "inv", "cave", "alpha", "rescue", "poi"]
const SUB_SKIP := ["m", "log", "last_slot", "light_was", "all_picks", "page_title", "selecting_power_form", "active", "offers", "variant", "drum_times"]


# Solo datos simples (numeros, textos, listas...). Devuelve false si dentro hay un nodo o cualquier objeto.
static func _plain(v: Variant) -> bool:
	match typeof(v):
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return false
		TYPE_ARRAY:
			for x in v:
				if not _plain(x):
					return false
		TYPE_DICTIONARY:
			for k in v:
				if not _plain(k) or not _plain(v[k]):
					return false
	return true


# Los movimientos llevan a veces referencias a nodos (orbes en giro): se quitan y el juego las vuelve a crear.
static func _clean(v: Variant) -> Variant:
	match typeof(v):
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return null
		TYPE_ARRAY:
			var a: Array = []
			for x in v:
				if typeof(x) != TYPE_OBJECT:
					a.append(_clean(x))
			return a
		TYPE_DICTIONARY:
			var o := {}
			for k in v:
				if typeof(v[k]) != TYPE_OBJECT:
					o[k] = _clean(v[k])
			return o
	return v


static func can_capture(m) -> bool:
	if m == null or m.player == null or m.jd == null or not MODES.has(m.mode) or m.run_saved or m.player.dead or m.timeup or m.down:
		return false
	if m.run_time < MIN_TIME or m.arena != null or m.arena_down or m.jd.active() or m.z_state != "" or m._dyn_on() or m.shop_open or m.tw_phase != 0:
		return false
	# con cartas en pantalla solo vale la de subir de nivel: sigue pendiente y se vuelve a ofrecer
	return not m.choosing or (m.pending_levels > 0 and m.cards.extras)


static func capture(m) -> Dictionary:
	var out := {"v": VERSION, "at": int(Time.get_unix_time_from_system()), "run_dex": int(SV.run_dex), "run_type": String(SV.run_type), "run_seed": int(SV.run_seed),
		"team_dex": SV.team_dex.duplicate(), "main": {}, "player": {}, "subs": {}, "jd": {"done": m.jd.done, "broken": m.jd.broken.duplicate(true)}}
	for k in MAIN_KEYS:
		var v: Variant = m.get(k)
		out["main"][k] = _clean(v)
	for k in PLAYER_KEYS:
		out["player"][k] = _clean(m.player.get(k))
	out["player"]["dex"] = int(m.player.dex)
	out["player"]["shiny"] = bool(m.player.shiny)
	out["player"]["pos"] = m.player.position
	for s in SUBS:
		var ob = m.get(s)
		if ob == null:
			continue
		var bag := {}
		for p in ob.get_property_list():
			var pn: String = String(p["name"])
			if (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0 or pn.begins_with("_") or pn.begins_with("ui") or SUB_SKIP.has(pn):
				continue
			var pv: Variant = ob.get(pn)
			if pv != null and _plain(pv):
				bag[pn] = pv.duplicate(true) if pv is Array or pv is Dictionary else pv
		out["subs"][s] = bag
	out["prestige"] = m.prun.save()
	var bosses: Array = []
	for e in m.enemies:
		if is_instance_valid(e) and e.boss and not e.dead and _plain(e.def) and not e.legend:
			bosses.append({"def": e.def.duplicate(true), "hp": e.hp, "max_hp": e.max_hp, "dmg": e.dmg, "spd": e.spd, "xp": e.xp_val,
				"enc": String(e.get_meta("enc", "")), "hw": e.has_meta("hw_gengar"), "tw": 1 if e == m.tw_boss else (2 if e == m.tw_boss2 else 0)})
	out["bosses"] = bosses
	var allies: Array = []
	for lg in [m.legend] + m.allies_extra:
		if is_instance_valid(lg) and not lg.dead:
			allies.append({"dex": int(lg.dex), "alpha": bool(lg.alpha), "hp": lg.hp, "max_hp": lg.max_hp, "dmg": lg.dmg, "type": lg.ltype, "name": lg.lname, "col": lg.col, "scl": lg.scl})
	out["allies"] = allies
	return out


# Guarda si el momento lo permite. Devuelve true si ha escrito una foto nueva.
static func save(m) -> bool:
	if not can_capture(m):
		return false
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(capture(m), false)
	var ok: bool = f.get_error() == OK
	f.close()
	if not ok:
		return false
	return DirAccess.rename_absolute(TMP, PATH) == OK


static func clear() -> void:
	resume_data = {}
	for p in [PATH, TMP]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


# La foto guardada, o {} si no hay, esta danada o ya no vale (otra version, el desafio de otro dia, un Pokemon que ya no existe).
static func peek() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null or f.get_length() < 8:
		return {}
	var v: Variant = f.get_var(false)
	f.close()
	if not (v is Dictionary) or int(v.get("v", 0)) != VERSION:
		return {}
	for k in ["main", "player", "subs", "jd", "bosses", "allies"]:
		if not v.has(k):
			return {}
	SV.ensure()
	if not MODES.has(String(v["main"].get("mode", ""))) or not SV.dex_by.has(int(v["run_dex"])) or not SV.smeta.has(str(int(v["player"]["dex"]))):
		return {}
	if String(v["main"]["mode"]) == "daily" and int(v["run_seed"]) != SV.daily_seed():
		return {}
	return v


# Desde el menu: prepara los datos globales y deja la foto lista para main.gd.
static func arm(snap: Dictionary) -> void:
	SV.run_mode = String(snap["main"]["mode"])
	SV.run_dex = int(snap["run_dex"])
	SV.run_type = String(snap["run_type"])
	SV.run_seed = int(snap["run_seed"])
	SV.team_dex = (snap["team_dex"] as Array).duplicate()
	resume_data = snap


static func take() -> Dictionary:
	var s: Dictionary = resume_data
	resume_data = {}
	return s


# Al final de main._ready(): pisa el estado recien creado con el guardado.
static func restore(m, snap: Dictionary) -> void:
	var mn: Dictionary = snap["main"]
	for k in MAIN_KEYS:
		if mn.has(k):
			m.set(k, mn[k])
	SV.run_dex = int(snap["run_dex"])
	var pd: Dictionary = snap["player"]
	var dx: int = int(pd["dex"])
	if dx != int(m.player.dex) or bool(pd["shiny"]) != bool(m.player.shiny):
		m.player.rebody(dx, m._sm(dx), bool(pd["shiny"]))
	for k in PLAYER_KEYS:
		if pd.has(k):
			m.player.set(k, pd[k])
	if m.mode == "team" and m.team_cur < m.team.size():
		m.team[m.team_cur]["moves"] = m.player.moves
	for s in snap["subs"]:
		var ob = m.get(s)
		if ob == null:
			continue
		var bag: Dictionary = snap["subs"][s]
		for k in bag:
			if k in ob:
				ob.set(k, bag[k])
	m.jd.done = bool(snap["jd"]["done"])
	m.jd.broken = snap["jd"]["broken"]
	if m.mode == "team" and m.team_cur < m.team.size():
		m.player.skin = m.CT.skin(int(m.team[m.team_cur]["dex"]))
		m.trail_id = String(SV.dress(int(m.team[m.team_cur]["dex"])).get("trail", ""))
		m.player.textures.clear()
		m.player.dirty = true
		m.player._apply()
	m.prun.load_from(snap.get("prestige", {}))
	m.hud.poke_name = m.L.t(String(m._dex_by[dx]["name"]))
	_restore_world(m, pd["pos"])
	for b in snap["bosses"]:
		_restore_boss(m, b)
	for a in snap["allies"]:
		_restore_ally(m, a)
	m.player.invuln = 2.5
	m.ret_cd = 3.0   # cuenta atras 3-2-1 antes de que se mueva nada
	m.ret_last = 0


# La posicion es la misma: el mundo se genera a partir de world_seed.
static func _restore_world(m, pos: Vector2) -> void:
	for e in m.enemies:
		if is_instance_valid(e):
			e.queue_free()
	m.enemies.clear()
	for key in m.chunks.keys():
		m._free_chunk(key)
	m.gen_q.clear()
	m.player_chunk = Vector2i(99999, 99999)
	m.player.position = pos
	var b: int = int(m.run_time / (150.0 if m.mode == "rush" else 240.0)) + m.biome_off
	if m.mode == "tower":
		b = m.tw_floor - 1
	elif m.mode == "normal":
		b = m.biome_off + (1 if m.dir_map else 0)
	m.biome_idx = b
	m.ground.set_biome(b, true)
	m._update_world(0.0)
	m.ground.flush_bake()
	if m.partner != null:
		m.partner.position = pos + Vector2(60.0, 20.0)
	for i in range(3):
		if m.mode != "rush" and m.mode != "tower":
			m._spawn_one(randf() * TAU, true)


static func _restore_boss(m, b: Dictionary) -> void:
	var e = m._spawn_boss(b["def"])
	e.max_hp = float(b["max_hp"])
	e.hp = clampf(float(b["hp"]), 1.0, e.max_hp)
	e.dmg = float(b["dmg"])
	e.spd = float(b["spd"])
	e.xp_val = float(b["xp"])
	if String(b["enc"]) != "":
		e.set_meta("enc", String(b["enc"]))
	if bool(b["hw"]):
		e.set_meta("hw_gengar", true)
		e.scale = Vector2(1.8, 1.8)
		e.radius *= 1.8
		e.body_h *= 1.8
	if int(b["tw"]) == 1:
		m.tw_boss = e
		m.tw_boss_t0 = m.run_time
	elif int(b["tw"]) == 2:
		m.tw_boss2 = e


static func _restore_ally(m, a: Dictionary) -> void:
	var dx: int = int(a["dex"])
	if not m._smeta.has(str(dx)):
		return
	var lg = m.Legend.new()
	lg.setup(dx, m._sm(dx), m.flash_shader, float(a["scl"]), false)
	lg.m = m
	lg.alpha = bool(a["alpha"])
	lg.ltype = String(a["type"])
	lg.col = a["col"]
	lg.lname = String(a["name"])
	lg.max_hp = float(a["max_hp"])
	lg.hp = float(a["hp"])
	lg.dmg = float(a["dmg"])
	lg.position = m.player.position + Vector2.from_angle(randf() * TAU) * 60.0
	lg.z_index = 1
	m.world.add_child(lg)
	if is_instance_valid(m.legend):
		m.allies_extra.append(lg)
	else:
		m.legend = lg
