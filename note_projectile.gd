
extends Area2D

@export var speed: float = 600.0
@export var damage: int = 15

var direction: float = 1.0
var has_hit: bool = false

func set_direction(new_direction: float) -> void:
	direction = sign(new_direction)

func _physics_process(delta: float) -> void:
	global_position.x += direction * speed * delta

func _on_body_entered(body: Node2D) -> void:
	if has_hit:
		return

	has_hit = true

	if body.has_method("take_damage"):
		body.take_damage(damage,"normal")

	queue_free()
