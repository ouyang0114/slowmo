extends Node

var speed_scale: float = 1.0
var time: float = 0.0
var ticking: bool = false


func _process(delta: float) -> void:
	if ticking:
		time += delta * speed_scale


func start() -> void:
	time = 0.0
	ticking = true


func stop() -> void:
	ticking = false


func reset() -> void:
	time = 0.0
	ticking = false
