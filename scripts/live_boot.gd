extends Node
# Small updates (.pck) without reinstalling the app. FIRST autoload: it loads the newest one before anything else opens,
# so this file must NOT preload anything (that would keep the old version of that file in memory).
# An update cannot change this file or project.godot: those need a new IPA.
# Updates are made by .github/workflows/update.yml and offered by live_ui.gd.
#
# user://live/state.json: base (IPA build number), cur and prev ({n, ver, file, man, sig}), ok (cur has started fine once), tries, bad ([n]).

const DIR := "user://live/"
const MAX_TRIES := 2      # starts in a row that never reach the menu before going back to the previous version
# Only files signed with the private key are accepted (GitHub secret UPDATE_SIGNING_KEY)
const PUB := """-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA7mdeSqB/BNWoy4W7H+hz
lSrwv9gGD6TnDQ5h3HT12revvlyHsXHv878CNVT31zDEgjVcEQ8hAXWWdR7CoPmC
8sQ1MQ5rwcwtcdmM67C9+QmmSJW1r3Gudy89twXXSAoGGwRCHZRn8HzBk5OrA8ep
siAyizz6ujY60wS1ur2vwvNSUP3XCk19JzTPGRj6zH4+ECiB9Yvk5fxDVPVje5JR
c+//Obs2vGHfKyVLRKmlHcCvlqKvKxKAB0m76LFGmX7SxcVXK3RT0YjwXHKsAr+B
7c/56NAbpWhjjKkFq1CV5kdUUsPkgdhJQXCYLDiZ7Yu49JBEJz53Mfsn+BC45Jad
3QIDAQAB
-----END PUBLIC KEY-----
"""

static var active := {}   # the update in use
static var key := PUB     # tests use another one


# ios.yml puts these two settings into the IPA. Without them there are no updates: PC, Android or a local build.
static func base() -> String:
	return String(ProjectSettings.get_setting("application/config/update_base", ""))


static func url() -> String:
	return String(ProjectSettings.get_setting("application/config/update_url", ""))


static func enabled() -> bool:
	return base() != "" and url().begins_with("http")


func _init() -> void:
	if enabled():
		boot(base())


static func load_state() -> Dictionary:
	if FileAccess.file_exists(DIR + "state.json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string(DIR + "state.json"))
		if j is Dictionary:
			return j
	return {}


static func save_state(st: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(DIR + "state.tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(st))
	f.close()
	return DirAccess.rename_absolute(DIR + "state.tmp", DIR + "state.json") == OK


# The update notice, if its signature is good and it is meant for this IPA; otherwise {}
static func read_manifest(man: PackedByteArray, sig: PackedByteArray, for_base: String) -> Dictionary:
	var k := CryptoKey.new()
	if man.is_empty() or sig.is_empty() or k.load_from_string(key, true) != OK:
		return {}
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(man)
	if not Crypto.new().verify(HashingContext.HASH_SHA256, h.finish(), sig, k):
		return {}
	var j = JSON.parse_string(man.get_string_from_utf8())
	if not (j is Dictionary) or String(j.get("base", "")) != for_base or int(j.get("n", 0)) <= 0:
		return {}
	return j


static func _good(e: Dictionary, for_base: String) -> bool:
	if e.is_empty():
		return false
	var m: Dictionary = read_manifest(Marshalls.base64_to_raw(String(e["man"])), Marshalls.base64_to_raw(String(e["sig"])), for_base)
	var p: String = DIR + String(e["file"])
	return not m.is_empty() and FileAccess.file_exists(p) and FileAccess.get_sha256(p) == String(m["sha256"])


static func boot(for_base: String) -> void:
	active = {}
	var st: Dictionary = load_state()
	if st.is_empty():
		return
	if String(st.get("base", "")) != for_base:
		wipe()   # new IPA: it already contains every earlier update
		return
	while not (st.get("cur", {}) as Dictionary).is_empty():
		var cur: Dictionary = st["cur"]
		var failed: bool = not bool(st.get("ok", false)) and int(st.get("tries", 0)) >= MAX_TRIES
		if not failed and _good(cur, for_base):
			if not bool(st.get("ok", false)):
				st["tries"] = int(st.get("tries", 0)) + 1
				if not save_state(st):
					return   # the attempt cannot be recorded, so do not risk it
			if ProjectSettings.load_resource_pack(DIR + String(cur["file"]), true):
				active = cur
				Engine.set_meta("live_ver", String(cur["ver"]))
				return
		if failed:
			var bad: Array = st.get("bad", [])
			bad.append(int(cur["n"]))
			st["bad"] = bad
		st["cur"] = st.get("prev", {})
		st["prev"] = {}
		st["ok"] = true
		st["tries"] = 0
		save_state(st)


# The menu came up, so this version can be trusted
static func confirm() -> void:
	if active.is_empty():
		return
	var st: Dictionary = load_state()
	if not (st.get("cur", {}) as Dictionary).is_empty() and int(st["cur"]["n"]) == int(active["n"]) and not bool(st.get("ok", false)):
		st["ok"] = true
		st["tries"] = 0
		save_state(st)


# Number of the newest installed update (even if it still needs a restart)
static func have_n() -> int:
	var cur: Dictionary = load_state().get("cur", {})
	return int(cur.get("n", 0))


static func wanted(m: Dictionary) -> bool:
	return not m.is_empty() and int(m["n"]) > have_n() and not (load_state().get("bad", []) as Array).any(func(x): return int(x) == int(m["n"]))


# Gets the download ready for the next start. false: it was not valid and is deleted.
static func install(man: PackedByteArray, sig: PackedByteArray, tmp: String, for_base: String) -> bool:
	var m: Dictionary = read_manifest(man, sig, for_base)
	if not wanted(m) or FileAccess.get_sha256(tmp) != String(m["sha256"]):
		DirAccess.remove_absolute(tmp)
		return false
	var file := "update-%d.pck" % int(m["n"])
	if DirAccess.rename_absolute(tmp, DIR + file) != OK:
		return false
	var st: Dictionary = load_state()
	if bool(st.get("ok", false)) and not (st.get("cur", {}) as Dictionary).is_empty():
		st["prev"] = st["cur"]
	st["cur"] = {"n": int(m["n"]), "ver": String(m["ver"]), "file": file, "man": Marshalls.raw_to_base64(man), "sig": Marshalls.raw_to_base64(sig)}
	st["base"] = for_base
	st["ok"] = false
	st["tries"] = 0
	if not save_state(st):
		return false
	var keep := [file, String((st.get("prev", {}) as Dictionary).get("file", "")), String(active.get("file", "")), "state.json"]
	for f in DirAccess.get_files_at(DIR):
		if not keep.has(f):
			DirAccess.remove_absolute(DIR + f)
	return true


static func wipe() -> void:
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + f)
