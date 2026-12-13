extends Node

signal all_waves_completed

@export var player: Node2D
@export var spawn_points: Array[Marker2D] = []

@export var chaser_scene: PackedScene
@export var shooter_scene: PackedScene
@export var tanker_scene: PackedScene

@export var projectile_scene: PackedScene
@export var energy_orb_scene: PackedScene

@export var wave_label: Label

@export var intermission_time: float = 5.0

# WAVE
const WAVES: Array[Dictionary] = [
	{"chaser": 4, "shooter": 0, "tanker": 0},
	{"chaser": 4, "shooter": 2, "tanker": 0},
	{"chaser": 8, "shooter": 0, "tanker": 0},
	{"chaser": 3, "shooter": 0, "tanker": 2},
	{"chaser": 7, "shooter": 2, "tanker": 2},
	{"chaser": 2, "shooter": 0, "tanker": 3},
	{"chaser": 2, "shooter": 4, "tanker": 0},
	{"chaser": 8, "shooter": 0, "tanker": 1},
	{"chaser": 6, "shooter": 0, "tanker": 2},
	{"chaser": 7, "shooter": 2, "tanker": 2},
	{"chaser":8, "shooter":4, "tanker":4}
	
]



var current_wave: int = 0
var alive_enemies: int = 0

var active_enemies: Dictionary = {}

var wave_running: bool = false
var wave_transitioning: bool = false
var is_spawning_wave: bool = false

var next_spawn_index: int = 0



func _ready() -> void:
	randomize()

	call_deferred("start_wave")


func start_wave() -> void:

	if not is_inside_tree():
		return

	if wave_running or wave_transitioning:
		return

	current_wave += 1

	if current_wave > WAVES.size():
		finish_game()
		return

	var wave_data: Dictionary = WAVES[current_wave - 1]

	if not validate_wave(wave_data):
		current_wave -= 1
		return

	wave_running = true
	is_spawning_wave = true

	active_enemies.clear()
	alive_enemies = 0
	next_spawn_index = 0

	wave_label.text = "WAVE %d / %d" % [current_wave,WAVES.size()]

	# Spawn chasers.
	if not spawn_group(chaser_scene,int(wave_data.get("chaser", 0)),"chaser"):
		stop_spawning()
		return

	if not spawn_group(shooter_scene,int(wave_data.get("shooter", 0)),"shooter"):
		stop_spawning()
		return

	if not spawn_group(tanker_scene,int(wave_data.get("tanker", 0)),"tanker"):
		stop_spawning()
		return

	is_spawning_wave = false
	alive_enemies = active_enemies.size()


	if active_enemies.is_empty():
		check_wave_cleared()


func validate_wave(wave_data: Dictionary) -> bool:
	var valid_points: int = 0

	for point in spawn_points:
		if is_instance_valid(point):
			valid_points += 1
	return true


func spawn_group(enemy_scene: PackedScene,amount: int,enemy_type: String) -> bool:

	if amount <= 0:
		return true

	if enemy_scene == null:
		return false

	var scene_parent: Node = get_tree().current_scene

	if scene_parent == null:
		return false

	var valid_points: Array[Marker2D] = []

	for point in spawn_points:
		if is_instance_valid(point):
			valid_points.append(point)

	if valid_points.is_empty():
		return false

	for i in range(amount):

		var enemy: Node = enemy_scene.instantiate()

		if enemy == null:
			return false

		if not set_property_if_available(enemy,"player",player):
			enemy.free()
			return false

		set_property_if_available(enemy,"energy_orb_scene",energy_orb_scene)

		if enemy_type == "shooter":

			if not set_property_if_available(enemy,"projectile_scene",projectile_scene):
				enemy.free()
				return false

		var spawn_point: Marker2D = valid_points[next_spawn_index % valid_points.size()]

		var reuse_index: int = int(next_spawn_index / valid_points.size())

		var offset_x: float = 0.0

		if reuse_index > 0:
			var spacing: float = float(int((reuse_index + 1) / 2) * 50)

			if reuse_index % 2 == 1:
				offset_x = -spacing
			else:
				offset_x = spacing

		var spawn_position: Vector2 = (spawn_point.global_position+ Vector2(offset_x, randf_range(-5.0, 5.0)))

		next_spawn_index += 1

		if enemy is Node2D and scene_parent is Node2D:
			var enemy_2d := enemy as Node2D
			var parent_2d := scene_parent as Node2D

			enemy_2d.position = parent_2d.to_local(spawn_position)

		var enemy_id: int = enemy.get_instance_id()

		active_enemies[enemy_id] = true

		enemy.tree_exited.connect(_on_enemy_tree_exited.bind(enemy_id),CONNECT_ONE_SHOT)
		scene_parent.add_child(enemy)

		if enemy is Node2D and not (scene_parent is Node2D):
			(enemy as Node2D).global_position = spawn_position

		alive_enemies = active_enemies.size()
	return true


func set_property_if_available(target: Object,property_name: String,value: Variant) -> bool:

	for property_info in target.get_property_list():

		if property_info["name"] == property_name:
			target.set(property_name, value)
			return true

	return false


func _on_enemy_tree_exited(enemy_id: int) -> void:

	if not is_inside_tree():
		return

	if not active_enemies.has(enemy_id):
		return

	active_enemies.erase(enemy_id)

	alive_enemies = active_enemies.size()

	if is_spawning_wave:
		return

	check_wave_cleared()


func check_wave_cleared() -> void:

	if not is_inside_tree():
		return

	if is_spawning_wave:
		return

	if not wave_running:
		return

	if wave_transitioning:
		return

	if not active_enemies.is_empty():
		return

	alive_enemies = 0
	wave_running = false
	wave_transitioning = true

	if wave_label != null:
		wave_label.text = "WAVE %d CLEARED!" % current_wave

	call_deferred("advance_wave")


func advance_wave() -> void:

	if not is_inside_tree():
		return

	await get_tree().create_timer(intermission_time).timeout

	if not is_inside_tree():
		return

	wave_transitioning = false

	start_wave()


func stop_spawning() -> void:

	is_spawning_wave = false
	wave_running = false


func finish_game() -> void:

	wave_running = false
	wave_transitioning = false

	if wave_label != null:
		wave_label.text = "ALL WAVES CLEARED!"

	all_waves_completed.emit()
