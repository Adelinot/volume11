
extends RigidBody2D

@export var energy_value: float = 10.0

@onready var pickup_area: Area2D = $PickupArea
@onready var sprite = $AnimatedSprite2D

func _ready() -> void:
	sprite.play("glow")
	

func _on_pickup_area_body_entered(body: Node2D) -> void:
	if body.has_method("gain_energy"):
		body.gain_energy(energy_value)
		queue_free()
