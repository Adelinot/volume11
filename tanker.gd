
extends CharacterBody2D

@export var player: CharacterBody2D
@export var energy_orb_scene: PackedScene

@export var speed: float = 55.0
@export var stop_distance: float = 40.0

@export var contact_damage: float = 15.0
@export var attack_range: float = 45.0
@export var attack_vertical_range: float = 45.0
@export var attack_cooldown: float = 1.2

@export var maxhealth: float = 100.0

var health: float
var is_dead: bool = false
var attack_timer: float = 0.0
var facing_direction: float = 1.0
var flash_tween : Tween

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	sprite.material = sprite.material.duplicate()
	health = maxhealth
	sprite.play("default")

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	else:
		velocity.y = 0.0

	attack_timer = maxf(attack_timer - delta, 0.0)

	
	var dx = player.global_position.x - global_position.x
	var dy = player.global_position.y - global_position.y

	if dx != 0:
		facing_direction = sign(dx)

	sprite.flip_h = facing_direction < 0

		# Move towards player
	if absf(dx) > stop_distance:
		velocity.x = facing_direction * speed
	else:
		velocity.x = 0.0

	if absf(dx) <= attack_range:
		if absf(dy) <= attack_vertical_range:
			if attack_timer <= 0:
				attack_player()

	move_and_slide()

func attack_player() -> void:
	if player.has_method("take_damage"):
		player.take_damage(contact_damage)
		attack_timer = attack_cooldown

func take_damage(damage: float, attack_type: String = "normal") -> void:
	if is_dead:
		return

	if attack_type != "slam" and attack_type != "bass_drop":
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

func drop_energy_orb() -> void:
	if energy_orb_scene == null:
		return

	var orb := energy_orb_scene.instantiate() as RigidBody2D

	if orb == null:
		return
		
	orb.global_position = global_position

	get_tree().current_scene.call_deferred("add_child", orb)
