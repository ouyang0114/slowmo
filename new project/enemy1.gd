extends RigidBody2D

var base_velocity: Vector2 = Vector2.ZERO


func _ready() -> void:
	linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	linear_damp = 0.0


func _physics_process(_delta: float) -> void:
	linear_velocity = base_velocity * World.speed_scale


func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
