extends RefCounted
# Prestigio: al tener al maximo las 11 mejoras de estadisticas de un Pokemon y completar un reto al azar en una partida normal,
# esas mejoras vuelven a cero a cambio de una estrella con bonus permanentes. Es de cada Pokemon; nunca se pierde.
# Guardado: d["prestige"][dex] = {"stars": n, "last": id del reto anterior, "ch": {"id", "done"}}

const SV = preload("res://scripts/save_data.gd")
const L = preload("res://scripts/lang.gd")

const MAX_STARS := 10
const SWAP_COST := 1000
const STATS := ["hp", "atk", "spd", "cd", "def", "regen", "magnet", "xp", "coins", "crit", "size"]   # lo que se reinicia

# Por estrella
const B_ATK := 0.06
const B_HP := 12.0
const B_COINS := 0.08
const B_XP := 0.04

# Los retos: objetivo con 1 estrella y con 10 (sube recto entre medias, redondeado a "step"). AJUSTAR AQUI la dificultad.
# kind: "rule" = aguantar un tiempo sin romper la regla | "best" = conseguirlo una vez | "sum" = total de la partida | "limit" = dentro de un tiempo
const LIST := [
	{"id": "loyal", "kind": "rule", "a": 360, "b": 720, "step": 30, "n": ["Fiel", "Loyal"], "d": ["Aguanta %s sin cambiar de movimiento activo", "Survive %s without switching your active move"]},
	{"id": "nodash", "kind": "rule", "a": 300, "b": 720, "step": 30, "n": ["Sin esquivar", "No Dash"], "d": ["Aguanta %s sin usar el esquive", "Survive %s without dashing"]},
	{"id": "noreroll", "kind": "rule", "a": 360, "b": 720, "step": 30, "n": ["Sin dudas", "No Second Thoughts"], "d": ["Aguanta %s sin cambiar las cartas", "Survive %s without rerolling cards"]},
	{"id": "healthy", "kind": "rule", "a": 240, "b": 600, "step": 30, "n": ["Sano", "Healthy"], "d": ["Aguanta %s sin bajar del 30% de vida", "Survive %s without dropping below 30% health"]},
	{"id": "minimal", "kind": "rule", "a": 240, "b": 480, "step": 30, "n": ["Minimalista", "Minimalist"], "d": ["Aguanta %s con 2 movimientos como mucho", "Survive %s with no more than 2 moves"]},
	{"id": "raw", "kind": "rule", "a": 360, "b": 720, "step": 30, "n": ["Fuerza bruta", "Raw Power"], "d": ["Aguanta %s sin usar Dynamax, movimientos Z ni Mega", "Survive %s without using Dynamax, Z-Moves or Mega"]},
	{"id": "untouched", "kind": "best", "time": true, "a": 45, "b": 120, "step": 5, "n": ["Intacto", "Untouched"], "d": ["Pasa %s seguidos sin recibir daño", "Take no damage for %s in a row"]},
	{"id": "restless", "kind": "best", "time": true, "a": 30, "b": 90, "step": 5, "n": ["Inquieto", "Restless"], "d": ["Muévete %s seguidos sin pararte", "Keep moving for %s without stopping"]},
	{"id": "spree", "kind": "best", "a": 40, "b": 120, "step": 5, "n": ["Racha", "Killing Spree"], "d": ["Derrota a %s enemigos en 30 segundos", "Defeat %s enemies within 30 seconds"]},
	{"id": "kills", "kind": "sum", "a": 400, "b": 1800, "step": 50, "n": ["Exterminador", "Exterminator"], "d": ["Derrota a %s enemigos en una partida", "Defeat %s enemies in one run"]},
	{"id": "bosses", "kind": "sum", "a": 1, "b": 4, "step": 1, "n": ["Cazajefes", "Boss Hunter"], "d": ["Jefes derrotados en una partida: %s", "Bosses defeated in one run: %s"]},
	{"id": "chests", "kind": "sum", "a": 3, "b": 8, "step": 1, "n": ["Buscatesoros", "Treasure Hunter"], "d": ["Abre %s cofres en una partida", "Open %s chests in one run"]},
	{"id": "level", "kind": "sum", "a": 15, "b": 35, "step": 1, "n": ["Aprendiz veloz", "Fast Learner"], "d": ["Llega al nivel %s en una partida", "Reach level %s in one run"]},
	{"id": "evolves", "kind": "sum", "a": 1, "b": 3, "step": 1, "n": ["Evolucionador", "Evolver"], "d": ["Movimientos evolucionados en una partida: %s", "Moves evolved in one run: %s"]},
	{"id": "crits", "kind": "sum", "a": 75, "b": 400, "step": 25, "n": ["Tirador certero", "Sharpshooter"], "d": ["Da %s golpes críticos en una partida", "Land %s critical hits in one run"]},
	{"id": "type", "kind": "sum", "a": 40, "b": 200, "step": 10, "n": ["Experto en tipos", "Type Expert"], "d": ["Derrota a %s enemigos de un tipo (se elige al empezar cada partida)", "Defeat %s enemies of one type (picked when each run starts)"]},
	{"id": "rifts", "kind": "sum", "a": 1, "b": 3, "step": 1, "n": ["Viajero de grietas", "Rift Walker"], "d": ["Peleas de grieta ganadas en una partida: %s", "Rift fights won in one run: %s"]},
	{"id": "speed", "kind": "limit", "goal": 200, "a": 300, "b": 180, "step": 15, "n": ["Contrarreloj", "Speedrunner"], "d": ["Derrota a 200 enemigos en los primeros %s", "Defeat 200 enemies in the first %s"]},
]


# Texto en espanol o, si el idioma no lo tiene traducido, en ingles
static func tx(es: String, en: String) -> String:
	if L.lang().begins_with("es"):
		return es
	var r: String = L.t(es)
	return en if r == es else r


static func clock(s: int) -> String:
	return "%d:%02d" % [s / 60, s % 60]


static func num(n: int) -> String:
	var s := str(n)
	return s if n < 1000 else s.left(-3) + "," + s.right(3)


static func _all() -> Dictionary:
	if not (SV.d.get("prestige") is Dictionary):
		SV.d["prestige"] = {}
	return SV.d["prestige"]


static func data(dex: int) -> Dictionary:
	return _all().get(str(dex), {})


static func _edit(dex: int) -> Dictionary:
	var a: Dictionary = _all()
	if not a.has(str(dex)):
		a[str(dex)] = {"stars": 0, "last": "", "ch": {}}
	return a[str(dex)]


static func stars(dex: int) -> int:
	return clampi(int(data(dex).get("stars", 0)), 0, MAX_STARS)


static func set_stars(dex: int, n: int) -> void:
	var p: Dictionary = _edit(dex)
	p["stars"] = clampi(n, 0, MAX_STARS)
	p["ch"] = {}


static func def_of(id: String) -> Dictionary:
	for c in LIST:
		if String(c["id"]) == id:
			return c
	return {}


# Niveles que llevas y los que hacen falta de las mejoras que se reinician
static func progress(dex: int) -> Array:
	var have := 0
	var need := 0
	for id in STATS:
		var mx: int = int(SV.up_def(id)["max"])
		have += mini(SV.up_level(id, dex), mx)
		need += mx
	return [have, need]


static func maxed(dex: int) -> bool:
	var p: Array = progress(dex)
	return int(p[0]) >= int(p[1])


static func _roll(dex: int) -> void:
	var p: Dictionary = _edit(dex)
	var ids: Array = LIST.map(func(c): return String(c["id"]))
	ids.erase(String(p.get("last", "")))
	var id: String = String(ids[randi() % ids.size()])
	p["last"] = id
	p["ch"] = {"id": id, "done": false}


# El reto de este Pokemon; lo sortea la primera vez que hace falta. {} si aun no toca (o ya tiene todas las estrellas).
static func challenge(dex: int) -> Dictionary:
	if stars(dex) >= MAX_STARS or not maxed(dex):
		return {}
	var ch: Dictionary = data(dex).get("ch", {})
	if def_of(String(ch.get("id", ""))).is_empty():
		_roll(dex)
		SV.save()
		ch = data(dex)["ch"]
	return ch


static func done(dex: int) -> bool:
	return bool(challenge(dex).get("done", false))


static func complete(dex: int) -> void:
	if not challenge(dex).is_empty():
		_edit(dex)["ch"]["done"] = true
		SV.save()


# Objetivo para conseguir la estrella "star" (1..10)
static func goal(id: String, star: int) -> int:
	var c: Dictionary = def_of(id)
	var k: float = float(clampi(star, 1, MAX_STARS) - 1) / float(MAX_STARS - 1)
	return int(roundf(lerpf(float(c["a"]), float(c["b"]), k) / float(c["step"]))) * int(c["step"])


static func is_time(c: Dictionary) -> bool:
	return String(c["kind"]) == "rule" or String(c["kind"]) == "limit" or bool(c.get("time", false))


static func title(id: String) -> String:
	var c: Dictionary = def_of(id)
	return tx(String(c["n"][0]), String(c["n"][1]))


static func desc(id: String, star: int) -> String:
	var c: Dictionary = def_of(id)
	var g: int = goal(id, star)
	return tx(String(c["d"][0]), String(c["d"][1])).replace("%s", clock(g) if is_time(c) else num(g))


static func swap(dex: int, free: bool = false) -> bool:
	if challenge(dex).is_empty() or done(dex) or (not free and int(SV.d["coins"]) < SWAP_COST):
		return false
	if not free:
		SV.d["coins"] = int(SV.d["coins"]) - SWAP_COST
	_roll(dex)
	SV.save()
	return true


static func can_prestige(dex: int) -> bool:
	return stars(dex) < MAX_STARS and maxed(dex) and done(dex)


static func prestige(dex: int) -> bool:
	if not can_prestige(dex):
		return false
	for id in STATS:
		SV.d["pup"][str(dex)][id] = 0
	set_stars(dex, stars(dex) + 1)
	SV.save()
	return true


# Se aplica dentro de SV.perks()
static func apply(p: Dictionary, dex: int) -> void:
	var s: float = float(stars(dex))
	p["atk"] = float(p["atk"]) * (1.0 + B_ATK * s)
	p["hp"] = float(p["hp"]) + B_HP * s
	p["coins"] = float(p["coins"]) * (1.0 + B_COINS * s)
	p["xp"] = float(p["xp"]) * (1.0 + B_XP * s)


static func bonus_text(s: int) -> String:
	return tx("+%d%% daño · +%d vida · +%d%% monedas · +%d%% experiencia", "+%d%% damage · +%d health · +%d%% coins · +%d%% XP") % [roundi(B_ATK * 100.0 * s), roundi(B_HP * s), roundi(B_COINS * 100.0 * s), roundi(B_XP * 100.0 * s)]


# 1-3 bronce, 4-6 plata, 7-9 oro, 10 arcoiris
static func color(s: int, i: int = 0) -> Color:
	if s >= MAX_STARS:
		return Color.from_hsv(float(i) / float(MAX_STARS), 0.6, 1.0)
	if s >= 7:
		return Color("#ffd23f")
	return Color("#dfe6f2") if s >= 4 else Color("#dd9560")


static func star_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(c + Vector2.from_angle(-PI * 0.5 + float(i) * PI / 5.0) * (r if i % 2 == 0 else r * 0.45))
	return pts


# Fila de estrellas. compact: una sola estrella y el numero (para poner al lado del nombre).
class Stars extends Control:
	const PR = preload("res://scripts/prestige.gd")
	var n := 0
	var compact := false
	var r := 11.0

	func _init(stars: int, small: bool = false, radius: float = 11.0) -> void:
		n = stars
		compact = small
		r = radius
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		custom_minimum_size = Vector2(r * 2.0 + (30.0 if small else (r * 2.0 + 5.0) * float(PR.MAX_STARS - 1)), r * 2.0 + 2.0)

	func _draw() -> void:
		var cy: float = size.y * 0.5
		for i in (1 if compact else PR.MAX_STARS):
			var c := Vector2(r + float(i) * (r * 2.0 + 5.0), cy)
			draw_colored_polygon(PR.star_points(c, r + 2.0), Color("#0b1a55"))
			draw_colored_polygon(PR.star_points(c, r - 1.0), PR.color(n, i) if i < n else Color("#46558a"))
		if compact:
			var f: Font = get_theme_default_font()
			draw_string_outline(f, Vector2(r * 2.0 + 4.0, cy + 7.0), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, 4, Color("#0b1a55"))
			draw_string(f, Vector2(r * 2.0 + 4.0, cy + 7.0), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, PR.color(n))
