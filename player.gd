
extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0

const JAB_DAMAGE = 10
const JAB_ENERGY_GAIN = 5

const JAB_HIT_START = 3
const JAB_HIT_END = 5

var max_energy: float = 100.0
var energy: float = 100.0

var is_dead: bool = false
var is_invulnerable: bool = false
var damage_amount: float = 15.0

@export var camera: Camera2D
@export var slam_vfx_scene: PackedScene
@export var note_projectile_scene: PackedScene

@export var slam_energy_cost: float = 30.0
@export var slam_damage: float = 40.0
@export var slam_impact_frame: int = 5
@export var slam_hitbox_duration: float = 0.15

@export var bass_drop_energy_cost: float = 80.0
@export var bass_drop_damage: float = 60.0
@export var bass_drop_impact_frame: int = 5
@export var bass_drop_knockback: float = 500.0

@onready var crank = $"../Hud/crank"
@onready var energy_bar = $"../Hud/ProgressBar"
@onready var muzzle: Marker2D = $VisualPivot/Muzzle
@onready var playersprite: AnimatedSprite2D = $VisualPivot/AnimatedSprite2D
@onready var visualpivot: Node2D = $VisualPivot
@onready var animplayer: AnimatedSprite2D = $VisualPivot/Attack
@onready var hitbox: Area2D = $VisualPivot/Hitbox
@onready var slam_hitbox: Area2D = $slamhitbox
@onready var enscreen = $"../Hud/ColorRect"

@onready var bass_drop_aura: AnimatedSprite2D = $aura

@export var bass_drop_flash: ColorRect

var attack: int = 1

var is_attacking: bool = false
var is_slamming: bool = false
var is_bass_dropping: bool = false

var facing_direction: float = 1.0
var invulnerability_timer: float = 0.0

var hit_targets: Array[Node2D] = []
var slam_hit_targets: Array[Node2D] = []

var slam_impact_done: bool = false
var bass_drop_impact_done: bool = false


func _ready() -> void:
	bass_drop_aura.hide()
	bass_drop_aura.sprite_frames.set_animation_loop("default", false)
	bass_drop_aura.animation_finished.connect(_on_bass_drop_aura_finished)
	energy_bar.max_value = max_energy
	energy_bar.value = energy
	enscreen.visible = false
	

	hitbox.monitoring = false
	slam_hitbox.monitoring = false

	bass_drop_aura.hide()
	bass_drop_aura.animation_finished.connect(bass_drop_aura.hide)

	animplayer.frame_changed.connect(_on_attack_frame_changed)
	animplayer.animation_finished.connect(_on_attack_animation_finished)

	playersprite.frame_changed.connect(_on_player_frame_changed)
	playersprite.animation_finished.connect(_on_player_animation_finished)
	get_tree().paused = false


func _process(delta: float) -> void:
	crank.frame = attack-1
	if is_invulnerable:
		invulnerability_timer -= delta

		if invulnerability_timer <= 0.0:
			is_invulnerable = false

	if Input.is_action_just_pressed("attack1"):
		attack = 1
	elif Input.is_action_just_pressed("attack2"):
		attack = 2
	elif Input.is_action_just_pressed("attack3"):
		attack = 3
	elif Input.is_action_just_pressed("attack4"):
		attack = 4

	# Attack 
	if Input.is_action_just_pressed("click"):
		if attack == 1:
			jab()
		elif attack == 2:
			fire_note()
		elif attack == 3:
			perform_slam()
		elif attack == 4:
			perform_bass_drop()


func _physics_process(delta: float) -> void:
	if not is_attacking:
		if not is_on_floor():
			if velocity.y < 0.0:
				playersprite.play("jump")
		elif abs(velocity.x) > 10.0:
			playersprite.play("run")
		else:
			playersprite.play("idle")

	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("up") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var direction := Input.get_axis("left", "right")

	if direction != 0.0:
		velocity.x = direction * SPEED
		facing_direction = sign(direction)
		update_facing()
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)

	move_and_slide()

	if is_attacking and hitbox.monitoring:
		for body in hitbox.get_overlapping_bodies():
			try_hit(body)


func update_facing() -> void:
	visualpivot.scale.x = facing_direction


func spend_energy(amount: float) -> bool:
	if energy < amount:
		return false

	energy -= amount
	update_energy_bar()
	check_energy()

	return true


func gain_energy(amount: float) -> void:
	if is_dead:
		return

	energy = min(energy + amount, max_energy)
	update_energy_bar()


func take_damage(amount: float) -> void:
	if is_dead or is_invulnerable:
		return

	energy = max(energy - amount, 0.0)

	update_energy_bar()
	check_energy()

	if not is_dead:
		start_invulnerability()


func check_energy() -> void:
	if energy <= 0.0:
		energy = 0.0
		is_dead = true
		enscreen.visible = true
		get_tree().paused = true

func start_invulnerability() -> void:
	is_invulnerable = true
	invulnerability_timer = 0.8


func update_energy_bar() -> void:
	energy_bar.value = energy


func jab() -> void:
	if is_attacking:
		return

	is_attacking = true
	hit_targets.clear()

	animplayer.visible = true
	hitbox.set_deferred("monitoring", false)

	playersprite.play("jab")
	animplayer.play("jab")
	animplayer.frame = 0

	await playersprite.animation_finished

	is_attacking = false
	hitbox.set_deferred("monitoring", false)
	animplayer.visible = false
	
func _on_attack_frame_changed() -> void:
	if not is_attacking or animplayer.animation != "jab":
		return

	var should_activate = (animplayer.frame >= JAB_HIT_START and animplayer.frame <= JAB_HIT_END)

	hitbox.set_deferred("monitoring", should_activate)


func _on_attack_animation_finished() -> void:
	if animplayer.animation != "jab":
		return

	hitbox.set_deferred("monitoring", false)
	animplayer.visible = false


func try_hit(body: Node2D) -> void:
	if not is_attacking or hit_targets.has(body):
		return

	if not body.has_method("take_damage"):
		return

	hit_targets.append(body)

	body.call("take_damage", JAB_DAMAGE, "normal")
	gain_energy(JAB_ENERGY_GAIN)


func fire_note() -> void:
	if not spend_energy(10.0):
		return

	playersprite.play("note")

	var note = note_projectile_scene.instantiate()
	get_tree().current_scene.add_child(note)

	note.global_position = muzzle.global_position
	note.set_direction(facing_direction)

	await playersprite.animation_finished
	is_attacking = false


func perform_slam() -> void:
	if is_dead or is_attacking or is_slamming:
		return

	if not is_on_floor():
		return

	if not spend_energy(slam_energy_cost):
		return

	is_slamming = true
	is_attacking = true

	slam_impact_done = false
	slam_hit_targets.clear()

	playersprite.play("slam")
	playersprite.frame = 0


func _on_slam_hitbox_body_entered(body: Node2D) -> void:
	if not is_slamming or not slam_impact_done:
		return

	if slam_hit_targets.has(body):
		return

	slam_hit_targets.append(body)
	body.call("take_damage", slam_damage, "slam")


func perform_bass_drop() -> void:
	if is_dead or is_attacking or is_slamming or is_bass_dropping:
		return

	if not spend_energy(80.0):
		return

	is_bass_dropping = true
	is_attacking = true
	bass_drop_impact_done = false

	playersprite.play("basdrop")
	playersprite.frame = 0

	bass_drop_aura.show()
	bass_drop_aura.stop()
	bass_drop_aura.frame = 0
	bass_drop_aura.play("default")

	await get_tree().create_timer(0.25).timeout

	_perform_bass_drop_impact()

	await playersprite.animation_finished

	is_bass_dropping = false
	is_attacking = false
	
func _perform_bass_drop_impact() -> void:
	if bass_drop_impact_done:
		return

	bass_drop_impact_done = true

	var targets = get_tree().current_scene.find_children("*", "", true, false)

	for enemy in targets:
		if enemy == self or not enemy.has_method("take_damage"):
			continue

		enemy.call("take_damage", 60.0, "slam")

		if enemy is CharacterBody2D:
			var direction = sign(enemy.global_position.x - global_position.x)
			if direction == 0:
				direction = facing_direction

			enemy.velocity.x = direction * 500.0
			enemy.velocity.y = -180.0

	# CAMERA SHAKE
	var original_offset = camera.offset
	var camera_tween = camera.create_tween()

	for i in range(12):
		var strength = 24.0 * (1.0 - float(i) / 12.0)

		camera_tween.tween_property(camera,"offset",original_offset + Vector2(randf_range(-strength, strength),randf_range(-strength, strength)),0.025)

	camera_tween.tween_property(camera, "offset", original_offset, 0.08)

	# NEGATIVE COLOUR FLASH
	var mat: ShaderMaterial = bass_drop_flash.material

	var flash_tween = create_tween()

	flash_tween.tween_method(func(value):mat.set_shader_parameter("invert_amount", value),0.0, 1.0, 0.07)

	flash_tween.tween_method(func(value):mat.set_shader_parameter("invert_amount", value),1.0, 0.0, 0.20)

func _on_player_frame_changed() -> void:
	# Slam
	if not is_slamming or playersprite.animation != "slam":
		return

	if playersprite.frame != slam_impact_frame or slam_impact_done:
		return

	slam_impact_done = true

	var effect = slam_vfx_scene.instantiate()
	get_tree().current_scene.add_child(effect)
	effect.global_position = global_position + Vector2(0, 30)

	slam_hitbox.set_deferred("monitoring", true)

	await get_tree().create_timer(slam_hitbox_duration).timeout
	slam_hitbox.set_deferred("monitoring", false)
	
func _on_player_animation_finished() -> void:
	if playersprite.animation == "basdrop":
		is_bass_dropping = false
		is_attacking = false

	elif playersprite.animation == "slam":
		is_slamming = false
		is_attacking = false
		slam_hitbox.set_deferred("monitoring", false)

func _on_bass_drop_aura_finished() -> void:
	bass_drop_aura.stop()
	bass_drop_aura.hide()
