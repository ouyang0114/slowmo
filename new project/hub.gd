extends CanvasLayer

signal start_game
signal title_returned

enum PromptMode { NONE, START, TITLE }

const ICON_PAUSE := preload("res://art/ui_pause.png")
const ICON_PLAY := preload("res://art/ui_play.png")
const PROMPT_WIDTH := 200.0
const PROMPT_START_X := -40.0
const PROMPT_Y_START := 540.0
const PROMPT_Y_END := 720.0

@onready var hearts: HBoxContainer = $hearts
@onready var energy_bar: Control = $energy
@onready var energy_fill: ColorRect = $energy/fill
@onready var stamina_bar: Control = $stamina
@onready var stamina_fill: ColorRect = $stamina/fill
@onready var time_label: Label = $time
@onready var pause_btn: TextureButton = $pause
@onready var paused_label: Label = $paused
@onready var click_sfx: AudioStreamPlayer = $click_sfx
@onready var gameover_sfx: AudioStreamPlayer = $gameover_sfx
@onready var message: Label = $message
@onready var result: Label = $result
@onready var prompt: Label = $prompt
@onready var prompt_line: Control = $prompt_line
@onready var sweep: ColorRect = $prompt_line/sweep

var shown_seconds: int = -1
var resuming: bool = false
var prompt_mode: int = PromptMode.NONE
var breath_tween: Tween = null
var sweep_tween: Tween = null
var intro_tween: Tween = null


func _ready() -> void:
	message.modulate.a = 0.0
	intro_tween = create_tween()
	intro_tween.tween_property(message, "modulate:a", 1.0, 0.9)
	intro_tween.tween_callback(show_prompt)


func _process(_delta: float) -> void:
	var total := int(World.time)
	if total == shown_seconds:
		return
	shown_seconds = total
	time_label.text = _format_time(World.time)


func _format_time(sec: float) -> String:
	var total := int(sec)
	return "%02d:%02d" % [int(total / 60.0), total % 60]


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if not pause_btn.disabled:
			_on_pause_pressed()
		return

	if prompt_mode == PromptMode.NONE:
		return

	var fired := false
	if event is InputEventKey:
		fired = event.pressed and not event.echo
	elif event is InputEventMouseButton:
		fired = event.pressed

	if not fired:
		return

	if prompt_mode == PromptMode.TITLE:
		_return_to_title()
	else:
		_begin_from_prompt()


func _begin_from_prompt() -> void:
	click_sfx.play()
	hide_prompt()
	start_game.emit()


func _return_to_title() -> void:
	click_sfx.play()
	hide_prompt()
	result.hide()
	title_returned.emit()

	message.modulate.a = 0.0
	message.text = "SlowMo!"
	message.show()

	var fade := create_tween()
	fade.tween_property(message, "modulate:a", 1.0, 0.7)
	fade.tween_callback(show_prompt)


func show_prompt(mode: int = PromptMode.START) -> void:
	prompt_mode = mode

	var top := PROMPT_Y_END if mode == PromptMode.TITLE else PROMPT_Y_START
	prompt.offset_top = top
	prompt.offset_bottom = top + 52.0
	prompt_line.offset_top = top + 66.0
	prompt_line.offset_bottom = top + 67.0

	prompt.visible = true
	prompt_line.visible = true
	prompt.modulate.a = 0.0
	sweep.position.x = PROMPT_START_X

	var fade := create_tween()
	fade.tween_property(prompt, "modulate:a", 1.0, 0.6)
	fade.tween_callback(_loop_prompt)


func _loop_prompt() -> void:
	breath_tween = create_tween().set_loops()
	breath_tween.tween_property(prompt, "modulate:a", 0.35, 1.3).set_trans(Tween.TRANS_SINE)
	breath_tween.tween_property(prompt, "modulate:a", 1.0, 1.3).set_trans(Tween.TRANS_SINE)

	sweep_tween = create_tween().set_loops()
	sweep_tween.tween_interval(0.4)
	sweep_tween.tween_property(sweep, "position:x", PROMPT_WIDTH, 1.6).set_trans(Tween.TRANS_SINE)
	sweep_tween.tween_interval(0.9)


func hide_prompt() -> void:
	prompt_mode = PromptMode.NONE
	if intro_tween != null and intro_tween.is_valid():
		intro_tween.kill()
	prompt.visible = false
	prompt_line.visible = false
	if breath_tween != null and breath_tween.is_valid():
		breath_tween.kill()
	if sweep_tween != null and sweep_tween.is_valid():
		sweep_tween.kill()


func reset_timer() -> void:
	shown_seconds = -1
	time_label.text = "00:00"


func clear_pause() -> void:
	resuming = false
	get_tree().paused = false
	paused_label.visible = false
	pause_btn.texture_normal = ICON_PAUSE


func set_pause_enabled(enabled: bool) -> void:
	if resuming:
		return
	pause_btn.disabled = not enabled
	pause_btn.modulate.a = 0.75 if enabled else 0.22


func _on_pause_pressed() -> void:
	if resuming:
		return

	pause_btn.release_focus()
	click_sfx.play()

	var tree := get_tree()
	if not tree.paused:
		tree.paused = true
		pause_btn.texture_normal = ICON_PLAY
		paused_label.text = "PAUSED"
		paused_label.visible = true
		return

	_resume_with_countdown()


func _resume_with_countdown() -> void:
	resuming = true
	pause_btn.disabled = true

	for n in [3, 2, 1]:
		if not resuming:
			return
		paused_label.text = str(n)
		await get_tree().create_timer(1.0).timeout

	if not resuming:
		return

	get_tree().paused = false
	paused_label.visible = false
	pause_btn.texture_normal = ICON_PAUSE
	pause_btn.disabled = false
	pause_btn.modulate.a = 0.75
	resuming = false


func _on_pause_mouse_entered() -> void:
	if pause_btn.disabled:
		return
	pause_btn.modulate.a = 1.0


func _on_pause_mouse_exited() -> void:
	if pause_btn.disabled:
		return
	pause_btn.modulate.a = 0.75


func show_message(text) -> void:
	hide_prompt()
	result.hide()
	message.modulate.a = 1.0
	message.text = text
	message.show()
	$messageTimer.start()


func show_game_over(final_score: int, survive: float) -> void:
	result.hide()
	gameover_sfx.play()
	$messageTimer.stop()
	message.modulate.a = 1.0
	message.text = "GAME OVER"
	message.show()

	result.text = "SCORE %d    TIME %s" % [final_score, _format_time(survive)]
	result.show()

	await get_tree().create_timer(1.0).timeout
	show_prompt(PromptMode.TITLE)


func update_score(score: int) -> void:
	$score.text = str(score)


func update_life(life: int) -> void:
	for i in hearts.get_child_count():
		var heart := hearts.get_child(i) as Control
		var full_rect := heart.get_node("full") as TextureRect
		var empty_rect := heart.get_node("empty") as TextureRect
		var is_full := i < life
		full_rect.visible = is_full
		empty_rect.visible = not is_full


func update_energy(value: float, max_value: float, ready: bool) -> void:
	var ratio := 0.0 if max_value <= 0.0 else clampf(value / max_value, 0.0, 1.0)
	energy_fill.size.x = energy_bar.size.x * ratio
	energy_fill.color = Color(0.45, 0.85, 1.0, 1.0) if ready else Color(0.28, 0.55, 0.85, 0.9)


func update_stamina(value: float, max_value: float, ready: bool) -> void:
	var ratio := 0.0 if max_value <= 0.0 else clampf(value / max_value, 0.0, 1.0)
	stamina_fill.size.x = stamina_bar.size.x * ratio
	stamina_fill.color = Color(1.0, 0.82, 0.42, 1.0) if ready else Color(0.84, 0.62, 0.26, 0.75)


func _on_message_timer_timeout() -> void:
	$message.hide()
