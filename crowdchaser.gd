
extends CharacterBody2D

@export var player: CharacterBody2D
@export var energy_orb_scene: PackedScene

@export var speed: float = 110.0
@export var acceleration: float = 500.0
@export var stop_distance: float = 30.0

@export var attack_range: float = 45.0
@export var attack_vertical_range: float = 40.0
@export var attack_damage: float = 15.0
@export var attack_cooldown: float = 0.8

@export var maxhealth: float = 30.0

var health: float
var is_dead: bool = false
var attack_timer: float = 0.0
var facing_direction: float = 1.0
var flash_tween: Tween

@onready var visual_pivot: Node2D = $VisualPivot
@onready var sprite: AnimatedSprite2D = $VisualPivot/Sprite


func _ready() -> void:
	sprite.material = sprite.material.duplicate()
	health = maxhealth
	sprite.play("default")


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	# Gravity
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	else:
		velocity.y = 0.0

	attack_timer = maxf(attack_timer - delta, 0.0)

	if player != null and is_instance_valid(player):
		var dx = player.global_position.x - global_position.x
		var dy = player.global_position.y - global_position.y

		# Face player
		if dx != 0:
			facing_direction = sign(dx)
			visual_pivot.scale.x = facing_direction

		# Chase
		if absf(dx) > stop_distance:
			velocity.x = move_toward(velocity.x,facing_direction * speed,acceleration * delta)
		else:
			velocity.x = move_toward(velocity.x,0.0,acceleration * delta)

		# Attack only when close horizontally and vertically
		if absf(dx) <= attack_range and absf(dy) <= attack_vertical_range:
			if attack_timer <= 0:
				attack_player()

	else:
		velocity.x = move_toward(velocity.x,0.0,acceleration * delta)

	move_and_slide()


func attack_player() -> void:
	if player.has_method("take_damage"):
		player.take_damage(attack_damage)
		attack_timer = attack_cooldown


func take_damage(damage: float, attack_type:String) -> void:
	if attack_type == "normal" or "slam":
		pass
	if is_dead:
		return
	
	if flash_tween:
		flash_tween.kill()

	var mat = sprite.material as ShaderMaterial
	mat.set_shader_parameter("flash_amount", 1.0)

	flash_tween = create_tween()
	flash_tween.tween_property(mat,"shader_parameter/flash_amount",0.0,0.12)

	health -= damage

	if health <= 0:
		die()


func die() -> void:
	if is_dead:
		return

	is_dead = true
	velocity = Vector2.ZERO

	drop_energy_orb()
	queue_free()


func drop_energy_orb():
	if energy_orb_scene == null:
		return

	var orb = energy_orb_scene.instantiate()
	orb.global_position = global_position

	get_tree().current_scene.call_deferred("add_child", orb)
