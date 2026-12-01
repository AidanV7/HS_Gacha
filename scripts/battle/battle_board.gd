extends Node2D

const TILE_W := 64.0
const TILE_H := 32.0
const MOVE_SPEED := 140.0

const CHARACTER_SPRITES := {
	"john": "res://combat assets/sprites/frames/john.tres",
	"rose": "res://combat assets/sprites/frames/rose.tres",
	"imp": "res://combat assets/sprites/frames/imp.tres",
	"archer-kind": "res://combat assets/sprites/frames/bask.tres",
	"basilisk": "res://combat assets/sprites/frames/bask.tres",
	"lusus brute": "res://combat assets/sprites/frames/ogre.tres",
	"ogre": "res://combat assets/sprites/frames/ogre.tres",
}

# Set true for any sprite sheet drawn facing LEFT by default
const LEFT_FACING_SPRITES := {
	"imp": true,
	"archer-kind": true,
	"basilisk": true,
	"lusus brute": true,
	"ogre": true,
}

# Use Vector2(0.5, 0.5) for 128x128 sheets, or Vector2(1.0, 1.0) for 64x64 (or larger-looking bosses)
const CHARACTER_SCALES := {
	"john": Vector2(0.5, 0.5),
	"rose": Vector2(0.5, 0.5),
	"imp": Vector2(0.5, 0.5),
	"archer-kind": Vector2(0.5, 0.5),
	"basilisk": Vector2(0.5, 0.5),
	"lusus brute": Vector2(0.5, 0.5),
	"ogre": Vector2(0.5, 0.5),
}

# Right-click your explosion and fireball .tres files -> Copy Path and paste them here if named differently
const VFX_SPRITES := {
	"rose_explosion": "res://combat assets/sprites/frames/explosion.tres",
	"fireball": "res://combat assets/sprites/frames/fireball.tres",
}

const BASILISK_PROJECTILE_CONFIG := {
	"type": "projectile",
	"projectile_vfx": "fireball",
	"spawn_offset": Vector2(18.0, -22.0), # +X = in front of sprite, -Y = higher up
	"projectile_faces_left": true,        # Change to false if your fireball art points RIGHT
	"projectile_speed": 360.0,
	"impact_vfx": "",                     # Optional separate impact .tres key
	"scale": Vector2(0.5, 0.5),
}

# Melee units (John, Imp, Ogre/Lusus Brute) do not need an entry here
const ATTACK_EFFECTS := {
	"rose": {
		"type": "attack_impact",
		"impact_vfx": "rose_explosion",
		"fallback_attacker_anim": "explosion", # Also checks inside rose.tres if no separate file exists
		"impact_offset": Vector2(0.0, 0.0),
		"scale": Vector2(0.5, 0.5),
	},
	"archer-kind": BASILISK_PROJECTILE_CONFIG,
	"basilisk": BASILISK_PROJECTILE_CONFIG,
}

const DEFAULT_SPRITE_SCALE := Vector2(1.0, 1.0)
const LABEL_Y_OFFSET := -68.0

var battle: Node2D

var previous_player_tile := Vector2i(-999, -999)
var previous_player_health := -1
var previous_enemy_state := ""
var previous_character := ""
var previous_turn_state := ""
var previous_highlight_state := ""

var sprite_container: Node2D
var vfx_container: Node2D
var player_sprite: AnimatedSprite2D
var enemy_sprites: Dictionary = {}
var loaded_frames: Dictionary = {}
var loaded_vfx: Dictionary = {}

var unit_tiles: Dictionary = {}
var move_tweens: Dictionary = {}
var animating_units: Dictionary = {}


func _ready() -> void:
	add_to_group("battle_board")


func setup(battle_scene: Node2D) -> void:
	battle = battle_scene
	position = Vector2.ZERO
	add_to_group("battle_board")

	if not is_instance_valid(sprite_container):
		sprite_container = Node2D.new()
		sprite_container.name = "CharacterSprites"
		sprite_container.y_sort_enabled = true
		add_child(sprite_container)

	if not is_instance_valid(vfx_container):
		vfx_container = Node2D.new()
		vfx_container.name = "VFXContainer"
		vfx_container.z_index = 10
		add_child(vfx_container)

	if is_instance_valid(battle):
		previous_player_tile = battle.get("player_tile")
		previous_player_health = int(battle.get("player_health"))
		previous_enemy_state = get_enemy_state()
		previous_character = str(battle.get("selected_character"))
		previous_turn_state = "%s:%d" % [str(battle.get("is_player_turn")), int(battle.get("active_enemy_index"))]
		previous_highlight_state = get_highlight_state()
		_sync_character_sprites()


func _process(_delta: float) -> void:
	if not is_instance_valid(battle):
		return

	var current_player_tile: Vector2i = battle.get("player_tile")
	var current_player_health := int(battle.get("player_health"))
	var current_enemy_state := get_enemy_state()
	var current_character := str(battle.get("selected_character"))
	var current_turn_state := "%s:%d" % [str(battle.get("is_player_turn")), int(battle.get("active_enemy_index"))]
	var current_highlight_state := get_highlight_state()

	var needs_redraw := false

	if current_player_tile != previous_player_tile:
		previous_player_tile = current_player_tile
		needs_redraw = true

	if current_player_health != previous_player_health:
		previous_player_health = current_player_health
		needs_redraw = true

	if current_enemy_state != previous_enemy_state:
		previous_enemy_state = current_enemy_state
		needs_redraw = true

	if current_character != previous_character:
		previous_character = current_character
		needs_redraw = true

	if current_turn_state != previous_turn_state:
		previous_turn_state = current_turn_state
		needs_redraw = true

	if current_highlight_state != previous_highlight_state:
		previous_highlight_state = current_highlight_state
		needs_redraw = true

	if needs_redraw:
		_sync_character_sprites()

	if needs_redraw or not move_tweens.is_empty():
		queue_redraw()


func get_highlight_state() -> String:
	if not is_instance_valid(battle):
		return ""

	return "%s:%s:%s:%s:%s" % [
		str(battle.get("move_mode")),
		str(battle.get("attack_mode")),
		str(battle.get("selected_tile")),
		str(battle.get("selected_enemy_index")),
		str(battle.get("player_moved"))
	]


func get_enemy_state() -> String:
	if not is_instance_valid(battle):
		return ""

	var enemy_list: Array = battle.get("enemies")
	var state := ""

	for enemy in enemy_list:
		if not enemy.has("unit"):
			continue

		var unit = enemy["unit"]

		if not is_instance_valid(unit):
			continue

		var tile: Vector2i = enemy.get("tile", Vector2i.ZERO)
		var health := int(unit.get("health"))
		var max_health := int(unit.get("max_health"))

		state += "%s:%d:%d:%s|" % [
			str(tile),
			health,
			max_health,
			str(unit.is_alive())
		]

	return state


func show_damage_number(tile: Vector2i, amount: int, is_critical: bool = false, target_is_player: bool = false) -> void:
	var popup := Label.new()
	popup.text = ("-" if target_is_player else "-") + str(amount)
	if is_critical:
		popup.text = "CRITICAL! -" + str(amount)

	popup.position = tile_center(tile) + Vector2(-55, -88)
	popup.size = Vector2(110, 30)
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup.z_index = 100
	popup.add_theme_font_size_override("font_size", 22 if is_critical else 18)
	popup.add_theme_color_override(
		"font_color",
		Color("#ff626f") if target_is_player else (Color("#ffd166") if is_critical else Color("#ffffff"))
	)
	popup.add_theme_color_override("font_outline_color", Color("#17121e"))
	popup.add_theme_constant_override("outline_size", 5)
	add_child(popup)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "position:y", popup.position.y - 42.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "modulate:a", 0.0, 0.75).set_delay(0.12)
	tween.chain().tween_callback(popup.queue_free)


func show_hit_flash(tile: Vector2i, flash_color: Color = Color.WHITE) -> void:
	var flash := Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(20):
		var angle := TAU * float(i) / 20.0
		points.append(Vector2(cos(angle), sin(angle)) * 17.0)

	flash.polygon = points
	flash.position = tile_center(tile) + Vector2(0, -19)
	flash.color = Color(flash_color.r, flash_color.g, flash_color.b, 0.75)
	flash.z_index = 20
	add_child(flash)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(flash, "scale", Vector2(1.7, 1.7), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(flash, "color:a", 0.0, 0.22)
	tween.chain().tween_callback(flash.queue_free)


func show_heavy_strike_effect(tile: Vector2i) -> void:
	var center := tile_center(tile) + Vector2(0, -20)

	# Large impact ring.
	var ring := Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(16):
		var angle := TAU * float(i) / 16.0
		points.append(Vector2(cos(angle), sin(angle)) * 22.0)

	ring.polygon = points
	ring.position = center
	ring.color = Color("#ffd166")
	ring.z_index = 35
	add_child(ring)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(2.2, 2.2), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "color:a", 0.0, 0.32)
	tween.chain().tween_callback(ring.queue_free)

	# Short impact rays around the target.
	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var ray := Line2D.new()
		ray.width = 4.0
		ray.default_color = Color("#fff0a6")
		ray.z_index = 36
		ray.add_point(center + Vector2(cos(angle), sin(angle)) * 12.0)
		ray.add_point(center + Vector2(cos(angle), sin(angle)) * 30.0)
		add_child(ray)

		var ray_tween := create_tween()
		ray_tween.tween_property(ray, "modulate:a", 0.0, 0.24)
		ray_tween.tween_callback(ray.queue_free)


func show_double_strike_effect(tile: Vector2i) -> void:
	var center := tile_center(tile) + Vector2(0, -20)

	for slash_index in range(2):
		var slash := Line2D.new()
		slash.width = 5.0
		slash.default_color = Color("#b9e7ff")
		slash.z_index = 38
		var offset := -8.0 if slash_index == 0 else 8.0
		slash.add_point(center + Vector2(-24, 12 + offset))
		slash.add_point(center + Vector2(0, -12 + offset))
		slash.add_point(center + Vector2(24, 12 + offset))
		add_child(slash)

		var tween := create_tween()
		tween.tween_interval(float(slash_index) * 0.12)
		tween.tween_property(slash, "modulate:a", 0.0, 0.22)
		tween.tween_callback(slash.queue_free)


func show_life_steal_effect(from_tile: Vector2i, to_tile: Vector2i, heal_amount: int) -> void:
	var start := tile_center(from_tile) + Vector2(0, -22)
	var finish := tile_center(to_tile) + Vector2(0, -22)

	var orb := Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(8):
		var angle := TAU * float(i) / 8.0
		points.append(Vector2(cos(angle), sin(angle)) * 7.0)

	orb.polygon = points
	orb.position = start
	orb.color = Color("#ff526d")
	orb.z_index = 45
	add_child(orb)

	var trail := Line2D.new()
	trail.width = 4.0
	trail.default_color = Color("#ff7890")
	trail.z_index = 44
	trail.add_point(start)
	trail.add_point(start)
	add_child(trail)

	var tween := create_tween()
	tween.tween_method(
		func(progress: float) -> void:
			var current := start.lerp(finish, progress)
			current.y -= sin(progress * PI) * 34.0
			orb.position = current
			trail.set_point_position(1, current),
		0.0,
		1.0,
		0.42
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		orb.queue_free()
		trail.queue_free()
		show_heal_number(to_tile, heal_amount)
	)


func show_heal_number(tile: Vector2i, amount: int) -> void:
	var popup := Label.new()
	popup.text = "+%d HP" % amount
	popup.position = tile_center(tile) + Vector2(-55, -92)
	popup.size = Vector2(110, 30)
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup.z_index = 100
	popup.add_theme_font_size_override("font_size", 19)
	popup.add_theme_color_override("font_color", Color("#79f0a0"))
	popup.add_theme_color_override("font_outline_color", Color("#17121e"))
	popup.add_theme_constant_override("outline_size", 5)
	add_child(popup)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "position:y", popup.position.y - 38.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "modulate:a", 0.0, 0.7