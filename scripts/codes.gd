extends RefCounted
# Codigos secretos. "iamacheater" abre el menu Dev; el resto se descubren jugando (hitos dificiles) y luego hay que escribirlos.
# Guardado: d["codes"] = {"found": {id: t}, "used": {id: true}, "on": {id: true}, "dev": bool}

const SV = preload("res://scripts/save_data.gd")
const PR = preload("res://scripts/prestige.gd")
const TD = preload("res://scripts/types_data.gd")

const DEV_CODE := "iamacheater"

# need: hito (ver have()) y cuanto hace falta. AJUSTAR AQUI la dificultad.
# gift (una sola vez): coins, t1/t10 (tickets), gold (monedas de MT doradas), eggs (huevos shiny), shiny (Pokemon), items, trails,
#   ab (habilidad secreta, en abilities.gd) y nat (naturaleza): se equipan en la ficha de cualquier Pokemon.
# fx: efecto visual que se enciende y apaga; "group": solo uno del grupo a la vez.
const LIST := [
	{"code": "mewunderthetruck", "need": "kanto", "n": 150, "gift": {"shiny": 151, "nat": "jolly", "t10": 5}, "h": ["Reúne a los otros 150 y mira bajo un vehículo del puerto.", "Gather the other 150, then look under a vehicle by the harbor."]},
	{"code": "lakeofrage", "need": "tk_water", "n": 10000, "gift": {"shiny": 130, "ab": "redrage", "coins": 10000}, "h": ["Enfada a diez mil Pokémon de agua. Uno se pondrá rojo.", "Anger ten thousand water Pokémon. One of them turns red."]},
	{"code": "nursejoy", "need": "masters", "n": 10, "gift": {"shiny": 113, "nat": "bold", "eggs": 3}, "h": ["Domina a diez compañeros por completo. Alguien los curará.", "Fully master ten partners. Someone will heal them."]},
	{"code": "godslayer", "need": "arceus", "n": 1, "gift": {"shiny": 493, "ab": "creator", "coins": 50000}, "h": ["En lo más alto de la Torre espera el creador.", "The creator waits at the very top of the Tower."]},
	{"code": "gottacatchemall", "need": "all", "n": 100, "gift": {"nat": "perfect", "t10": 25, "trails": 1}, "h": ["Hazte con todos. Todos.", "Catch them. All of them."]},
	{"code": "missingno", "need": "runs", "n": 151, "gift": {"ab": "glitchbody", "items": 1}, "fx": "glitch", "fxn": ["pantalla rota", "broken screen"], "group": "screen", "h": ["Surfea la misma costa 151 veces.", "Surf the same coast 151 times."]},
	{"code": "tinytowngameboy", "need": "hours", "n": 25, "gift": {"coins": 15000, "t1": 30}, "fx": "handheld", "fxn": ["pantalla portátil de 1989", "1989 handheld screen"], "group": "screen", "h": ["Juega un día entero. Y una hora más.", "Play for a whole day. Then one more hour."]},
	{"code": "filmnoir", "need": "judgeTime", "n": 180, "gift": {"ab": "nightowl", "t10": 5}, "fx": "noir", "fxn": ["película en blanco y negro", "black-and-white film"], "group": "screen", "h": ["Mira al juez a los ojos durante tres minutos.", "Stare down the judge for three minutes."]},
	{"code": "saturdaymorning", "need": "daily", "n": 50, "gift": {"eggs": 6, "t1": 20}, "fx": "tv", "fxn": ["televisor viejo", "old TV"], "group": "screen", "h": ["Vuelve al reto del día cincuenta veces, como a tu serie favorita.", "Return to the daily challenge fifty times, like your favorite show."]},
	{"code": "discofever", "need": "kills", "n": 250000, "gift": {"nat": "adamant", "coins": 25000}, "fx": "disco", "fxn": ["Pokémon arcoíris", "rainbow Pokémon"], "h": ["Un cuarto de millón de rivales en la pista.", "A quarter of a million rivals on the dance floor."]},
	{"code": "toppercentage", "need": "level", "n": 60, "gift": {"nat": "modest", "t1": 25}, "fx": "tiny", "fxn": ["Pokémon diminuto", "tiny Pokémon"], "group": "size", "h": ["Llega al nivel 60 en una partida. Aunque seas un Rattata.", "Reach level 60 in one run. Even as a Rattata."]},
	{"code": "snorlaxdiet", "need": "bosses", "n": 750, "gift": {"ab": "bottomless", "coins": 20000}, "fx": "giant", "fxn": ["Pokémon enorme", "huge Pokémon"], "group": "size", "h": ["Cómete a 750 jefes.", "Eat 750 bosses."]},
	{"code": "tenstarhotel", "need": "stars", "n": 10, "gift": {"ab": "goldenheart", "gold": 10}, "fx": "confetti", "fxn": ["confeti", "confetti"], "h": ["Un solo Pokémon, todas las estrellas.", "One Pokémon, every star."]},
]


static func tx(p: Array) -> String:
	return PR.tx(String(p[0]), String(p[1]))


static func _d() -> Dictionary:
	if not (SV.d.get("codes") is Dictionary):
		SV.d["codes"] = {}
	var c: Dictionary = SV.d["codes"]
	for k in ["found", "used", "on"]:
		if not (c.get(k) is Dictionary):
			c[k] = {}
	return c


static func dev_on() -> bool:
	return bool(_d().get("dev", false))


static func set_dev(on: bool) -> void:
	_d()["dev"] = on
	SV.save()


static func found(code: String) -> bool:
	return _d()["found"].has(code)


static func used(code: String) -> bool:
	return _d()["used"].has(code)


static func def_of(code: String) -> Dictionary:
	for c in LIST:
		if String(c["code"]) == code:
			return c
	return {}


static func have(need: String) -> int:
	var s: Dictionary = SV.d["stats"]
	match need:
		"kanto":
			var n := 0
			for dx in range(1, 151):
				n += 1 if SV.owns(dx) else 0
			return n
		"all":   # en porcentaje: el catalogo puede crecer
			var got := 0
			for p in SV.dex_list:
				got += 1 if SV.owns(int(p["dex"])) else 0
			return got * 100 / maxi(1, SV.dex_list.size())
		"masters":
			var m := 0
			for k in (SV.d.get("mastery", {}) as Dictionary):
				m += 1 if SV.is_master(int(k)) else 0
			return m
		"stars":
			var top := 0
			for k in (SV.d.get("prestige", {}) as Dictionary):
				top = maxi(top, PR.stars(int(k)))
			return top
		"hours":
			return int(s.get("total_time", 0)) / 3600
		"level":
			return int(s.get("best_level", 0))
		"daily":
			return int(s.get("dailyPlays", 0))
	return int(s.get(need, 0))


# Se llama desde PG.check(): devuelve los codigos recien descubiertos
static func check() -> Array:
	var out: Array = []
	for c in LIST:
		var code: String = String(c["code"])
		if not found(code) and have(String(c["need"])) >= int(c["n"]):
			_d()["found"][code] = int(Time.get_unix_time_from_system())
			out.append(code)
	if give_eggs() and out.is_empty():
		SV.save()
	return out


static func clean(raw: String) -> String:
	var out := ""
	for ch in raw.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out


# "dev" | "ok" (canjeado ahora) | "again" (ya canjeado) | "" (no existe, o aun no lo has descubierto: no se distingue)
static func enter(raw: String) -> String:
	var code: String = clean(raw)
	if code == DEV_CODE:
		set_dev(true)
		return "dev"
	var c: Dictionary = def_of(code)
	if c.is_empty() or not found(code):
		return ""
	if used(code):
		return "again"
	_d()["used"][code] = true
	_gift(c["gift"])
	if c.has("fx"):
		set_fx(code, true)
	SV.save()
	return "ok"


static func _gift(g: Dictionary) -> void:
	const WALLET := {"coins": "coins", "t1": "tickets", "t10": "tickets10", "gold": "gold_coins"}
	for k in WALLET:
		if g.has(k):
			var key: String = WALLET[k]
			SV.d[key] = int(SV.d.get(key, 0)) + int(g[k])
	if g.has("shiny"):
		SV.add_owned(int(g["shiny"]), true)
	if g.has("eggs"):
		_d()["eggs"] = int(_d().get("eggs", 0)) + int(g["eggs"])
		give_eggs()
	if g.has("trails"):
		var tr: Dictionary = SV.d.get("trails", {})
		for id in SV.TRAILS:
			if String(id) != "rocket":
				tr[String(id)] = true
		SV.d["trails"] = tr
		SV.d["rocket_trail"] = true
	if g.has("items"):
		var inv: Dictionary = SV.d.get("inventory", {})
		for it in TD.ITEMS:
			if String(it["id"]) != "rarecandy":
				inv[String(it["id"])] = int(inv.get(String(it["id"]), 0)) + int(g["items"])
		SV.d["inventory"] = inv


# Huevos shiny que se deben: entran en la Mochila segun haya sitio
static func give_eggs() -> bool:
	var any := false
	while int(_d().get("eggs", 0)) > 0 and SV.add_egg("code"):
		var e: Dictionary = SV.eggs()[-1]
		e["shiny"] = bool(SV.smeta[str(int(e["dex"]))].get("sh", 0))
		_d()["eggs"] = int(_d()["eggs"]) - 1
		any = true
	return any


static func reward_text(c: Dictionary) -> String:
	var g: Dictionary = c["gift"]
	var out: Array = []
	if g.has("shiny"):
		out.append("%s shiny" % PR.L.t(String(SV.dex_by[int(g["shiny"])]["name"])))
	if g.has("ab"):
		out.append(PR.tx("habilidad %s", "%s ability") % PR.L.t(String(load("res://scripts/abilities.gd").FX[g["ab"]]["name"])))
	if g.has("nat"):
		out.append(PR.tx("naturaleza %s", "%s nature") % tx(NATURES[g["nat"]]["n"]))
	for k in [["coins", "%s monedas", "%s coins"], ["t1", "%s tickets", "%s tickets"], ["t10", "%s tickets ×10", "%s ×10 tickets"], ["gold", "%s monedas de MT doradas", "%s gold TM coins"], ["eggs", "%s huevos shiny", "%s shiny eggs"]]:
		if g.has(k[0]):
			out.append(PR.tx(String(k[1]), String(k[2])) % PR.num(int(g[k[0]])))
	if g.has("items"):
		out.append(PR.tx("un objeto de cada", "one of every item"))
	if g.has("trails"):
		out.append(PR.tx("todas las estelas", "every trail"))
	if c.has("fx"):
		out.append(tx(c["fxn"]))
	return " · ".join(out)


# --- habilidades secretas y naturalezas ---
# mul multiplica y add suma sobre SV.perks()
const NATURES := {
	"adamant": {"n": ["Firme", "Adamant"], "d": ["+15% de daño, -5% de velocidad", "+15% damage, -5% speed"], "mul": {"atk": 1.15, "spd": 0.95}},
	"jolly": {"n": ["Alegre", "Jolly"], "d": ["+15% de velocidad, -5% de experiencia", "+15% speed, -5% XP"], "mul": {"spd": 1.15, "xp": 0.95}},
	"bold": {"n": ["Osada", "Bold"], "d": ["+40 de vida, +8% de defensa, -5% de daño", "+40 health, +8% defense, -5% damage"], "mul": {"atk": 0.95}, "add": {"hp": 40.0, "def": 0.08}},
	"modest": {"n": ["Modesta", "Modest"], "d": ["-12% de recarga, -10 de vida", "-12% cooldown, -10 health"], "mul": {"cd": 0.88}, "add": {"hp": -10.0}},
	"perfect": {"n": ["Perfecta", "Perfect"], "d": ["+8% de daño, velocidad, experiencia y monedas, +25 de vida, -5% de recarga", "+8% damage, speed, XP and coins, +25 health, -5% cooldown"], "mul": {"atk": 1.08, "spd": 1.08, "xp": 1.08, "coins": 1.08, "cd": 0.95}, "add": {"hp": 25.0}},
}


# what: "ab" o "nat". Lo que ya has ganado con codigos.
static func owned_of(what: String) -> Array:
	var out: Array = []
	for c in LIST:
		if (c["gift"] as Dictionary).has(what) and used(String(c["code"])):
			out.append(String(c["gift"][what]))
	return out


static func equipped(what: String, dex: int) -> String:
	var id: String = String((_d().get("eq_" + what, {}) as Dictionary).get(str(dex), ""))
	return id if owned_of(what).has(id) else ""


static func equip(what: String, dex: int, id: String) -> void:
	var e: Dictionary = _d().get("eq_" + what, {})
	if id == "" or not owned_of(what).has(id):
		e.erase(str(dex))
	else:
		e[str(dex)] = id
	_d()["eq_" + what] = e
	SV.save()


# Se aplica dentro de SV.perks()
static func apply_nature(p: Dictionary, dex: int) -> void:
	var id: String = equipped("nat", dex)
	if id == "":
		return
	for k in NATURES[id].get("mul", {}):
		p[k] = float(p[k]) * float(NATURES[id]["mul"][k])
	for k in NATURES[id].get("add", {}):
		p[k] = float(p[k]) + float(NATURES[id]["add"][k])


# --- efectos (solo aspecto: no cambian el juego) ---
static func set_fx(code: String, on: bool) -> void:
	var c: Dictionary = def_of(code)
	if not c.has("fx") or not used(code):
		return
	var o: Dictionary = _d()["on"]
	if not on:
		o.erase(code)
	else:
		if c.has("group"):
			for c2 in LIST:
				if String(c2.get("group", "")) == String(c["group"]):
					o.erase(String(c2["code"]))
		o[code] = true
	SV.save()


static func fx_on(fx: String) -> bool:
	for code in _d()["on"]:
		if String(def_of(String(code)).get("fx", "")) == fx:
			return true
	return false


const HEAD := "shader_type canvas_item;\nuniform sampler2D scr : hint_screen_texture, filter_nearest;\n"
const FILTERS := {
	"handheld": "void fragment() {\n\tfloat l = clamp(dot(texture(scr, SCREEN_UV).rgb, vec3(0.3, 0.59, 0.11)) * 1.5, 0.0, 1.0) * 3.0;\n\tvec3 c = mix(vec3(0.06, 0.22, 0.06), vec3(0.19, 0.38, 0.19), smoothstep(0.2, 0.8, l));\n\tc = mix(c, vec3(0.50, 0.63, 0.10), smoothstep(1.0, 2.2, l));\n\tc = mix(c, vec3(0.82, 0.90, 0.42), smoothstep(2.2, 2.9, l));\n\tCOLOR = vec4(c, 1.0);\n}\n",
	"noir": "void fragment() {\n\tfloat l = dot(texture(scr, SCREEN_UV).rgb, vec3(0.3, 0.59, 0.11));\n\tl = smoothstep(0.02, 0.85, l);\n\tl *= 1.0 - 0.7 * pow(distance(UV, vec2(0.5)) * 1.3, 3.0);\n\tCOLOR = vec4(vec3(l), 1.0);\n}\n",
	"tv": "void fragment() {\n\tvec2 d = vec2(0.0014, 0.0);\n\tvec3 c = vec3(texture(scr, SCREEN_UV + d).r, texture(scr, SCREEN_UV).g, texture(scr, SCREEN_UV - d).b);\n\tc *= 0.86 + 0.14 * sin(UV.y * 1130.0);\n\tc *= 1.08 - 0.55 * pow(distance(UV, vec2(0.5)) * 1.25, 3.0);\n\tCOLOR = vec4(c, 1.0);\n}\n",
	"glitch": "float h(float x) { return fract(sin(x * 91.7) * 4375.5); }\nvoid fragment() {\n\tfloat tt = floor(TIME * 3.0);\n\tfloat row = floor(UV.y * 28.0);\n\tfloat s = step(0.93, h(row + tt * 7.0)) * (h(row * 3.0 + tt) - 0.5) * 0.06;\n\tvec2 u = SCREEN_UV + vec2(s, 0.0);\n\tCOLOR = vec4(texture(scr, u + vec2(0.002, 0.0)).r, texture(scr, u).g, texture(scr, u - vec2(0.002, 0.0)).b, 1.0);\n}\n",
}


# Pone (o quita) el filtro de pantalla. Cuelga de la raiz: sigue entre el menu y la partida.
static func apply_filter(root: Window) -> void:
	var want := ""
	for f in FILTERS:
		if fx_on(f):
			want = f
	var cl: CanvasLayer = root.get_node_or_null("CodeFilter")
	if cl != null and String(cl.get_meta("fx")) == want:
		return
	if cl != null:
		cl.name = "CodeFilterOld"
		cl.queue_free()
	if want == "":
		return
	cl = CanvasLayer.new()
	cl.name = "CodeFilter"
	cl.layer = 120
	cl.set_meta("fx", want)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = HEAD + String(FILTERS[want])
	r.material = m
	cl.add_child(r)
	root.add_child.call_deferred(cl)
