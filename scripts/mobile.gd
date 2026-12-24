extends RefCounted
# Ajustes propios de movil (iPhone / iPad / Android): vibracion segun el evento, fotogramas por segundo y ahorro de bateria.

const SV = preload("res://scripts/save_data.gd")

# evento -> [milisegundos, fuerza 0-1]. En iPad no hay motor de vibracion: el sistema lo ignora.
const HAPTIC := {
	"dash": [14, 0.35],
	"pick": [16, 0.4],
	"level": [24, 0.5],
	"hurt": [35, 0.55],
	"hurt_big": [70, 0.95],
	"boss": [120, 0.8],
	"evolve": [90, 0.7],
	"revive": [160, 1.0],
	"death": [260, 1.0],
}
# Un evento fuerte puede cortar a uno flojo, pero no al reves (si no, un golpe tapa el aviso del jefe).
const HAPTIC_GAP := 0.07
static var _until := 0.0
static var _force := 0.0
static var last := ""      # ultimo evento emitido (pruebas)
static var count := 0

# Fotogramas: 0 = maximo de la pantalla (120 en ProMotion), 60, 30 = ahorro de bateria.
const FPS_OPTS := [30, 60, 0]


static func is_ios() -> bool:
	return OS.has_feature("ios")


static func haptic(ev: String) -> bool:
	if not HAPTIC.has(ev) or not bool(SV.setting("vibration")):
		return false
	var ms: int = int(HAPTIC[ev][0])
	var k: float = float(HAPTIC[ev][1])
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _until and k <= _force:
		return false
	_until = now + float(ms) / 1000.0 + HAPTIC_GAP
	_force = k
	last = ev
	count += 1
	Input.vibrate_handheld(ms, k)
	return true


static func fps_cap() -> int:
	SV.ensure()
	var v: int = int(SV.d["settings"].get("fps_cap", 0))
	return v if FPS_OPTS.has(v) else 0


static func battery() -> bool:
	return fps_cap() == 30


static func apply_fps() -> void:
	Engine.max_fps = fps_cap()


# El juego baja los efectos solo cuando los FPS caen por debajo de un minimo pensado para 60.
# Con el limite a 30 ese minimo baja a la mitad; si no, creeria siempre que va a tirones.
static func fps_scale() -> float:
	return 0.5 if battery() else 1.0
