class_name SpriteLoader
extends RefCounted
## Builds SpriteFrames from a spritesheet at res://assets/enemies/<key>.png.
## Default layout: rows = idle, move, attack, hit (add "death" as a 5th row),
## square frames (frame width = frame height = sheet height / rows).
## If a sheet does not follow that, add an entry to OVERRIDES.

const FOLDER := "res://assets/enemies/"
const DEFAULT_ROWS := ["idle", "move", "attack", "hit"]
const LOOPING := ["idle", "move"]

# key: {"rows": [...], "frame_w": int, "frame_h": int, "fps": float, "height": px on screen}
const OVERRIDES := {
	# "imp": {"rows": ["idle", "move", "attack", "hit", "death"], "frame_w": 64, "frame_h": 64},
}

static var _cache: Dictionary = {}


static func key_candidates(display_name: String) -> Array[String]:
	var full := display_name.to_lower().strip_edges()
	var snake := ""
	for ch in full:
		snake += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	var result: Array[String] = [snake]
	var first := snake.split("_")[0]
	if first != snake:
		result.append(first)
	return result


static func load_frames(display_name: String) -> Dictionary:
	## Returns {"frames": SpriteFrames, "height": float} or {} when no sheet exists.
	if _cache.has(display_name):
		return _cache[display_name]
	var result := {}
	for key in key_candidates(display_name):
		var path := FOLDER + key + ".png"
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex != null:
				result = _build(tex, OVERRIDES.get(key, {}))
				break
	_cache[display_name] = result
	return result


static func _build(tex: Texture2D, cfg: Dictionary) -> Dictionary:
	var rows: Array = cfg.get("rows", DEFAULT_ROWS)
	var sheet_w := tex.get_width()
	var sheet_h := tex.get_height()
	var frame_h: int = int(cfg.get("frame_h", sheet_h / rows.size()))
	var frame_w: int = int(cfg.get("frame_w", frame_h))
	var cols := maxi(1, sheet_w / frame_w)
	var fps: float = float(cfg.get("fps", 8.0))
	var img: Image = tex.get_image()

	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for r in range(rows.size()):
		var anim := str(rows[r])
		frames.add_animation(anim)
		frames.set_animation_speed(anim, fps)
		frames.set_animation_loop(anim, LOOPING.has(anim))
		var added := 0
		for c in range(cols):
			var region := Rect2i(c * frame_w, r * frame_h, frame_w, frame_h)
			if region.end.y > sheet_h:
				break
			if img != null and _is_empty(img, region):
				continue
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(region)
			frames.add_frame(anim, atlas)
			added += 1
		if added == 0:
			frames.remove_animation(anim)
	return {"frames": frames, "height": float(cfg.get("height", 64.0)), "frame_h": frame_h}


static func _is_empty(img: Image, region: Rect2i) -> bool:
	for y in range(region.position.y, region.end.y, 2):
		for x in range(region.position.x, region.end.x, 2):
			if img.get_pixel(x, y).a > 0.02:
				return false
	return true
