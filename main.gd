extends Node

const PICKUP_SCENE := preload("res://new project/pickup_energy.tscn")
const HEART_SCENE := preload("res://new project/pickup_heart.tscn")

const ENEMY1_INTERVAL := 0.7
const ENEMY1_MIN_INTERVAL := 0.15
const HARDER_STEP := 3.0
const HARDER_RATE := 0.95
const ENEMY2_FIRST_DELAY := 30.0
const ENEMY2_INTERVAL := 10.0
const PICKUP_FIRST_DELAY := 30.0
const PICKUP_INTERVAL := 15.0
const HEART_FIRST_DELAY := 60.0
const HEART_INTERVAL := 60.0
const PICKUP_DELAY_AFTER_SKILL := 5.0
const GRAZE_SCORE := 5
const DASH_GRAZE_SCORE := 10


class Spawner:
	var next: float
	var delay: float = 0.0

	func _init(first_delay: float) -> void:
		next = first_delay

@export var enemy1_scene: PackedScene
@export var enemy2_scene: PackedScene

@onready var player = $player
@onready var hub = $Hub
@onready var spawn_point: PathFollow2D = $enemy1Path2D/enemy1PathFollow2D

var score: int = 0
var running: bool = false

var enemy1_interval: float = ENEMY1_INTERVAL
var enemy1_cd: float = ENEMY1_INTERVAL
var harder_cd: float = HARDER_STEP
var enemy2_cd: float = ENEMY2_FIRST_DELAY
var energy_spawner := Spawner.new(PICKUP_FIRST_DELAY)
var heart_spawner := Spawner.new(HEART_FIRST_DELAY)


func _ready() -> void:
	hub.start_game.connect(new_game)
	hub.title_returned.connect(_on_title_returned)
	player.energy_changed.connect(_on_energy_changed)
	player.grazed.connect(_on_player_grazed)
	player.healed.connect(_on_player_healed)


func _process(delta: float) -> void:
	if not running:
		return

	var dt := delta * World.speed_scale

	enemy1_cd -= dt
	if enemy1_cd <= 0.0:
		_spawn_enemy1()
		enemy1_cd = enemy1_interval

	harder_cd -= dt
	if harder_cd <= 0.0:
		harder_cd = HARDER_STEP
		enemy1_interval = maxf(ENEMY1_MIN_INTERVAL, enemy1_interval * HARDER_RATE)

	enemy2_cd -= dt
	if enemy2_cd <= 0.0:
		_spawn_enemy2_pair()
		enemy2_cd = ENEMY2_INTERVAL

	_tick_item(energy_spawner, dt, PICKUP_INTERVAL, _spawn_energy)
	_tick_item(heart_spawner, dt, HEART_INTERVAL, _spawn_heart)

	var shown: float = player.get_energy_display()
	hub.update_energy(shown, player.energy_max, shown >= player.energy_cost)
	hub.update_stamina(player.stamina, player.stamina_max, player.stamina >= player.stamina_max)


func _tick_item(state: Spawner, dt: float, interval: float, spawner: Callable) -> void:
	if state.delay > 0.0:
		if World.speed_scale < 1.0:
			return
		state.delay -= dt
		if state.delay <= 0.0:
			state.delay = 0.0
			spawner.call()
		return

	if World.time < state.next:
		return

	state.next += interval
	if World.speed_scale < 1.0:
		state.delay = PICKUP_DELAY_AFTER_SKILL
	else:
		spawner.call()


func new_game() -> void:
	score = 0
	running = false
	World.reset()
	get_tree().call_group("mobs", "queue_free")
	get_tree().call_group("pickups", "queue_free")
	_reset_spawns()
	hub.clear_pause()
	hub.reset_timer()
	hub.set_pause_enabled(false)
	player.start($Marker2D.position)
	$startTimer.start()
	hub.update_score(score)
	hub.update_life(player.life)
	hub.update_stamina(player.stamina, player.stamina_max, false)
	hub.show_message("Get Ready")


func _reset_spawns() -> void:
	enemy1_interval = ENEMY1_INTERVAL
	enemy1_cd = ENEMY1_INTERVAL
	harder_cd = HARDER_STEP
	enemy2_cd = ENEMY2_FIRST_DELAY
	energy_spawner.next = PICKUP_FIRST_DELAY
	energy_spawner.delay = 0.0
	heart_spawner.next = HEART_FIRST_DELAY
	heart_spawner.delay = 0.0


func game_over() -> void:
	running = false
	World.stop()
	$scoreTimer.stop()
	$startTimer.stop()
	hub.set_pause_enabled(false)
	hub.show_game_over(score, World.time)


func _on_start_timer_timeout() -> void:
	running = true
	World.start()
	$scoreTimer.start()
	hub.set_pause_enabled(true)
	player.begin_play()


func _spawn_enemy1() -> void:
	var enemy = enemy1_scene.instantiate()
	var edge := _random_edge()
	enemy.position = edge.global_position
	var direction := edge.rotation + PI / 2.0
	direction += randf_range(-PI / 4.0, PI / 4.0)
	enemy.rotation = direction
	enemy.base_velocity = Vector2(randf_range(450.0, 750.0), 0.0).rotated(direction)
	add_child(enemy)


func _spawn_enemy2_pair() -> void:
	for _i in 2:
		_spawn_enemy2()


func _spawn_enemy2() -> void:
	var pos := _random_edge().global_position
	for _i in 8:
		if pos.distance_to(player.global_position) >= 400.0:
			break
		pos = _random_edge().global_position

	var enemy: RigidBody2D = enemy2_scene.instantiate()
	enemy.position = pos
	add_child(enemy)


func _spawn_energy() -> void:
	_spawn_item(PICKUP_SCENE)


func _spawn_heart() -> void:
	_spawn_item(HEART_SCENE)


func _spawn_item(scene: PackedScene) -> void:
	var size := get_viewport().get_visible_rect().size
	var margin := 120.0
	var pos := _random_point(size, margin)
	for _i in 8:
		if pos.distance_to(player.global_position) >= 240.0:
			break
		pos = _random_point(size, margin)

	var item = scene.instantiate()
	item.position = pos
	add_child(item)


func _random_point(size: Vector2, margin: float) -> Vector2:
	return Vector2(
		randf_range(margin, size.x - margin),
		randf_range(margin, size.y - margin)
	)


func _random_edge() -> PathFollow2D:
	spawn_point.progress_ratio = randf()
	return spawn_point


func _on_title_returned() -> void:
	score = 0
	World.reset()
	hub.update_score(0)
	hub.update_life(player.max_life)
	hub.update_energy(player.energy_max, player.energy_max, true)
	hub.update_stamina(0.0, player.stamina_max, false)
	hub.reset_timer()


func _on_player_grazed(dash: bool) -> void:
	score += DASH_GRAZE_SCORE if dash else GRAZE_SCORE
	hub.update_score(score)


func _on_energy_changed(value: float, max_value: float, ready: bool) -> void:
	hub.update_energy(value, max_value, ready)


func _on_player_hit() -> void:
	hub.update_life(player.life)
	if player.life <= 0:
		game_over()


func _on_player_healed(life: int) -> void:
	hub.update_life(life)


func _on_score_timer_timeout() -> void:
	score += 1
	hub.update_score(score)
