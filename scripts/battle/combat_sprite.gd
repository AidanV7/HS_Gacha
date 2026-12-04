class_name CombatSprite
extends Node2D
## Plays idle / move / attack / hit / death from gameplay events.
## Looping base (idle or move) is always there; one-shot actions are queued so
## nothing cuts an attack in half.

signal death_finished

var anim: AnimatedSprite2D
var frames: SpriteFrames
var base := "idle"
var queue: Array[String] = []
var playing_shot := ""
var dead := false
var sprite_height := 64.0
var move_tween: Tween


func setup(data: Dictionary) -> void:
	frames = data["frames"]
	anim = AnimatedSprite2D.new()
	anim.sprite_frames = frames
	anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anim.animation_finished.connect(_on_finished)
	add_child(anim)
	var fh := float(data.get("frame_h", 64))
	var s: float = float(data.get("height", 64.0)) / fh
	anim.scale = Vector2(s, s)
	sprite_height = float(data.get("height", 64.0))
	# Feet at the node origin.
	anim.offset = Vector2(0, -fh * 0.5)
	_play_base()


func _has(name: String) -> bool:
	return frames.has_animation(name) and frames.get_frame_count(name) > 0


func _play_base() -> void:
	if dead:
		return
	var name := base if _has(base) else "idle"
	if _has(name):
		anim.play(name)


func set_base(name: String) -> void:
	base = name
	if playing_shot == "":
		_play_base()


## action: "attack", "hit", "death"
func play_action(action: String) -> void:
	if dead:
		return
	if action == "death":
		queue.clear()
		dead = true
		if playing_shot != "":
			# let the running animation end, then die
			queue.append("death")
			return
		_start_death()
		return
	queue.append(action)
	if playing_shot == "":
		_next_shot()


func _next_shot() -> void:
	if queue.is_empty():
		playing_shot = ""
		_play_base()
		return
	var action: String = queue.pop_front()
	if action == "death":
		_start_death()
		return
	if _has(action):
		playing_shot = action
		anim.play(action)
	else:
		if action == "hit":
			_flash()
		_next_shot()


func _flash() -> void:
	var tw := create_tween()
	tw.tween_property(anim, "modulate", Color(1.8, 0.6, 0.6), 0.06)
	tw.tween_property(anim, "modulate", Color.WHITE, 0.14)


func _start_death() -> void:
	dead = true
	if _has("death"):
		playing_shot = "death"
		anim.play("death")
	elif _has("hit"):
		playing_shot = "death"
		anim.play("hit")
	else:
		_fade_out()


func _on_finished() -> void:
	if playing_shot == "death":
		_fade_out()
	else:
		_next_shot()


func _fade_out() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func():
		visible = false
		death_finished.emit())


func is_busy() -> bool:
	return playing_shot != ""


## Slide to a new world position; plays "move" while sliding.
func move_to(target: Vector2, duration: float = 0.3, then_action: String = "") -> void:
	if move_tween != null and move_tween.is_valid():
		move_tween.kill()
	if position.distance_to(target) < 1.0:
		position = target
		if then_action != "":
			play_action(then_action)
		return
	set_base("move")
	move_tween = create_tween()
	move_tween.tween_property(self, "position", target, duration)
	move_tween.tween_callback(func():
		set_base("idle")
		if then_action != "":
			play_action(then_action))
