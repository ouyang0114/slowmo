extends Area2D

const HEAL_AMOUNT := 1
const LIFETIME := 7.0
const WARN_TIME := 2.0

var life: float = LIFETIME


func _process(delta: float) -> void:
	life -= delta * World.speed_scale
	if life <= 0.0:
		queue_free()
		return

	if life < WARN_TIME:
		modulate.a = 0.3 + 0.7 * absf(sin(life * 9.0))


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player"):
		return

	var ok: bool = area.call("heal", HEAL_AMOUNT)
	if not ok:
		return

	area.call("play_pickup_sfx")
	queue_free()
