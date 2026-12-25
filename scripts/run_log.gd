extends Node
# Run log: measures speed and balance during a run so problems can be fixed with real numbers from the device.
# main.gd calls mark() after each block of its _process; everything else is sampled here. Only game time is measured
# (not pauses or card choices). The last runs are kept in user://runlog/ and copied from the summary or Settings.
# Contains no names or codes: device, settings, Pokemon, build and numbers.

const SI = preload("res://scripts/stat_info.gd")
const SV = preload("res://scripts/save_data.gd")
const SPR = preload("res://scripts/sprites.gd")
const DIR := "user://runlog/"
const KEEP := 3
const MAX_ROWS := 120     # when full, neighbouring rows are joined and each row covers twice the time
const MAX_SPIKES := 40
const MAX_EVENTS := 260
const SPIKE_MS := 50.0

var m                     # main.gd
var rows: Array = []
var cur := {}
var span := 10.0          # seconds of play per row
var spikes: Array = []
var events: Array = []
var groups: Array = []    # block names in the order they appear
var frame := {}           # microseconds per block in this frame
var t0 := 0               # start of main._process
var t_mark := 0
var t_nodes := 0
var t_pre := 0
var t_post := 0
var prev0 := 0            # start of the previous measured frame
var live := false
var sec_t := 0.0
var save_t := 0.0
var last_hp := -1.0
var hurt_now := 0.0
var bosses := {}
var seen := {"items": "", "moves": "", "stats": {}, "revives": -1, "god": false, "rift": false, "event": "", "time": -1.0, "level": 0}
var done := false
var rotated := false
var unp0 := 0
var started := ""


func _init() -> void:
	process_priority = 100000   # after every other node, so its time marks the end of all _process calls


func _ready() -> void:
	started = Time.get_datetime_string_from_system(true)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	RenderingServer.frame_pre_draw.connect(_pre)
	RenderingServer.frame_post_draw.connect(_post)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_pre)
	RenderingServer.frame_post_draw.disconnect(_post)
	if not done and m.player != null:
		_close_row()   # left without finishing
	save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		prev0 = 0
		save()


func _pre() -> void:
	t_pre = Time.get_ticks_usec()


func _post() -> void:
	t_post = Time.get_ticks_usec()


# ---- called by main.gd ----
func begin(playing: bool) -> void:
	var now: int = Time.get_ticks_usec()
	if live and prev0 > 0 and playing:
		_close_frame(now)
	live = playing and not done
	prev0 = now if live else 0
	t0 = now
	t_mark = now
	frame.clear()


func mark(name: String) -> void:
	var now: int = Time.get_ticks_usec()
	frame[name] = int(frame.get(name, 0)) + now - t_mark
	t_mark = now


func hurt(raw: float, real: float) -> void:
	_row()
	cur["hits"] += 1
	cur["raw"] += raw
	cur["hurt"] += real
	hurt_now += real


func got(kind: String) -> void:
	_row()
	cur["got"][kind] = int(cur["got"].get(kind, 0)) + 1


func finish() -> void:
	if not done:
		event("END died=%s kills=%d" % [m.player.dead and not m.timeup, m.kills])
		_close_row()
		done = true
		save()


func event(s: String) -> void:
	if events.size() < MAX_EVENTS:
		events.append("%s %s" % [_clock(m.run_time), s])


# ---- measuring ----
func _process(delta: float) -> void:
	t_nodes = Time.get_ticks_usec()
	if not live or m.player == null:
		return
	_row()
	var hp: float = m.player.hp
	if last_hp >= 0.0:
		cur["heal"] += maxf(0.0, hp - last_hp + hurt_now)
	last_hp = hp
	hurt_now = 0.0
	cur["hpmin"] = minf(cur["hpmin"], 100.0 * maxf(0.0, hp) / maxf(1.0, m.player.max_hp))
	sec_t -= delta
	if sec_t <= 0.0:
		sec_t = 1.0
		_second()
	save_t += delta
	if save_t > 60.0:
		save_t = 0.0
		save()
		prev0 = 0   # writing the file must not count as a slow frame


func _row() -> void:
	if not cur.is_empty():
		return
	cur = {"t": m.run_time, "ft": m.fight_t(), "n": 0, "ms": 0.0, "worst": 0.0, "s33": 0, "s50": 0, "g": {}, "c": {}, "cn": 0, "hits": 0, "raw": 0.0, "hurt": 0.0,
		"heal": 0.0, "hpmin": 100.0, "dmg0": _dmg(), "dmg": 0.0, "k0": m.kills, "kills": 0, "got": {}, "lv": 0, "len": 0.0}


# One finished frame: from the start of main._process to the start of the next one
func _close_frame(now: int) -> void:
	_row()
	var ms: float = float(now - prev0) / 1000.0
	if ms > 3000.0:
		return   # the app was in the background
	var main_us: int = t_mark - t0
	if t_pre < t_nodes or t_post < t_pre:   # nothing was drawn in this frame
		t_pre = t_nodes
		t_post = t_nodes
	var g: Dictionary = frame.duplicate()
	g["nodes"] = maxi(0, t_nodes - t_mark)              # _process of every other node
	g["draw"] = maxi(0, t_pre - t_nodes)                # _draw callbacks
	g["render"] = maxi(0, t_post - t_pre)               # handing the frame to the GPU
	g["wait"] = maxi(0, now - t_post)                   # waiting for the GPU or the frame limit
	for k in g:
		if not groups.has(k):
			groups.append(k)
		cur["g"][k] = int(cur["g"].get(k, 0)) + int(g[k])
	cur["n"] += 1
	cur["ms"] += ms
	cur["worst"] = maxf(cur["worst"], ms)
	cur["s33"] += 1 if ms > 34.0 else 0
	cur["s50"] += 1 if ms > SPIKE_MS else 0
	if ms > SPIKE_MS and (spikes.size() < MAX_SPIKES or ms > float(spikes[-1][0])):
		var top := ""
		var best := 0
		for k in frame:
			if int(frame[k]) > best:
				best = int(frame[k])
				top = k
		spikes.append([ms, "%s %.0fms main=%.1f(%s %.1f) nodes=%.1f draw=%.1f render=%.1f wait=%.1f en=%d orb=%d fx=%d" % [_clock(m.run_time), ms, main_us / 1000.0, top, best / 1000.0,
			g["nodes"] / 1000.0, g["draw"] / 1000.0, g["render"] / 1000.0, g["wait"] / 1000.0, m.enemies.size(), m.orbs.size(), m.fx.get_child_count()]])
		spikes.sort_custom(func(a, b): return a[0] > b[0])
		if spikes.size() > MAX_SPIKES:
			spikes.pop_back()
	if m.fight_t() - float(cur["ft"]) >= span:
		_close_row()


func _second() -> void:
	var vp: RID = get_viewport().get_viewport_rid()
	var ehp := 0.0
	var edmg := 0.0
	var en := 0
	for e in m.enemies:
		if e.dead:
			continue
		var id: int = e.get_instance_id()
		if e.boss or e.legend:
			if not bosses.has(id):
				bosses[id] = [String(e.enemy_name), m.fight_t()]
				event("BOSS %s hp=%d dmg=%.1f" % [e.enemy_name, int(e.max_hp), e.dmg])
		else:
			en += 1
			ehp += e.max_hp
			edmg += e.dmg
	var here := {}
	for e in m.enemies:
		if not e.dead:
			here[e.get_instance_id()] = true
	for id in bosses.keys():
		if not here.has(id):
			event("boss gone: %s after %ds" % [bosses[id][0], int(m.fight_t() - float(bosses[id][1]))])
			bosses.erase(id)
	var unp: int = SPR.unpacked - unp0 if unp0 > 0 else 0   # pictures unpacked during this second
	unp0 = maxi(1, SPR.unpacked)
	var c: Dictionary = {"unpack": unp, "texmb": SPR.cache_bytes / 1048576.0, "enemies": m.enemies.size(), "bullets": m.bullets.size(), "ebullets": m.ebullets.size(), "orbs": m.orbs.size(), "fields": m.fields.size(), "hazards": m.hazards.size(),
		"fx": m.fx.get_child_count(), "parts": m.pfx.parts.size() + m.pfx.sprs.size(), "nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "mem": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"vram": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		"gpu": RenderingServer.viewport_get_measured_render_time_gpu(vp), "rcpu": RenderingServer.viewport_get_measured_render_time_cpu(vp), "fxload": m.fx_load * 100.0,
		"ehp": ehp / maxf(1.0, en), "edmg": edmg / maxf(1.0, en)}
	for k in c:
		cur["c"][k] = float(cur["c"].get(k, 0.0)) + float(c[k])
	cur["cn"] += 1
	if m._clock_held() != bool(seen["rift"]):
		seen["rift"] = m._clock_held()
		event("rift fight starts, clock stops" if seen["rift"] else "rift fight over, clock runs again")
	if m.event_id != String(seen["event"]):
		seen["event"] = m.event_id
		event("event: %s" % (m.event_id if m.event_id != "" else "over"))
	# build changes
	var its: String = ",".join([m.item, m.item2, m.item3, m.item4].filter(func(x): return String(x) != ""))
	if its != seen["items"]:
		event("items: " + its)
		seen["items"] = its
	var mv: String = " ".join(m.player.moves.map(func(x): return "%s:%d%s" % [x["id"], int(x["lvl"]), "*" if bool(x.get("evolved", false)) else ""]))
	if mv != seen["moves"]:
		event("moves: " + mv)
		seen["moves"] = mv
	# Dev menu use, so a log with skipped time or no damage can be read correctly
	if m.dev_god != bool(seen["god"]):
		seen["god"] = m.dev_god
		event("DEV no damage: %s" % ("on" if m.dev_god else "off"))
	if float(seen["time"]) >= 0.0 and m.run_time - float(seen["time"]) > 20.0:
		event("DEV clock jumped from %s" % _clock(float(seen["time"])))
	seen["time"] = m.run_time
	if m.player.level - int(seen["level"]) >= 8 and int(seen["level"]) > 0:
		event("level jumped from %d to %d" % [int(seen["level"]), m.player.level])
	seen["level"] = m.player.level
	if m.revives != int(seen["revives"]):
		event("revives left: %d" % m.revives)
		seen["revives"] = m.revives


func _close_row() -> void:
	if cur.is_empty() or int(cur["n"]) == 0:
		return
	cur["dmg"] = maxf(0.0, _dmg() - float(cur["dmg0"]))
	cur["kills"] = m.kills - int(cur["k0"])
	cur["lv"] = m.player.level
	cur["maxhp"] = m.player.max_hp
	cur["len"] = maxf(0.1, m.fight_t() - float(cur["ft"]))
	var st: Dictionary = m.stat_lv
	if st.hash() != (seen["stats"] as Dictionary).hash() and rows.size() % 6 == 0:
		seen["stats"] = st.duplicate()
		event("cards: " + " ".join(st.keys().map(func(k): return "%s%d" % [k, int(st[k])])))
		event("stats: " + _stats())
	rows.append(cur)
	cur = {}
	if rows.size() >= MAX_ROWS:
		var half: Array = []
		for i in range(0, rows.size() - 1, 2):
			half.append(_join(rows[i], rows[i + 1]))
		rows = half
		span *= 2.0


static func _join(a: Dictionary, b: Dictionary) -> Dictionary:
	var o: Dictionary = a.duplicate(true)
	for k in ["n", "ms", "s33", "s50", "cn", "hits", "raw", "hurt", "heal", "dmg", "kills", "len"]:
		o[k] += b[k]
	for d in ["g", "c", "got"]:
		for k in b[d]:
			o[d][k] = o[d].get(k, 0) + b[d][k]
	o["worst"] = maxf(a["worst"], b["worst"])
	o["hpmin"] = minf(a["hpmin"], b["hpmin"])
	o["lv"] = b["lv"]
	o["maxhp"] = b["maxhp"]
	return o


func _dmg() -> float:
	var s := 0.0
	for k in m.run_dmg:
		s += float(m.run_dmg[k])
	return s


func _stats() -> String:
	var n: Dictionary = SI.nums(m)
	return " ".join(n.keys().map(func(k): return "%s=%s" % [k, String.num(float(n[k]), 2)]))


static func _clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


# ---- text ----
func text() -> String:
	var out: Array = []
	var dx: int = int(SV.run_dex)
	var set_d: Dictionary = SV.d["settings"]
	var scr: Vector2i = DisplayServer.window_get_size()
	out.append("PKS RUN LOG 1 | %s UTC | game %s" % [started, load("res://scripts/updater.gd").APP_VERSION])
	out.append("device %s | %s %s | screen %dx%d %.0fHz | gpu %s | cores %d" % [OS.get_model_name(), OS.get_name(), OS.get_version(), scr.x, scr.y, DisplayServer.screen_get_refresh_rate(), RenderingServer.get_video_adapter_name(), OS.get_processor_count()])
	out.append("settings fps_cap=%s quality=%s perf=%s fov=%s adaptive=%s text=%s" % [set_d.get("fps_cap"), set_d.get("quality"), set_d.get("perf"), set_d.get("fov"), set_d.get("adaptive"), set_d.get("text_sz")])
	out.append("run mode=%s difficulty=%d dex=%d stars=%d mods=%s dev=%s" % [m.mode, m.diff, dx, load("res://scripts/prestige.gd").stars(dx), m.mods, m.dev_god or m.dev_speed != 1.0])
	out.append("upgrades %s" % JSON.stringify(SV.d["pup"].get(str(dx), {})))
	out.append("end %s level %d kills %d | %s" % [_clock(m.run_time), m.player.level, m.kills, _stats()])
	var src: Array = m.run_dmg.keys()
	src.sort_custom(func(a, b): return float(m.run_dmg[a]) > float(m.run_dmg[b]))
	out.append("damage by source: " + ", ".join(src.slice(0, 16).map(func(k): return "%s %d (%d kills)" % [k, int(m.run_dmg[k]), int(m.run_kills_by.get(k, 0))])))
	out.append("")
	out.append("[SPEED] ms per frame, averages per row; min=time in run")
	var gs: Array = groups.filter(func(g): return rows.any(func(r): return float(r["g"].get(g, 0)) / maxf(1.0, r["n"]) >= 50.0))   # leave out blocks that never reach 0.05 ms
	var cs := ["enemies", "bullets", "ebullets", "orbs", "fields", "hazards", "fx", "parts", "nodes", "draws", "mem", "vram", "gpu", "rcpu", "fxload", "unpack", "texmb"]
	out.append("min,fps,worst,>34ms,>50ms," + ",".join(gs) + "," + ",".join(cs))
	for r in rows:
		var n: float = maxf(1.0, r["n"])
		var cn: float = maxf(1.0, r["cn"])
		var l: Array = [_clock(r["t"]), "%.0f" % (1000.0 * n / maxf(1.0, r["ms"])), "%.0f" % r["worst"], str(r["s33"]), str(r["s50"])]
		for g in gs:
			l.append("%.1f" % (float(r["g"].get(g, 0)) / n / 1000.0))
		for c in cs:
			var v: float = float(r["c"].get(c, 0.0)) / cn
			l.append("%.1f" % v if ["gpu", "rcpu", "unpack"].has(c) else "%.0f" % v)
		out.append(",".join(l))
	out.append("")
	out.append("[BALANCE] per second unless noted; raw=damage before protection, hpmin=lowest health %, ehp/edmg=average normal enemy")
	out.append("min,lv,maxhp,hpmin,hits/min,raw,hurt,heal,dps,kills/min,ehp,edmg,pickups")
	for r in rows:
		var ln: float = maxf(0.1, r["len"])
		var cn2: float = maxf(1.0, r["cn"])
		out.append(",".join([_clock(r["t"]), str(r["lv"]), "%.0f" % r["maxhp"], "%.0f" % r["hpmin"], "%.0f" % (60.0 * r["hits"] / ln), "%.1f" % (r["raw"] / ln), "%.1f" % (r["hurt"] / ln), "%.1f" % (r["heal"] / ln),
			"%.0f" % (r["dmg"] / ln), "%.0f" % (60.0 * r["kills"] / ln), "%.0f" % (float(r["c"].get("ehp", 0.0)) / cn2), "%.1f" % (float(r["c"].get("edmg", 0.0)) / cn2),
			" ".join(r["got"].keys().map(func(k): return "%s%d" % [k, int(r["got"][k])]))]))
	out.append("")
	out.append("[SLOWEST FRAMES]")
	for s in spikes:
		out.append(s[1])
	out.append("")
	out.append("[EVENTS]")
	out.append_array(events)
	return "\n".join(out) + "\n"


func save() -> void:
	if m == null or m.player == null or rows.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	if not rotated:
		rotated = true
		for i in range(KEEP - 1, 0, -1):
			if FileAccess.file_exists(DIR + "%d.txt" % i):
				DirAccess.rename_absolute(DIR + "%d.txt" % i, DIR + "%d.txt" % (i + 1))
	var f := FileAccess.open(DIR + "1.txt", FileAccess.WRITE)
	if f != null:
		f.store_string(text())


# The saved logs, newest first
static func read(count: int) -> String:
	var out := ""
	for i in range(1, count + 1):
		if FileAccess.file_exists(DIR + "%d.txt" % i):
			out += FileAccess.get_file_as_string(DIR + "%d.txt" % i) + "\n"
	return out
