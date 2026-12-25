extends Control
# Notice, download and result of the small updates (live_boot.gd explains how they work).
# quiet: the automatic check when the menu opens, only visible if there is something new.

const LB = preload("res://scripts/live_boot.gd")
const PR = preload("res://scripts/prestige.gd")

static var asked := 0   # "Later": not offered again until the game is reopened

var quiet := true
var url := ""
var base := ""
var man := PackedByteArray()
var sig := PackedByteArray()
var info := {}
var state := "check"
var req: HTTPRequest
var title: Label
var text: Label
var bar: ProgressBar
var yes: Button
var no: Button


func start(silent: bool, from: String = LB.url(), for_base: String = LB.base()) -> void:
	quiet = silent
	url = from.trim_suffix("/")
	base = for_base
	_build()
	visible = not quiet
	_say(PR.tx("Buscando actualizaciones…", "Checking for updates…"), "")
	var a: Array = await _fetch("latest.json")
	var b: Array = await _fetch("latest.sig") if int(a[0]) == 200 else [0, PackedByteArray()]
	if int(a[0]) == 404:
		return _end(PR.tx("Ya tienes la última versión.", "You have the latest version."))
	if int(a[0]) != 200 or int(b[0]) != 200:
		return _end(PR.tx("No se pudo conectar. Prueba más tarde.", "Couldn't connect. Try again later."))
	man = a[1]
	sig = b[1]
	info = LB.read_manifest(man, sig, base)
	if info.is_empty():
		return _end(PR.tx("La actualización no es válida y no se instalará.", "The update isn't valid and won't be installed."))
	if not LB.wanted(info):
		if LB.have_n() == int(info["n"]) and int(LB.active.get("n", 0)) != int(info["n"]):
			return _end(PR.tx("La versión %s está lista. Cierra el juego del todo y ábrelo otra vez.", "Version %s is ready. Close the game completely and open it again.") % String(info["ver"]))
		return _end(PR.tx("Ya tienes la última versión.", "You have the latest version."))
	if quiet and asked == int(info["n"]):
		return queue_free()
	state = "offer"
	_say(PR.tx("Actualización disponible", "Update available"), PR.tx("Versión %s · %s MB. Tu progreso se conserva.", "Version %s · %s MB. Your progress is kept.") % [String(info["ver"]), "%.1f" % (float(info["size"]) / 1048576.0)])
	yes.visible = true
	no.text = PR.tx("Más tarde", "Later")
	visible = true
	yes.grab_focus.call_deferred()


func _fetch(file: String, to: String = "") -> Array:
	req = HTTPRequest.new()
	add_child(req)
	req.timeout = 10.0 if to == "" else 0.0
	req.download_file = to
	# ?t: keeps any cache from returning an old notice
	if req.request("%s/%s/%s?t=%d" % [url, base, file, int(Time.get_unix_time_from_system())]) != OK:
		req.queue_free()
		return [0, PackedByteArray()]
	var r: Array = await req.request_completed
	req.queue_free()
	req = null
	return [int(r[1]) if int(r[0]) == HTTPRequest.RESULT_SUCCESS else 0, r[3]]


func _download() -> void:
	state = "load"
	yes.visible = false
	no.text = PR.tx("Cancelar", "Cancel")
	no.grab_focus.call_deferred()
	bar.visible = true
	_say(PR.tx("Descargando…", "Downloading…"), PR.tx("Versión %s", "Version %s") % String(info["ver"]))
	DirAccess.make_dir_recursive_absolute(LB.DIR)
	var tmp: String = LB.DIR + "download.tmp"
	var r: Array = await _fetch(String(info["file"]), tmp)
	bar.visible = false
	if int(r[0]) != 200:
		DirAccess.remove_absolute(tmp)
		return _end(PR.tx("La descarga ha fallado. Prueba más tarde.", "The download failed. Try again later."))
	if not LB.install(man, sig, tmp, base):
		return _end(PR.tx("La actualización no es válida y no se ha instalado.", "The update isn't valid and wasn't installed."))
	_end(PR.tx("La versión %s está lista. Cierra el juego del todo y ábrelo otra vez.", "Version %s is ready. Close the game completely and open it again.") % String(info["ver"]))


func _process(_d: float) -> void:
	if state == "load" and req != null and float(info.get("size", 0)) > 0.0:
		bar.value = 100.0 * float(req.get_downloaded_bytes()) / float(info["size"])


func _end(msg: String) -> void:
	if quiet and state == "check":
		return queue_free()
	state = "end"
	yes.visible = false
	no.text = "OK"
	_say(PR.tx("Actualizaciones", "Updates"), msg)
	no.grab_focus.call_deferred()


func close() -> void:
	if state == "offer":
		asked = int(info["n"])
	if state == "load" and req != null:
		req.cancel_request()
		DirAccess.remove_absolute(LB.DIR + "download.tmp")
	queue_free()


func _say(a: String, b: String) -> void:
	title.text = a
	text.text = b
	text.visible = b != ""


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 4000
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(620, 0)
	cc.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	pc.add_child(v)
	title = _lab(v, 32, Color("#ffd33d"))
	text = _lab(v, 22, Color.WHITE)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 30)
	bar.visible = false
	v.add_child(bar)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	v.add_child(row)
	yes = _but(row, PR.tx("Descargar", "Download"), _download)
	yes.visible = false
	no = _but(row, PR.tx("Cancelar", "Cancel"), close)


func _lab(p: Node, fs: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return l


func _but(p: Node, t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(260, 58)
	b.pressed.connect(f)
	p.add_child(b)
	return b
