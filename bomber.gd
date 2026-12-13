
extends CharacterBody2D

@export var player: CharacterBody2D
@export var energy_orb_scene: PackedScene

@export var speed: float = 90.0
@export var trigger_range: float = 55.0
@export var fuse_duration: float = 0.7

@export var explosion_damage: float = 25.0
@export var blast_radius: float = 80.0

@export var maxhealth: float = 25.0

var health: float
var is_dead: bool = false
var is_fusing: bool = false
var is_exploding: bool = false
var flash_tween: Tween

var fuse_timer: float = 0.0
var facing_direction: float = 1.0

@onready var body_sprite = $AnimatedSprite2D
@onready var explosion_area: Area2D = $Explosionarea

func _ready() -> void:
	body_sprite.material = body_sprite.material.duplicate()
	health = maxhealth
	explosion_area.monitoring = false

func _physics_process(delta: float) -> void:
	if is_dead or is_exploding:
		return

	# Gravity
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	else:
		velocity.y = 0.0

	# Fuse
	if is_fusing:
		velocity.x = 0.0
		fuse_timer -= delta

		if fuse_timer <= 0.0:
			detonate()

		move_and_slide()
		return

	# Chase player
	if player != null and is_instance_valid(player):
		var dx = player.global_position.x - global_position.x
		var dy = player.global_position.y - global_position.y

		if dx != 0:
			facing_direction = sign(dx)

		body_sprite.flip_h = facing_direction < 0

		if absf(dx) <= trigger_range and absf(dy) <= 45.0:
			start_fuse()
		else:
			velocity.x = facing_direction * speed

	else:
		velocity.x = 0.0

	move_and_slide()

func start_fuse() -> void:
	if is_fusing:
		return

	is_fusing = true
	fuse_timer = fuse_duration
	velocity.x = 0.0

func detonate() -> void:
	if is_exploding:
		return

	is_exploding = true
	velocity = Vector2.ZERO

	# Show explosion animation
	body_sprite.visible = true
	body_sprite.play("explosion")

	# Activate explosion Area2D
	explosion_area.set_deferred("monitoring", true)

	# Damage player by actual distance
	if player != null and is_instance_valid(player):
		var distance = global_position.distance_to(
			player.global_position
		)

		if distance <= blast_radius:
			if player.has_method("take_damage"):
				player.take_damage(explosion_damage)

	# Wait for the explosion animation
	await body_sprite.animation_finished

	if is_inside_tree():
		queue_free()

func take_damage(damage: float,_attack_type:String) -> void:
	if is_dead or is_exploding:
		return
	
	if flash_tween:
		flash_tween.kill()

	var mat = body_sprite.material as ShaderMaterial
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

	# Add the physics object after the current physics query finishes.
	get_tree().current_scene.call_deferred("add_child", orb)
