class_name GristPickup
extends Node2D
## One piece of Grist lying on the ground. Collected once by clicking it.

const CLICK_RADIUS := 16.0

var grist_type := "build"
var collected := false
var sprite: Sprite2D


func setup(type: String, start: Vector2, rest: Vector2, animate: bool = true) -> void:
	grist_type = type
	z_index = 100
	sprite = Sprite2D.new()
	sprite.texture = Grist.get_icon(type)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(0.1, 0.1)
	add_child(sprite)
	if animate:
		position = start
		var tw := create_tween()
		tw.tween_property(self, "position", rest, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		position = rest


func hit_test(point: Vector2) -> bool:
	return not collected and point.distance_to(position + Vector2(0, -2)) <= CLICK_RADIUS


## Returns true the first time only.
func collect() -> bool:
	if collected:
		return false
	collected = true
	GristInventory.add(grist_type, 1)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sprite, "scale", Vector2(3.2, 3.2), 0.16)
	tw.tween_property(self, "modulate:a", 0.0, 0.16)
	tw.tween_property(self, "position:y", position.y - 12, 0.16)
	tw.chain().tween_callback(queue_free)
	return true
