
extends CharacterBody2D

@export var player: CharacterBody2D
@export var projectile_scene: PackedScene
@export var energy_orb_scene: PackedScene

@export var speed: float = 60.0
@export var shoot_range: float = 300.0
@export var minimum_distance: float = 110.0
@export var vertical_range: float = 55.0
@export var shoot_interval: float = 1.5

@export var maxhealth: float = 35.0

var health: float
var facing_direction: float = 1.0
var shoot_timer: float = 0.0
var is_dead: bool = false
var flash_tween : Tween

@onready var sprite: Sprite2D = $Sprite2D
@onready var muzzle: Marker2D = $Marker2D

var muzzle_offset_x: float

func _ready() -> void:
	sprite.material = sprite.material.duplicate()
	health = maxhealth
	muzzle_offset_x = absf(muzzle.position.x)

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	else:
		velocity.y = 0.0

	shoot_timer = maxf(shoot_timer - delta, 0.0)

	var dx = player.global_position.x - global_position.x
	var dy = player.global_position.y - global_position.y

	if dx != 0:
		facing_direction = sign(dx)

	sprite.flip_h = facing_direction < 0
	muzzle.position.x = muzzle_offset_x * facing_direction

	if absf(dy) > vertical_range:
		velocity.x = 0.0

	elif absf(dx) > shoot_range:
		velocity.x = facing_direction * speed

	elif absf(dx) < minimum_distance:
		velocity.x = -facing_direction * speed

	else:
		velocity.x = 0.0

		if shoot_timer <= 0:
			shoot()

	move_and_slide()

func shoot() -> void:
	shoot_timer = shoot_interval

	var projectile = projectile_scene.instantiate()

	get_tree().current_scene.add_child(projectile)

	projectile.global_position = muzzle.global_position
	projectile.set_direction(facing_direction)

func take_damage(damage: float,_attack_type:String) -> void:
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

	drop_energy_orb()
	queue_free()

func drop_energy_orb():
	if energy_orb_scene == null:
		return

	var orb = energy_orb_scene.instantiate()
	orb.global_position = global_position

	get_tree().current_scene.call_deferred("add_child", orb)
