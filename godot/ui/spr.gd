# 픽셀 그림(웹 sprites.js 의 SPR)을 이름으로 불러요. 그림은 prototype/scripts/export_sprites.ts 가 PNG로 뽑아 assets/sprites 에 넣어요.
# 이름은 JS 경로를 점으로 이은 것: SPR.rock[2] → "rock.2", SPR.icons.kCandle → "icons.kCandle", SPR.minerBy.miner → "minerBy.miner"
# 그림을 고치면 웹 sprites.js 를 고치지 말고 PNG를 바로 고쳐요(옮긴 뒤에는 Godot 쪽이 기준). 다시 뽑으면 덮어써요.
class_name Spr
extends RefCounted

const DIR := "res://assets/sprites/"
static var _list = null
static var _cache := {}

static func _manifest() -> Dictionary:
	if _list == null:
		var f := FileAccess.get_file_as_string(DIR + "sprites.json")
		_list = JSON.parse_string(f) if f != "" else {}
		if _list == null: _list = {}
	return _list

static func has(name: String) -> bool:
	return _manifest().has(name)

# 그림 텍스처. 없으면 null
static func tex(name: String) -> Texture2D:
	if _cache.has(name): return _cache[name]
	var m := _manifest()
	var key := name
	if m.has(name) and m[name].size() > 2 and m[name][2] is Dictionary and m[name][2].has("same"): key = m[name][2].same
	var t: Texture2D = null
	if ResourceLoader.exists(DIR + key + ".png"): t = load(DIR + key + ".png")
	_cache[name] = t
	return t

# 그림에 덧붙은 값(예: handFlat 의 wrist). 없으면 def
static func extra(name: String, k: String, def = null):
	var m := _manifest()
	if not m.has(name) or m[name].size() < 3 or not (m[name][2] is Dictionary): return def
	return m[name][2].get(k, def)

# 점 크기를 지키며 키운 그림 한 장(TextureRect). scale 은 정수배(2 = 24×24 → 48×48)
static func rect(name: String, scale: float = 2.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(name)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if r.texture != null: r.custom_minimum_size = r.texture.get_size() * scale
	r.size = r.custom_minimum_size
	return r
