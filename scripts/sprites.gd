extends RefCounted
# Shared lazy texture cache. Sprite atlases are packed once instead of imported twice.
static var archive: ZIPReader = null
static var skin_archive: ZIPReader = null
static var index: Dictionary = {}
static var skin_index: Dictionary = {}
static var cache: Dictionary = {}   # path -> texture, least recently used first
static var cache_bytes := 0
static var unpacked := 0            # how many pictures were unpacked so far (run log)
const CACHE_MAX := 128 * 1048576    # 64 pictures were too few: with more on screen each one was unpacked again every frame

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
	cache[path] = tex
	cache_bytes += _bytes(tex)
	while cache_bytes > CACHE_MAX and cache.size() > 64:
		var old: String = cache.keys()[0]
		cache_bytes -= _bytes(cache[old])
		cache.erase(old)
	return tex

static func _bytes(t: Texture2D) -> int:
	return t.get_width() * t.get_height() * 4

static func clear() -> void:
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
