
extends Area2D

@export var speed: float = 280.0
@export var damage: float = 10.0
@export var lifetime: float = 4.0

var direction: Vector2 = Vector2.LEFT


func _ready() -> void:
	await get_tree().create_timer(lifetime).timeout

	if is_inside_tree():
		queue_free()


func set_direction(value: Variant) -> void:
	if value is Vector2:
		direction = value.normalized()

	elif value is int or value is float:
		var horizontal := signf(float(value))

		if is_zero_approx(horizontal):
			horizontal = -1.0

		direction = Vector2(horizontal, 0)

	if direction == Vector2.ZERO:
		direction = Vector2.LEFT

	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)

		queue_free()
