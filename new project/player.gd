extends Area2D

signal hit
signal energy_changed(value: float, max_value: float, ready: bool)
signal grazed(dash: bool)
signal healed(life: int)

@export_group("移动手感")
@export var max_speed: float = 650.0
@export var accel_time: float = 0.18
@export var brake_time: float = 0.15
@export var screen_margin: float = 36.0
@export var max_life: int = 3

@export_group("慢动作")
@export var energy_max: float = 20.0
@export var energy_start: float = 15.0
@export var energy_cost: float = 15.0
@export var slowmo_time: float = 5.0
@export var slowmo_scale: float = 0.2

@export_group("擦弹")
@export var graze_energy: float = 2.0

@export_group("冲刺")
@export var stamina_max: float = 100.0
@export var stamina_full_time: float = 5.0
@export var dash_distance: float = 384.0
@export var dash_time: float = 0.2
@export var dash_slowmo_time: float = 2.0
@export var dash_refund: float = 0.5

@onready var wudiTimer: Timer = $wudiTimer
@onready var graze_fx: Sprite2D = $graze_fx
@onready var graze_sfx: AudioStreamPlayer = $graze_sfx
@onready var comboTimer: Timer = $comboTimer
@onready var hit_fx: CPUParticles2D = $hit_fx
@onready var hit_sfx: AudioStreamPlayer = $hit_sfx
@onready var slowmo_fx: Sprite2D = $slowmo_fx
@onready var slowmo_sfx: AudioStreamPlayer = $slowmo_sfx
@onready var pickup_sfx: AudioStreamPlayer = $pickup_sfx
@onready var dash_sfx: AudioStreamPlayer = $dash_sfx

const DASH_SETTLE := 0.1
const GHOST_TEX := preload("res://art/player_circle.png")

var life: int = 3
var alive: bool = false
var energy: float = 20.0
var slowmo_left: float = 0.0
var slowmo_phantom: float = 0.0
var slowmo_phantom_rate: float = 0.0
var stamina: float = 0.0
var dashing: bool = false
var dash_left: float = 0.0
var dash_settle: float = 0.0
var dash_dir := Vector2.ZERO
var dash_grazed: bool = false
var ghost_cd: float = 0.0
var armed: bool = false
var input_lock: float = 0.0
var graze_combo: int = 0
var graze_tween: Tween = null
var slowmo_tween: Tween = null
var real_velocity := Vector2.ZERO
var screen_size := Vector2(1920, 1080)


func _ready() -> void:
	screen_size = get_viewport_rect().size
	get_viewport().size_changed.connect(_on_viewport_resized)
	hide()


func _on_viewport_resized() -> void:
	screen_size = get_viewport_rect().size


func _physics_process(delta: float) -> void:
	if not alive:
		return

	_update_slowmo(delta)
	_update_stamina(delta)
	_update_dash(delta)

	if dashing:
		_clamp_to_screen()
		return

	var dir := Input.get_vector("left", "right", "up", "down")

	if Input.is_action_just_pressed("dash") and dir != Vector2.ZERO and stamina >= stamina_max:
		_start_dash(dir)
		return

	var target := dir * max_speed

	var accel := max_speed / maxf(accel_time, 0.001)
	var brake := max_speed / maxf(brake_time, 0.001)
	var rate := accel if dir != Vector2.ZERO else brake

	real_velocity = real_velocity.move_toward(target, rate * delta)

	position += real_velocity * delta
	_clamp_to_screen()


func _update_stamina(delta: float) -> void:
	if not armed:
		return
	if stamina >= stamina_max:
		stamina = stamina_max
		return
	stamina = minf(stamina_max, stamina + (stamina_max / stamina_full_time) * delta)


func _start_dash(dir: Vector2) -> void:
	dashing = true
	dash_left = dash_time
	dash_settle = 0.0
	dash_grazed = false
	ghost_cd = 0.0
	dash_dir = dir.normalized()
	stamina = 0.0
	real_velocity = dash_dir * (dash_distance / dash_time)
	dash_sfx.play()


func _update_dash(delta: float) -> void:
	if dashing:
		var step := minf(delta, dash_left)
		position += dash_dir * (dash_distance / dash_time) * step
		dash_left -= step

		ghost_cd -= step
		if ghost_cd <= 0.0:
			ghost_cd = dash_time / 6.0
			_spawn_ghost()

		if dash_left <= 0.0:
			dashing = false
			dash_left = 0.0
			dash_settle = DASH_SETTLE
			real_velocity = dash_dir * max_speed
		return

	if dash_settle <= 0.0:
		return

	dash_settle -= delta
	if dash_settle > 0.0:
		return

	dash_settle = 0.0
	if dash_grazed:
		dash_grazed = false
		_start_free_slowmo(dash_slowmo_time)


func _spawn_ghost() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = GHOST_TEX
	ghost.top_level = true
	add_child(ghost)
	ghost.global_position = global_position
	ghost.modulate = Color(0.47, 0.92, 0.84, 0.38)

	var fade := create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, 0.3)
	fade.tween_callback(ghost.queue_free)


func _start_free_slowmo(duration: float) -> void:
	if slowmo_left > 0.0:
		slowmo_left += duration
	else:
		slowmo_left = duration
		slowmo_phantom = 0.0
		slowmo_phantom_rate = 0.0
	World.speed_scale = slowmo_scale
	_slowmo_feedback()


func _update_slowmo(delta: float) -> void:
	if input_lock > 0.0:
		input_lock -= delta

	if slowmo_left > 0.0:
		slowmo_left -= delta
		slowmo_phantom = maxf(0.0, slowmo_phantom - slowmo_phantom_rate * delta)
		if slowmo_left <= 0.0:
			slowmo_left = 0.0
			slowmo_phantom = 0.0
			slowmo_phantom_rate = 0.0
			World.speed_scale = 1.0
		return

	if Input.is_action_just_pressed("jineng"):
		try_slowmo()


func try_slowmo() -> bool:
	if not armed or input_lock > 0.0 or slowmo_left > 0.0 or energy < energy_cost:
		return false
	energy -= energy_cost
	slowmo_left = slowmo_time
	slowmo_phantom = energy_cost
	slowmo_phantom_rate = energy_cost / slowmo_time
	World.speed_scale = slowmo_scale
	_emit_energy()
	_slowmo_feedback()
	return true


func get_energy_display() -> float:
	return minf(energy + slowmo_phantom, energy_max)


func _slowmo_feedback() -> void:
	slowmo_sfx.play()

	if slowmo_tween != null and slowmo_tween.is_valid():
		slowmo_tween.kill()

	slowmo_fx.visible = true
	slowmo_fx.modulate.a = 0.9
	slowmo_fx.scale = Vector2(0.55, 0.55)

	slowmo_tween = create_tween()
	slowmo_tween.set_parallel(true)
	slowmo_tween.tween_property(slowmo_fx, "scale", Vector2(2.2, 2.2), 0.55)
	slowmo_tween.tween_property(slowmo_fx, "modulate:a", 0.0, 0.55)


func play_pickup_sfx() -> void:
	pickup_sfx.play()


func add_energy(amount: float) -> void:
	energy = clampf(energy + amount, 0.0, energy_max)
	_emit_energy()


func heal(amount: int) -> bool:
	if life >= max_life:
		return false
	life = mini(life + amount, max_life)
	healed.emit(life)
	return true


func _emit_energy() -> void:
	var shown := get_energy_display()
	energy_changed.emit(shown, energy_max, shown >= energy_cost)


func _clamp_to_screen() -> void:
	var lo := Vector2.ONE * screen_margin
	var hi := screen_size - lo
	if position.x < lo.x or position.x > hi.x:
		real_velocity.x = 0.0
	if position.y < lo.y or position.y > hi.y:
		real_velocity.y = 0.0
	position = position.clamp(lo, hi)


func _on_body_entered(body: Node2D) -> void:
	if not alive or wudiTimer.time_left > 0.0:
		return

	if body.is_in_group("mobs"):
		body.queue_free()

	life -= 1
	graze_combo = 0
	hit_fx.restart()
	hit_fx.emitting = true
	hit_sfx.play()
	hit.emit()
	if life <= 0:
		_die()
		return
	modulate.a = 0.35
	wudiTimer.start()


func _on_wudi_timer_timeout() -> void:
	modulate.a = 1.0


func _on_graze_body_exited(body: Node2D) -> void:
	if not alive or wudiTimer.time_left > 0.0:
		return
	if not is_instance_valid(body) or body.is_queued_for_deletion():
		return
	if not body.is_in_group("mobs"):
		return
	if body.has_meta("grazed"):
		return

	var in_dash := dashing or dash_settle > 0.0
	if World.speed_scale < 1.0 and not in_dash:
		return

	body.set_meta("grazed", true)
	add_energy(graze_energy)
	grazed.emit(in_dash)
	_graze_feedback()

	if in_dash:
		dash_grazed = true
		stamina = maxf(stamina, stamina_max * dash_refund)


func _graze_feedback() -> void:
	graze_combo = mini(graze_combo + 1, 8)
	comboTimer.start()

	graze_sfx.pitch_scale = 1.0 + float(graze_combo - 1) * 0.07
	graze_sfx.play()

	if graze_tween != null and graze_tween.is_valid():
		graze_tween.kill()

	graze_fx.visible = true
	graze_fx.modulate.a = 0.95
	graze_fx.scale = Vector2(0.55, 0.55)

	graze_tween = create_tween()
	graze_tween.set_parallel(true)
	graze_tween.tween_property(graze_fx, "scale", Vector2(1.4, 1.4), 0.25)
	graze_tween.tween_property(graze_fx, "modulate:a", 0.0, 0.25)


func _on_combo_timer_timeout() -> void:
	graze_combo = 0


func _die() -> void:
	alive = false
	real_velocity = Vector2.ZERO
	slowmo_left = 0.0
	World.speed_scale = 1.0
	hide()


func start(pos: Vector2) -> void:
	wudiTimer.stop()
	comboTimer.stop()
	graze_combo = 0
	graze_fx.visible = false
	graze_fx.modulate.a = 0.0
	hit_fx.emitting = false
	slowmo_fx.visible = false
	slowmo_fx.modulate.a = 0.0
	position = pos
	real_velocity = Vector2.ZERO
	life = max_life
	alive = true
	armed = false
	input_lock = 0.0
	energy = energy_start
	slowmo_left = 0.0
	slowmo_phantom = 0.0
	slowmo_phantom_rate = 0.0
	stamina = 0.0
	dashing = false
	dash_left = 0.0
	dash_settle = 0.0
	ghost_cd = 0.0
	dash_grazed = false
	World.speed_scale = 1.0
	show()
	modulate.a = 1.0
	_emit_energy()


func begin_play() -> void:
	armed = true
	input_lock = 1.0
