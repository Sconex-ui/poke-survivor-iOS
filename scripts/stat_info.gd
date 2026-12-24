extends RefCounted
# Valor actual de cada estadistica y como queda tras una mejora: "Defensa 24% → 30%".
# Se mide de verdad: se aplica el cambio un instante, se vuelven a leer las formulas de main.gd y se deshace.
# 100% = tu Pokemon sin ninguna mejora (las permanentes tambien cuentan).

const L = preload("res://scripts/lang.gd")
const PR = preload("res://scripts/prestige.gd")
const MD = preload("res://scripts/moves_data.gd")

# clave -> [formato, 1 si mas es mejor / -1 si menos es mejor]
const FMT := {"hp": ["n", 1], "dmg": ["%", 1], "spd": ["%", 1], "cd": ["%", -1], "def": ["%", 1], "regen": ["s", 1], "mag": ["%", 1], "xp": ["%", 1],
	"size": ["%", 1], "crit": ["%", 1], "edge": ["%", 1], "fang": ["%", 1], "dstrike": ["%", 1], "amp": ["%", 1], "coin": ["%", 1],
	"boss": ["%", 1], "dodge": ["%", 1], "pcd": ["%", -1], "mult": ["+", 1], "pierce": ["+", 1]}
# carta de estadistica -> lo que cambia (se muestra aunque ya este al tope)
const OF_STAT := {"hp": "hp", "atk": "dmg", "spd": "spd", "cd": "cd", "def": "def", "rgn": "regen", "mag": "mag", "xp": "xp", "wis": "xp", "size": "size",
	"mult": "mult", "pierce": "pierce", "amp": "amp", "lens": "crit", "trs": "coin", "fang": "fang", "edge": "edge", "dstrike": "dstrike",
	"hunt": "boss", "dodge": "dodge", "pcd": "pcd"}
const MOVE_KEYS := ["dmg", "cd", "radius", "width", "size", "life", "dur", "amount", "rate", "speed"]
# mejoras permanentes que se miden por nivel: [cantidad, formato]
const UP_PER := {"hp": [8.0, "+%d"], "atk": [4.0, "+%d%%"], "spd": [3.0, "+%d%%"], "cd": [-3.0, "%d%%"], "def": [2.0, "+%d%%"], "regen": [0.2, "+%.1f/s"],
	"magnet": [12.0, "+%d%%"], "xp": [5.0, "+%d%%"], "coins": [8.0, "+%d%%"], "crit": [3.0, "+%d%%"], "size": [8.0, "+%d%%"]}


static func label(k: String) -> String:
	match k:
		"hp": return L.t("Vida")
		"dmg": return L.t("Daño")
		"spd", "speed": return L.t("Velocidad")
		"cd": return L.t("Recarga")
		"def": return L.t("Defensa")
		"regen": return L.t("Regeneración")
		"mag": return L.t("Imán")
		"xp": return L.t("Experiencia")
		"size": return L.t("Tamaño")
		"crit": return L.t("Prob. de crítico")
		"edge": return L.t("Daño crítico")
		"fang": return L.t("Robo de vida")
		"dstrike": return L.t("Golpe doble")
		"amp": return L.t("Potencia de estados")
		"coin": return L.t("Pokémonedas finales")
		"mult": return L.t("Proyectiles extra")
		"pierce": return L.t("Perforación extra")
		"dodge": return L.t("Esquiva")
		"radius": return L.t("Radio")
		"amount": return L.t("Potencia")
		"boss": return PR.tx("Daño a jefes", "Boss damage")
		"pcd": return PR.tx("Recarga del poder", "Power cooldown")
		"width": return PR.tx("Anchura", "Width")
		"life": return PR.tx("Alcance", "Range")
		"dur": return PR.tx("Duración", "Duration")
		"rate": return PR.tx("Tiempo entre disparos", "Time between shots")
	return k


static func nums(m) -> Dictionary:
	var kc = m.kec
	var inf: float = float(kc.n("infinity")) if kc != null else 0.0
	var shat: float = float(kc.n("shatter")) if kc != null else 0.0
	var rib: float = float(kc.n("ribbon")) if kc != null else 0.0
	return {
		"hp": float(m.player.max_hp),
		"dmg": m._atk() / maxf(0.001, float(m.player.atk)) * (1.0 + 0.12 * inf),
		"spd": m._spd() / maxf(0.001, float(m.player.spd)),
		"cd": m._cd_mul_raw(),
		"def": 1.0 - (1.0 - m._reduction()) * m._rk("taken"),
		"regen": m._regen(),
		"mag": m._magnet() / m.BASE_MAGNET,
		"xp": m._xp_mul(),
		"size": m._size_k(),
		"crit": m._crit_p(),
		"edge": m._edge_mul(),
		"fang": m._fang_pct(),
		"dstrike": m._dstrike_p(),
		"amp": m._amp_k(),
		"coin": m._coin_k(),
		"boss": (1.0 + 0.1 * float(m._lv("hunt"))) * (1.0 + 0.1 * shat),
		"dodge": 1.0 - (1.0 - 0.03 * float(m._lv("dodge"))) * (1.0 - 0.03 * rib),
		"pcd": maxf(0.5, 1.0 - 0.1 * float(m._lv("pcd"))),
		"mult": float(m._mult_extra()),
		"pierce": float(m._pierce_extra()),
	}


# dec: un decimal, para cambios menores de un punto
static func show(k: String, v: float, dec: bool = false) -> String:
	match String(FMT[k][0]) if FMT.has(k) else "%":
		"n": return "%d" % roundi(v)
		"s": return "%.1f/s" % v
		"+": return "+%d" % roundi(v)
	return ("%.1f%%" % (v * 100.0)) if dec else ("%d%%" % roundi(v * 100.0))


static func now(m, k: String) -> String:
	return show(k, nums(m)[k])


static func _line(k: String, a: float, b: float, better: int) -> Dictionary:
	var sa: String = show(k, a)
	var sb: String = show(k, b)
	if sa == sb and absf(a - b) > 0.0005:
		sa = show(k, a, true)
		sb = show(k, b, true)
	if sa == sb:
		return {"t": "%s %s" % [label(k), sa], "good": 0}
	return {"t": "%s %s → %s" % [label(k), sa, sb], "good": 1 if (b - a) * float(better) > 0.0 else -1}


static func _diff(a: Dictionary, b: Dictionary, always: String = "") -> Array:
	var out: Array = []
	for k in FMT:
		if k == always or absf(float(a[k]) - float(b[k])) > 0.0005:
			out.append(_line(k, float(a[k]), float(b[k]), int(FMT[k][1])))
	return out


# Lineas para una carta de la partida
static func card(m, c: Dictionary) -> Array:
	var id: String = String(c["id"])
	match String(c["cat"]):
		"stat":
			if not OF_STAT.has(id):
				return []
			var a: Dictionary = nums(m)
			var lv: int = m._lv(id)
			m.stat_lv[id] = lv + 1
			var b: Dictionary = nums(m)
			m.stat_lv[id] = lv
			if id == "hp":
				b["hp"] = float(a["hp"]) + 20.0
			return _diff(a, b, String(OF_STAT[id]))
		"itemtake":
			if id == "rarecandy":
				return []
			var slot: String = "item" if int(c.get("slot", 1)) == 1 else "item%d" % int(c["slot"])
			var a: Dictionary = nums(m)
			var old: String = String(m.get(slot))
			m.set(slot, id)
			var b: Dictionary = nums(m)
			m.set(slot, old)
			return _diff(a, b)
		"trisk":
			if id == "skip":
				return []
			var a: Dictionary = nums(m)
			var hk: float = m._rk("maxhp")
			m.tw_risk.append(id)
			var b: Dictionary = nums(m)
			b["hp"] = roundf(float(a["hp"]) * m._rk("maxhp") / hk)
			m.tw_risk.pop_back()
			return _diff(a, b)
		"up", "evo":
			for mv in m.player.moves:
				if String(mv["id"]) == id:
					var nx: Dictionary = mv.duplicate(true)
					if String(c["cat"]) == "evo":
						m._evo_mods(nx, bool(c.get("alt", false)))
					else:
						m._level_up_move(nx)
					return _move_diff(mv, nx)
	return []


# 100% = el movimiento a nivel 1
static func _move_diff(a: Dictionary, b: Dictionary) -> Array:
	var base: Dictionary = MD.MOVES[String(a["id"])]
	var out: Array = []
	for k in MOVE_KEYS:
		var v0: float = float(base.get(k, 0.0))
		if v0 > 0.0 and not is_equal_approx(float(a.get(k, 0.0)), float(b.get(k, 0.0))):
			out.append(_line(k, float(a[k]) / v0, float(b[k]) / v0, -1 if k == "cd" or k == "rate" else 1))
	return out


# Objeto de Kecleon
static func shop(m, id: String) -> Array:
	var a: Dictionary = nums(m)
	var had: bool = m.kec.kc.has(id)
	var n: int = m.kec.n(id)
	m.kec.kc[id] = n + 1
	var b: Dictionary = nums(m)
	if had:
		m.kec.kc[id] = n
	else:
		m.kec.kc.erase(id)
	return _diff(a, b)


# Mejora permanente: "Ahora: +12% → +16%"
static func upgrade(id: String, lv: int, mx: int) -> String:
	if not UP_PER.has(id):
		return ""
	var f: String = String(UP_PER[id][1])
	var per: float = float(UP_PER[id][0])
	var t: String = _up(f, per * float(lv))
	if lv < mx:
		t += " → " + _up(f, per * float(lv + 1))
	return PR.tx("Ahora: %s", "Now: %s") % t


static func _up(f: String, v: float) -> String:
	if f.contains(".1f"):
		return f % v
	return f % roundi(v)
