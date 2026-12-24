extends CenterContainer
# Menu de desarrollo: tercera pestana de la pausa. Herramientas de prueba; no cambia nada si no se toca.
# Los textos van en ingles a proposito (no pasan por las traducciones).

const SV = preload("res://scripts/save_data.gd")
const SPEEDS := [0.5, 1.0, 1.5, 2.0, 3.0]
const HORDE := 25

var m = null
var ui = null            # pause_ui.gd: presta sus botones y estilos
var first_btn: Button
var god_btn: Button
var ovl_btn: Button
var speed_btns: Array = []
var world_btns: Array = []   # los que no valen dentro de una arena
var note: Label


func build(pause_ui, main) -> void:
	ui = pause_ui
	m = main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_top = 70
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", ui._sb(Color("#27489a"), Color("#f4f8ff"), 3, 14, 6))
	add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(860, 0)
	pc.add_child(v)
	god_btn = _b("", toggle_god)
	first_btn = god_btn
	ovl_btn = _b("", toggle_overlay)
	_row(v, "Cheats", [god_btn, ovl_btn])
	for s in SPEEDS:
		speed_btns.append(_b("%sx" % String.num(s, 1).trim_suffix(".0"), set_speed.bind(s)))
	_row(v, "Speed", speed_btns)
	_row(v, "Levels", [_b("+1", add_levels.bind(1)), _b("+5", add_levels.bind(5)), _b("+10", add_levels.bind(10))])
	var t1 := _b("+1 min", skip_time.bind(60.0))
	var t5 := _b("+5 min", skip_time.bind(300.0))
	_row(v, "Skip time", [t1, t5])
	var sb := _b("Spawn boss", spawn_boss)
	var sh := _b("Spawn horde", spawn_horde)
	_row(v, "Enemies", [sb, sh, _b("Clear all", clear_enemies)])
	world_btns = [t1, t5, sb, sh]
	_row(v, "Wallet", [_b("+1000 coins", add_wallet.bind("coins", 1000)), _b("+10 tickets", add_wallet.bind("tickets", 10)), _b("+1 purple", add_wallet.bind("tickets10", 1))])
	note = Label.new()
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", Color("#ffe58a"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)
	refresh()


func _b(text: String, cb: Callable) -> Button:
	var b: Button = ui._btn("", false, cb)
	b.text = text
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.custom_minimum_size = Vector2(112, 52)
	b.add_theme_font_size_override("font_size", 22)
	return b


func _row(v: VBoxContainer, title: String, btns: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = title
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.custom_minimum_size = Vector2(130, 0)
	l.add_theme_font_size_override("font_size", 22)
	h.add_child(l)
	for b in btns:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	v.add_child(h)


func refresh(msg: String = "") -> void:
	god_btn.text = "No damage: " + ("ON" if m.dev_god else "off")
	ui._style_toggle(god_btn, m.dev_god)
	ovl_btn.text = "Stats overlay: " + ("ON" if m.dev_overlay else "off")
	ui._style_toggle(ovl_btn, m.dev_overlay)
	for i in range(SPEEDS.size()):
		ui._style_toggle(speed_btns[i], is_equal_approx(m.dev_speed, float(SPEEDS[i])))
	var inside: bool = m.arena != null
	for b in world_btns:
		b.disabled = inside
	note.text = msg if msg != "" else ("Time and spawns are off inside arenas." if inside else "Changes apply when you resume.")


func toggle_god() -> void:
	m.dev_god = not m.dev_god
	refresh()


func toggle_overlay() -> void:
	m.dev_overlay = not m.dev_overlay
	refresh()


func set_speed(s: float) -> void:
	m.dev_speed = s
	refresh()


func add_levels(n: int) -> void:
	for i in range(n):
		m.player.level += 1
		m.pending_levels += 1
	m.player.xp_next = maxf(1.0, m._xp_need(m.player.level))
	refresh("Level %d. The upgrade cards open when you resume." % m.player.level)


func skip_time(secs: float) -> void:
	if m.arena != null:
		return
	m.run_time += secs
	if m.mode == "tower":
		m.tw_t += secs
	refresh("Clock: %02d:%02d" % [int(m.run_time) / 60, int(m.run_time) % 60])


func spawn_boss() -> void:
	if m.arena != null or m.boss_run.is_empty():
		return
	var e = m._spawn_boss((m.boss_run[randi() % m.boss_run.size()] as Dictionary).duplicate(true))
	refresh("Boss: %s" % e.enemy_name)


func spawn_horde() -> void:
	if m.arena != null:
		return
	var n: int = mini(HORDE, m.ENEMY_CAP - m.enemies.size())
	for i in range(maxi(0, n)):
		m._spawn_one()
	refresh("Spawned %d enemies (limit %d)." % [maxi(0, n), m.ENEMY_CAP])


func clear_enemies() -> void:
	var n := 0
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			m._kill_enemy(e)
			if e.dead:
				n += 1
	m._cleanup_enemies()
	refresh("Cleared %d enemies." % n)


func add_wallet(key: String, n: int) -> void:
	SV.d[key] = int(SV.d.get(key, 0)) + n
	SV.save()
	refresh("%s: %d" % [{"coins": "Coins", "tickets": "Tickets", "tickets10": "Purple tickets"}[key], int(SV.d[key])])
