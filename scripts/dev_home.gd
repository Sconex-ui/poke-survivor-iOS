extends VBoxContainer
# Menu de desarrollo de la portada: cambia lo que hay GUARDADO (monedas, tickets, coleccion, niveles).
# El de la pausa (dev_menu.gd) cambia la partida en curso. Textos en ingles a proposito, sin traducir.

const SV = preload("res://scripts/save_data.gd")
const TD = preload("res://scripts/types_data.gd")
const GP = preload("res://scripts/gachapon.gd")
const ZM = preload("res://scripts/zmove.gd")
const PR = preload("res://scripts/prestige.gd")
const CO = preload("res://scripts/codes.gd")

const WALLET := [
	["Coins", "coins", [1000, 10000, 100000]],
	["Tickets", "tickets", [1, 10, 100]],
	["Purple tickets", "tickets10", [1, 10, 100]],
	["TM coins", "gcoins", [1, 10, 100]],
	["Gold TM coins", "gold_coins", [1, 10, 100]],
	["Candy", "hw_candy", [10, 100, 1000]],
]

var menu = null
var first_btn: Button
var note: Label
var undo_btn: Button
var all_btn: Button
var all_owned := false      # niveles: solo el Pokemon elegido, o todos los que tienes
var labels: Dictionary = {}
var undo: Dictionary = {}   # copia del guardado al abrir el menu


func build(m) -> void:
	menu = m
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	add_child(head)
	head.add_child(_l("Dev menu", 30, Color("#ffd23f")))
	note = _l("", 20, Color("#ffe58a"))
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.clip_text = true
	head.add_child(note)
	undo_btn = _b("Undo all", restore)
	undo_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	undo_btn.custom_minimum_size = Vector2(170, 46)
	head.add_child(undo_btn)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 24)
	sc.add_child(pad)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pad.add_child(v)
	for w in WALLET:
		var btns: Array = []
		for n in w[2]:
			btns.append(_b("+" + _num(int(n)), add_wallet.bind(String(w[1]), int(n))))
		_row(v, String(w[1]), btns)
	first_btn = v.get_child(0).get_child(1)
	v.add_child(HSeparator.new())
	all_btn = _b("", func(): all_owned = not all_owned; refresh())
	_row(v, "who", [all_btn])
	_row(v, "up", [_b("+1 to each", upgrades.bind(1)), _b("Max", upgrades.bind(99)), _b("Reset", upgrades.bind(-99))])
	_row(v, "mastery", [_b("+1 level", mastery.bind(1)), _b("Max", mastery.bind(SV.MASTERY_MAX)), _b("Reset", mastery.bind(-SV.MASTERY_MAX))])
	_row(v, "prestige", [_b("+1 star", prestige.bind(1)), _b("Max", prestige.bind(PR.MAX_STARS)), _b("Reset", prestige.bind(-PR.MAX_STARS))])
	_row(v, "challenge", [_b("Complete", ch_complete), _b("Swap for free", ch_swap)])
	v.add_child(HSeparator.new())
	_row(v, "owned", [_b("Unlock all", unlock_pokemon.bind(false)), _b("Unlock all + shiny", unlock_pokemon.bind(true))])
	_row(v, "tms", [_b("Unlock all TMs", unlock_tms), _b("Unlock all Z-Moves", unlock_z)])
	_row(v, "extras", [_b("Unlock all trails", unlock_trails), _b("Unlock difficulties", unlock_diff)])
	_row(v, "items", [_b("+5 of every item", add_items), _b("Fill eggs", fill_eggs), _b("Hatch eggs", hatch_eggs)])
	_row(v, "codes", [_b("Reveal all", codes_reveal), _b("Reset", codes_reset)])


# Se llama al entrar en la pantalla: desde aqui cuenta el "Undo all"
func opened() -> void:
	undo = SV.d.duplicate(true)
	refresh("This changes your real save. Undo all works until you leave this page.")


func _l(t: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _b(t: String, cb: Callable) -> Button:
	var b: Button = menu._btn(t, cb, Vector2(0, 50))
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.add_theme_font_size_override("font_size", 21)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _row(v: VBoxContainer, key: String, btns: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := _l("", 21, Color.WHITE)
	l.custom_minimum_size = Vector2(330, 0)
	h.add_child(l)
	labels[key] = l
	for b in btns:
		h.add_child(b)
	v.add_child(h)


func _num(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + out


func _who() -> Array:
	if not all_owned:
		return [int(SV.d["selected"])]
	return SV.d["owned"].keys().map(func(k): return int(k))


func _up_max() -> int:
	var n := 0
	for u in SV.UPGRADES:
		n += int(u["max"])
	return n


func refresh(msg: String = "") -> void:
	for w in WALLET:
		labels[w[1]].text = "%s: %s" % [w[0], _num(int(SV.d.get(w[1], 0)))]
	var sel: int = int(SV.d["selected"])
	labels["who"].text = "Level up"
	all_btn.text = ("All owned Pokémon (%d)" % SV.owned_count()) if all_owned else ("Only %s" % menu._name_of(sel))
	labels["up"].text = "Upgrades: %d / %d" % [SV.up_total(sel), _up_max()]
	labels["mastery"].text = "Mastery level: %d / %d" % [SV.mastery_level(int(SV.mastery(sel)["pts"])), SV.MASTERY_MAX]
	labels["prestige"].text = "Prestige stars: %d / %d" % [PR.stars(sel), PR.MAX_STARS]
	var ch: Dictionary = PR.challenge(sel)
	labels["challenge"].text = "Challenge: " + (("none" if PR.stars(sel) >= PR.MAX_STARS else "max upgrades first") if ch.is_empty() else ("%s%s" % [PR.title(String(ch["id"])), " (done)" if bool(ch["done"]) else ""]))
	labels["codes"].text = "Secret codes: %d / %d" % [CO.LIST.filter(func(c): return CO.found(String(c["code"]))).size(), CO.LIST.size()]
	labels["owned"].text = "Pokémon: %d / %d" % [SV.owned_count(), SV.dex_list.size()]
	labels["tms"].text = "TMs: %d / %d" % [GP.unlocked().size(), GP.DATA.MOVES.size()]
	labels["extras"].text = "Trails and difficulty"
	labels["items"].text = "Backpack: %d eggs" % SV.eggs().size()
	if msg != "":
		note.text = msg
	menu._update_top()


func _done(msg: String) -> void:
	SV.save()
	refresh(msg)


func restore() -> void:
	SV.d = undo.duplicate(true)
	CO.apply_filter(get_tree().root)
	_done("Everything is back to how it was.")


func add_wallet(key: String, n: int) -> void:
	SV.d[key] = int(SV.d.get(key, 0)) + n
	_done("+%s added." % _num(n))


# Mejoras permanentes: +n niveles a cada una, entre 0 y su maximo
func upgrades(n: int) -> void:
	for dx in _who():
		var up: Dictionary = SV.d["pup"].get(str(dx), {})
		for u in SV.UPGRADES:
			var id: String = String(u["id"])
			up[id] = clampi(int(up.get(id, 0)) + n, 0, int(u["max"]))
		SV.d["pup"][str(dx)] = up
	_done("Upgrades changed.")


func mastery(n: int) -> void:
	var all: Dictionary = SV.d.get("mastery", {})
	for dx in _who():
		var ms: Dictionary = SV.mastery(dx).duplicate()
		var lv: int = clampi(SV.mastery_level(int(ms["pts"])) + n, 0, SV.MASTERY_MAX)
		if n > 0:
			ms["pts"] = maxi(int(ms["pts"]), int(SV.MASTERY_LV[lv]))
		else:
			ms["pts"] = int(SV.MASTERY_LV[lv])
		all[str(dx)] = ms
	SV.d["mastery"] = all
	_done("Mastery changed.")


func codes_reveal() -> void:
	for c in CO.LIST:
		CO._d()["found"][String(c["code"])] = 1
	_done("All codes revealed. Type them in on the Codes page.")


func codes_reset() -> void:
	SV.d["codes"] = {"dev": true}
	CO.apply_filter(get_tree().root)
	_done("Codes reset. Gifts you already got stay.")


func prestige(n: int) -> void:
	for dx in _who():
		PR.set_stars(dx, PR.stars(dx) + n)
	_done("Prestige changed.")


func ch_complete() -> void:
	var dx: int = int(SV.d["selected"])
	if PR.challenge(dx).is_empty():
		refresh("%s has no challenge. Max its upgrades first." % menu._name_of(dx))
		return
	PR.complete(dx)
	_done("Challenge complete. Prestige on the Upgrades screen.")


func ch_swap() -> void:
	var ok: bool = PR.swap(int(SV.d["selected"]), true)
	_done("New challenge." if ok else "There is no open challenge to swap.")


func unlock_pokemon(shiny: bool) -> void:
	var n := 0
	for p in SV.dex_list:
		var dx: int = int(p["dex"])
		if not SV.smeta.has(str(dx)):
			continue
		if not SV.owns(dx):
			SV.add_owned(dx, false)
			n += 1
		if shiny and bool(SV.smeta[str(dx)].get("sh", 0)):
			SV.d["owned"][str(dx)]["shiny"] = true
	_done("%d new Pokémon unlocked." % n)


func unlock_tms() -> void:
	var ids: Array = GP.locked_ids()
	GP.unlocked().append_array(ids)
	_done("%d TMs unlocked." % ids.size())


func unlock_z() -> void:
	for t in ZM.DEF:
		SV.d["stats"]["zcr_" + String(t)] = maxi(1, int(SV.d["stats"].get("zcr_" + String(t), 0)))
	_done("Z-Moves of every type unlocked.")


func unlock_trails() -> void:
	var tr: Dictionary = SV.d.get("trails", {})
	for id in SV.TRAILS:
		if String(id) != "rocket":
			tr[String(id)] = true
	SV.d["trails"] = tr
	SV.d["rocket_trail"] = true
	_done("All trails unlocked.")


func unlock_diff() -> void:
	SV.d["diff_unlock"] = 2
	_done("Hard and Nightmare unlocked.")


# Los mismos objetos que dejan los jefes para la Mochila
func add_items() -> void:
	var inv: Dictionary = SV.d.get("inventory", {})
	for it in TD.ITEMS:
		var id: String = String(it["id"])
		if id != "rarecandy":
			inv[id] = int(inv.get(id, 0)) + 5
	SV.d["inventory"] = inv
	_done("+5 of every start item. Pick one in Backpack & Wardrobe.")


func fill_eggs() -> void:
	var n := 0
	while SV.add_egg("dev"):
		n += 1
	_done("%d eggs added." % n)


func hatch_eggs() -> void:
	var born: Array = SV.incubate(1000000.0)
	var names: Array = born.map(func(b): return menu._name_of(int(b["dex"])))
	_done("Hatched: " + ", ".join(names) if not born.is_empty() else "No eggs to hatch.")
