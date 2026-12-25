extends RefCounted
# Shared lazy texture cache. Sprite atlases are packed once instead of imported twice.
static var archive: ZIPReader = null
static var skin_archive: ZIPReader = null
static var index: Dictionary = {}
static var skin_index: Dictionary = {}
static var cache: Dictionary = {}   # path -> texture, least recently used first
static var cache_bytes := 0
static var unpacked := 0            # how many pictures were unpacked so far (run log)
const CACHE_MAX := 192 * 1048576    # a late run uses about 150 MB (attack pictures are the big ones); with less they were unpacked again and again
# Background unpacking: the worker reads its own copy of the zip, the main thread only uploads the result (pump)
static var jobs: Dictionary = {}    # path -> task id
static var done: Array = []         # [path, Image or null]
static var mx := Mutex.new()        # guards done
static var zip_mx := Mutex.new()    # guards the worker's readers
static var bg: Dictionary = {}      # zip path -> ZIPReader

static func ready_archive() -> bool:
	if archive == null:
		archive = ZIPReader.new()
		if archive.open("res://data/sprites.zip") != OK:
			archive = null
			return false
		for file in archive.get_files():
			index[file] = true
	return true

static func exists(path: String) -> bool:
	if path.contains("/k-"):
		if skin_archive == null:
			if not FileAccess.file_exists("res://data/skins.zip"):
				return false
			skin_archive = ZIPReader.new()
			if skin_archive.open("res://data/skins.zip") != OK:
				skin_archive = null
				return false
			for file in skin_archive.get_files():
				skin_index[file] = true
		return skin_index.has(path.trim_prefix("res://"))
	return ready_archive() and index.has(path.trim_prefix("res://"))

static func texture(path: String) -> Texture2D:
	if cache.has(path):
		var hit: Texture2D = cache[path]
		cache.erase(path)
		cache[path] = hit   # used again: moves to the end
		return hit
	if not exists(path):
		return null
	var img := Image.new()
	var reader: ZIPReader = skin_archive if path.contains("/k-") else archive
	if img.load_png_from_buffer(reader.read_file(path.trim_prefix("res://"))) != OK:
		return null
	var tex := ImageTexture.create_from_image(img)
	unpacked += 1
	_store(path, tex)
	return tex

static func _store(path: String, tex: Texture2D) -> void:
	if cache.has(path):
		return
	cache[path] = tex
	cache_bytes += _bytes(tex)
	while cache_bytes > CACHE_MAX and cache.size() > 64:
		var old: String = cache.keys()[0]
		cache_bytes -= _bytes(cache[old])
		cache.erase(old)

# True if the picture is ready to use; otherwise it starts unpacking in the background
static func ready(path: String) -> bool:
	if cache.has(path):
		return true
	if not jobs.has(path) and exists(path):
		jobs[path] = WorkerThreadPool.add_task(_unpack.bind(path))
	return false

static func _unpack(path: String) -> void:
	var zip: String = "res://data/skins.zip" if path.contains("/k-") else "res://data/sprites.zip"
	zip_mx.lock()
	if not bg.has(zip):
		var z := ZIPReader.new()
		bg[zip] = z if z.open(zip) == OK else null
	var data: PackedByteArray = bg[zip].read_file(path.trim_prefix("res://")) if bg[zip] != null else PackedByteArray()
	zip_mx.unlock()
	var img := Image.new()
	var ok: bool = not data.is_empty() and img.load_png_from_buffer(data) == OK
	mx.lock()
	done.append([path, img if ok else null])
	mx.unlock()

# Once per frame: hands over at most n finished pictures
static func pump(n: int = 2) -> void:
	while n > 0 and not jobs.is_empty():
		mx.lock()
		var r: Array = done.pop_front() if not done.is_empty() else []
		mx.unlock()
		if r.is_empty():
			return
		WorkerThreadPool.wait_for_task_completion(int(jobs[r[0]]))
		jobs.erase(r[0])
		if r[1] != null:
			_store(String(r[0]), ImageTexture.create_from_image(r[1]))
		n -= 1

static func _finish_jobs() -> void:
	for p in jobs:
		WorkerThreadPool.wait_for_task_completion(int(jobs[p]))
	jobs.clear()
	done.clear()
	for z in bg:
		if bg[z] != null:
			bg[z].close()
	bg.clear()

static func _bytes(t: Texture2D) -> int:
	return t.get_width() * t.get_height() * 4

static func clear() -> void:
	_finish_jobs()
	cache.clear()
	cache_bytes = 0
	index.clear()
	skin_index.clear()
	if archive != null:
		archive.close()
	archive = null
	if skin_archive != null:
		skin_archive.close()
	skin_archive = null
