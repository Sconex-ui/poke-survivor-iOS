extends VBoxContainer
# Pantalla "Codigos" de la portada: escribir un codigo, ver los descubiertos y las pistas de los que faltan.

const SV = preload("res://scripts/save_data.gd")
const CO = preload("res://scripts/codes.gd")
const PR = preload("res://scripts/prestige.gd")
const PG = preload("res://scripts/progress.gd")

var menu = null
var edit: LineEdit
var ok_btn: Button
var note: Label
var dev_row: HBoxContainer
var box: VBoxContainer


func build(m) -> void:
	menu = m
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	add_child(head)
	var tl: Label = menu._label(PR.tx("Códigos", "Codes"), 32, Color("#ffd23f"))
	tl.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(tl)
	edit = LineEdit.new()
	edit.placeholder_text = PR.tx("Escribe un código…", "Enter a code…")
	edit.max_length = 32
	edit.custom_minimum_size = Vector2(0, 54)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 24)
	edit.add_theme_stylebox_override("normal", menu._sb(Color("#0f1f48"), Color("#3a5aa0"), 2, 10))
	edit.add_theme_stylebox_override("focus", menu._sb(Color("#12265a"), Color("#ffd23f"), 3, 10))
	edit.text_submitted.connect(func(_t): submit())
	head.add_child(edit)
	ok_btn = menu._btn(PR.tx("Canjear", "Redeem"), submit, Vector2(170, 54))
	menu._set_btn(ok_btn, "gold")
	head.add_child(ok_btn)
	note = menu._label("", 20, Color("#dfe8ff"))
	add_child(note)
	dev_row = HBoxContainer.new()
	dev_row.add_theme_constant_override("separation", 10)
	add_child(dev_row)
	for b in [menu._btn("Open Dev menu", func(): menu._show("dev"), Vector2(0, 52)), menu._btn("Hide Dev menu", hide_dev, Vector2(0, 52))]:
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dev_row.add_child(b)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	add_child(sc)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 34)
	sc.add_child(pad)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	pad.add_child(box)


func opened() -> void:
	PG.check()
	edit.text = ""
	refresh(PR.tx("Los códigos se descubren jugando. Cada pista esconde uno.", "Codes are discovered by playing. Every riddle hides one."))


func submit() -> void:
	var typed: String = edit.text
	if CO.clean(typed) == "":
		return
	edit.text = ""
	edit.release_focus()
	DisplayServer.virtual_keyboard_hide()
	match CO.enter(typed):
		"dev":
			menu.Aud.sfx("legend")
			menu._show("dev")
		"ok":
			var c: Dictionary = CO.def_of(CO.clean(typed))
			menu.Aud.sfx("legend")
			CO.apply_filter(get_tree().root)
			menu._update_top()
			refresh(PR.tx("¡Código canjeado! %s", "Code redeemed! %s") % CO.reward_text(c))
		"again":
			menu.Aud.sfx("error")
			refresh(PR.tx("Ya has canjeado ese código.", "You already redeemed that code."))
		_:
			menu.Aud.sfx("error")
			refresh(PR.tx("No pasa nada…", "Nothing happens…"))


func hide_dev() -> void:
	CO.set_dev(false)
	refresh("Dev menu hidden.")
	ok_btn.grab_focus()


func _toggle(code: String, on: bool) -> void:
	CO.set_fx(code, on)
	CO.apply_filter(get_tree().root)
	refresh(note.text)
	for b in box.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and String(b.get_meta("code", "")) == code:
			b.grab_focus()


func refresh(msg: String) -> void:
	note.text = msg
	dev_row.visible = CO.dev_on()
	menu._clear(box)
	for c in CO.LIST:
		var code: String = String(c["code"])
		var got: bool = CO.found(code)
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", menu._up_card_sb())
		box.add_child(pc)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		pc.add_child(row)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		row.add_child(col)
		var nm: Label = menu._label(code if got else "???", 24, Color("#ffd23f") if got else Color("#7f90bd"))
		nm.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		col.add_child(nm)
		var sub: String = CO.reward_text(c) if CO.used(code) else (PR.tx("¡Descubierto! Escríbelo arriba.", "Discovered! Type it in above.") if got else CO.tx(c["h"]))
		col.add_child(menu._label(sub, 18, Color("#8fe39b") if got else Color("#dfe8ff")))
		if CO.used(code) and c.has("fx"):
			var on: bool = CO.fx_on(String(c["fx"]))
			var b: Button = menu._btn(PR.tx("Sí", "On") if on else "Off", _toggle.bind(code, not on), Vector2(120, 52))
			b.set_meta("code", code)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if on:
				menu._set_btn(b, "gold")
			row.add_child(b)
