extends RigidBody2D

@export var speed_min: float = 400.0
@export var speed_max: float = 500.0
@export var homing_time: float = 6.0

@onready var sprite: Sprite2D = $Sprite2D

var speed: float = 450.0
var player = null
var homing: bool = true
var elapsed: float = 0.0
var base_velocity: Vector2 = Vector2.ZERO


func _ready() -> void:
	can_sleep = false
	linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	speed = randf_range(speed_min, speed_max)
	player = get_tree().get_first_node_in_group("player")


func _physics_process(delta: float) -> void:
	if homing:
		elapsed += delta
		if elapsed >= homing_time or not is_instance_valid(player) or not player.alive:
			homing = false
		else:
			var dir: Vector2 = player.global_position - global_position
			if dir != Vector2.ZERO:
				dir = dir.normalized()
				base_velocity = dir * speed
				sprite.rotation = dir.angle()

	linear_velocity = base_velocity * World.speed_scale


func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
