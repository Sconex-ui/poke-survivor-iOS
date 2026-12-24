extends RefCounted
# Sigue el reto de prestigio durante una partida normal. main.gd avisa de lo que pasa; aqui solo se cuenta.
# Fallar no cuesta nada: la partida sigue y se puede volver a intentar en la siguiente.

const SV = preload("res://scripts/save_data.gd")
const PR = preload("res://scripts/prestige.gd")
const SPREE_T := 30.0
const STOP_GRACE := 0.35     # pararse menos que esto (un cambio de direccion) no rompe "Inquieto"

var dex := 0
var id := ""
var star := 0
var goal := 0
var t := 0.0
var n := 0.0            # lo conseguido (segundos o cantidad)
var best := 0.0
var state := ""         # "" = sin reto | "on" | "done" | "fail"
var type := ""
var still := 0.0
var times: Array = []   # Racha: instantes de los ultimos derrotados
var flash := 0.0        # segundos desde que se completo o fallo


func start(d: int, cast: Array) -> void:
	dex = d
	var ch: Dictionary = PR.challenge(d)
	if ch.is_empty() or bool(ch.get("done", false)):
		return
	id = String(ch["id"])
	star = PR.stars(d) + 1
	goal = PR.goal(id, star)
	state = "on"
	if id == "type":
		type = _common_type(cast)


# Uno al azar de los cuatro tipos que mas salen en el reparto de esta partida
func _common_type(cast: Array) -> String:
	var cnt := {}
	for tier in cast:
		for e in (tier as Dictionary).get("list", []):
			for ty in SV.dex_by.get(int(e["dex"]) if e is Dictionary else int(e), {}).get("types", []):
				cnt[String(ty)] = int(cnt.get(String(ty), 0)) + 1
	var ks: Array = cnt.keys()
	if ks.is_empty():
		return "normal"
	ks.sort_custom(func(a, b): return int(cnt[a]) > int(cnt[b]))
	return String(ks[randi() % mini(4, ks.size())])


func kind() -> String:
	return String(PR.def_of(id).get("kind", ""))


func _put(v: float) -> void:
	n = v
	best = maxf(best, v)
	if state == "on" and best >= float(goal):
		_win()


func _win() -> void:
	state = "done"
	flash = 0.0
	PR.complete(dex)


func _fail() -> void:
	if state == "on":
		state = "fail"
		flash = 0.0


func tick(dt: float, m) -> void:
	if state != "on":
		flash += dt
		return
	t += dt
	match id:
		"minimal":
			if m.player.moves.size() > 2:
				_fail()
		"healthy":
			if m.player.hp < m.player.max_hp * 0.3:
				_fail()
		"untouched":
			_put(n + dt)
		"restless":
			still = 0.0 if m.player_vel.length() > 15.0 else still + dt
			_put(0.0 if still > STOP_GRACE else n + dt)
		"spree":
			while not times.is_empty() and t - float(times[0]) > SPREE_T:
				times.pop_front()
			n = float(times.size())
		"level":
			_put(float(m.player.level))
		"speed":
			if t >= float(goal):
				_fail()
	if state == "on" and kind() == "rule":
		_put(t)


# ev: kill, crit, chest, boss, rift, evolve, dash, slot, reroll, power, hurt
func event(ev: String, arg: Variant = null) -> void:
	if state != "on":
		return
	match ev:
		"kill":
			if id == "kills":
				_put(n + 1.0)
			elif id == "type" and (arg as Array).has(type):
				_put(n + 1.0)
			elif id == "spree":
				times.append(t)
				_put(float(times.size()))
			elif id == "speed":
				n += 1.0
				if n >= float(PR.def_of(id)["goal"]):
					_win()
		"crit":
			if id == "crits":
				_put(n + 1.0)
		"chest":
			if id == "chests":
				_put(n + 1.0)
		"boss":
			if id == "bosses":
				_put(n + 1.0)
		"rift":
			if id == "rifts":
				_put(n + 1.0)
		"evolve":
			if id == "evolves":
				_put(n + 1.0)
		"dash":
			if id == "nodash":
				_fail()
		"slot":
			if id == "loyal":
				_fail()
		"reroll":
			if id == "noreroll":
				_fail()
		"power":
			if id == "raw":
				_fail()
		"hurt":
			if id == "untouched":
				n = 0.0


func needs_other_card(m) -> bool:
	return state == "on" and id == "minimal" and m.player.moves.size() >= 2


# --- Continuar partida ---
func save() -> Dictionary:
	return {"dex": dex, "id": id, "star": star, "t": t, "n": n, "best": best, "state": state, "type": type, "still": still, "times": times.duplicate()}


func load_from(s: Dictionary) -> void:
	var now: Dictionary = PR.challenge(dex)
	# si desde entonces se cambio el reto, se completo o se gano la estrella, esta partida ya no cuenta
	if s.is_empty() or String(s["state"]) == "" or now.is_empty() or String(now["id"]) != String(s["id"]) or PR.stars(dex) + 1 != int(s["star"]):
		state = ""
		return
	for k in ["id", "star", "t", "n", "best", "state", "type", "still", "times"]:
		set(k, s[k])
	goal = PR.goal(id, star)
	if bool(now.get("done", false)):
		state = "done"
	flash = 99.0


# Para el marcador: {title, text, k, state}
func hud() -> Dictionary:
	if state == "" or (state != "on" and flash > 6.0):
		return {}
	var c: Dictionary = PR.def_of(id)
	var ti: String = PR.title(id)
	if type != "":
		var TD = load("res://scripts/moves_data.gd")
		ti += " · " + PR.L.t(String(TD.TYPE_NAME.get(type, type)))
	if state == "done":
		return {"title": ti, "text": PR.tx("¡Completado!", "Complete!"), "k": 1.0, "state": state}
	if state == "fail":
		return {"title": ti, "text": PR.tx("Fallado", "Failed"), "k": 0.0, "state": state}
	if id == "speed":
		return {"title": ti, "text": "%d / %d · %s" % [int(n), int(c["goal"]), PR.clock(maxi(0, ceili(float(goal) - t)))], "k": n / float(c["goal"]), "state": state}
	var a: String = PR.clock(int(n)) if PR.is_time(c) else PR.num(int(n))
	var b: String = PR.clock(goal) if PR.is_time(c) else PR.num(goal)
	return {"title": ti, "text": "%s / %s" % [a, b], "k": n / float(goal), "state": state}
