class_name CitySimulation
extends Node
## Tiny state machine for the city hub.
##
## Buildings are authored in the scene and tagged with the "city_buildings"
## group. This node sorts them by growth_stage, reveals them one at a time,
## and exposes derived values for the HUD.
##
## Housing backgrounds are the exception to editor-only authoring: after the
## seed pool they spawn from town_building.tscn, with no creation cap.

signal state_changed
signal building_revealed(building)
signal building_selected(building)
signal housing_upgraded(level: int)
signal main_building_upgraded(building)
signal all_buildings_raised

const BACKGROUND_VARIETY_TEXTURES: Array[Texture2D] = [
	preload("res://assets/building assets/base medium building.png"),
	preload("res://assets/building assets/base slim building.png"),
	preload("res://assets/building assets/base thicc building.png"),
	preload("res://assets/building assets/slim building 2.png"),
	preload("res://assets/building assets/slim building 3.png"),
	preload("res://assets/building assets/slim building 4.png"),
	preload("res://assets/building assets/slim building.png"),
	preload("res://assets/building assets/thicc building.png"),
]

@export_range(1, 64, 1) var starting_buildings: int = 1
@export var base_population: int = 6
@export var town_building_scene: PackedScene = preload("res://scenes/components/town_building.tscn")
@export var background_parent_path: NodePath = ^"../City/MidCity"
@export var main_parent_path: NodePath = ^"../City/ForegroundCity"
@export var spawn_seed: int = 20261206

@export_group("Background Skyline")
## One in N spawned pinks uses the supplied roof/width silhouettes.
## 3 = about 30%, matching the requested mix.
@export_range(2, 10, 1) var silhouette_every_n_spawns: int = 3
## Height of the bell's centre at housing level 1.
@export var background_peak_start: float = 78.0
## Extra centre height per housing upgrade.
@export var background_peak_growth: float = 14.0
## How tall an edge building is relative to the centre (0..1).
@export_range(0.0, 1.0, 0.01) var background_edge_scale: float = 0.45
@export var background_size_tween_duration: float = 0.45

var _buildings: Array = []
var _housing_backgrounds: Array = []
var _locked_mains: Array = []
var _unlocked_mains: Array = []
var _generated_backgrounds: Array = []
var _generated_mains: Array = []
var _background_parent: Node2D
var _main_parent: Node2D
var _spawn_rng := RandomNumberGenerator.new()
var _housing_spawn_count: int = 0
var _main_spawn_count: int = 0
var _main_hub = null
var _housing_building = null
var _housing_level: int = 0
var _initial_sizes: Dictionary = {}
var _initial_background_sizes: Dictionary = {}
var _background_base_sizes: Dictionary = {}
var _revealed_count: int = 0
var _starting_count: int = 1


func _ready() -> void:
	_background_parent = get_node_or_null(background_parent_path) as Node2D
	_main_parent = get_node_or_null(main_parent_path) as Node2D
	_spawn_rng.seed = spawn_seed
	_collect_buildings()
	for building in _buildings:
		building.building_clicked.connect(_on_building_clicked)
	for building in _locked_mains:
		building.building_clicked.connect(_on_building_clicked)

	_starting_count = clampi(starting_buildings, 0, maxi(_buildings.size(), 0))
	if not _buildings.is_empty():
		_starting_count = maxi(_starting_count, 1)
	_revealed_count = _starting_count
	_apply_reveal_state(false)
	call_deferred("_announce_initial_state")


func _collect_buildings() -> void:
	_buildings.clear()
	_housing_backgrounds.clear()
	_locked_mains.clear()
	_unlocked_mains.clear()
	_generated_backgrounds.clear()
	_generated_mains.clear()
	_housing_spawn_count = 0
	_main_spawn_count = 0
	_main_hub = null
	_housing_building = null
	_housing_level = 0

	for node in get_tree().get_nodes_in_group("city_buildings"):
		if not node.has_method("set_revealed") or not node.has_signal("building_clicked"):
			continue
		var role: int = int(node.get("building_role"))
		if role == 3:
			_housing_backgrounds.append(node)
			continue
		if role == 4:
			_locked_mains.append(node)
			continue
		_buildings.append(node)
		if role == 0:
			_main_hub = node
		elif role == 2:
			_housing_building = node

	_buildings.sort_custom(_sort_buildings)
	_housing_backgrounds.sort_custom(_sort_buildings)
	_locked_mains.sort_custom(_sort_buildings)
	_initial_sizes.clear()
	_initial_background_sizes.clear()
	_background_base_sizes.clear()
	for building in _buildings:
		_initial_sizes[building] = building.building_size
	for building in _locked_mains:
		_initial_sizes[building] = building.building_size
	for background in _housing_backgrounds:
		_initial_background_sizes[background] = background.building_size
		_background_base_sizes[background] = background.building_size
		background.set_revealed(false, false)
	for building in _locked_mains:
		building.set_revealed(false, false)


func _sort_buildings(a, b) -> bool:
	if a.growth_stage == b.growth_stage:
		return a.name < b.name
	return a.growth_stage < b.growth_stage


func _apply_reveal_state(animate_newest: bool) -> void:
	for index in _buildings.size():
		var building = _buildings[index]
		var should_show := index < _revealed_count
		var is_newest := index == _revealed_count - 1
		building.set_revealed(should_show, animate_newest and should_show and is_newest)


func _announce_initial_state() -> void:
	state_changed.emit()


func grow_city():
	if is_complete():
		return null
	var next_building = _buildings[_revealed_count]
	_revealed_count += 1
	next_building.set_revealed(true, true)
	state_changed.emit()
	building_revealed.emit(next_building)
	if is_complete():
		all_buildings_raised.emit()
	return next_building


func upgrade_housing() -> bool:
	if not _housing_building:
		return false

	_housing_level += 1

	# Test-only growth: the housing gets taller on every click, but never grows
	# past the main hub (which is the size ceiling for every other building).
	var new_size: Vector2 = _housing_building.building_size
	var target_height := new_size.y + 20.0
	if _main_hub:
		target_height = minf(target_height, _main_hub.building_size.y)
	new_size.y = target_height
	_housing_building.building_size = new_size

	# The background skyline grows as a whole on every housing upgrade. The
	# newest pink is sized before its reveal animation so it never pops in at
	# the seed size.
	var newest_background = null
	var background_index := _housing_level - 1
	if background_index >= 0 and background_index < _housing_backgrounds.size():
		newest_background = _housing_backgrounds[background_index]
	else:
		newest_background = _spawn_housing_background()

	_refresh_background_sizes(true)
	if newest_background:
		newest_background.set_revealed(true, true)

	housing_upgraded.emit(_housing_level)
	return true


func _refresh_background_sizes(animate_visible: bool) -> void:
	if _main_hub == null:
		return

	var all_backgrounds: Array = []
	for background in _housing_backgrounds:
		if is_instance_valid(background):
			all_backgrounds.append(background)
	for background in _generated_backgrounds:
		if is_instance_valid(background):
			all_backgrounds.append(background)
	if all_backgrounds.is_empty():
		return

	var hub_position: Vector2 = _main_hub.position
	var hub_size: Vector2 = _main_hub.building_size
	var max_distance := 1.0
	for background in all_backgrounds:
		max_distance = maxf(max_distance, absf(background.position.x - hub_position.x))

	# Bell-shaped skyline: the centre reaches the peak, the edges settle at the
	# edge scale. Per-building variance keeps it from looking mirrored/staged.
	var peak: float = minf(
		background_peak_start + background_peak_growth * float(_housing_level),
		hub_size.y * 0.94
	)
	peak = maxf(peak, 24.0)
	var max_width: float = hub_size.x * 0.94
	var max_height: float = hub_size.y * 0.96

	for background in all_backgrounds:
		var distance_ratio := clampf(absf(background.position.x - hub_position.x) / max_distance, 0.0, 1.0)
		var bell := background_edge_scale + (1.0 - background_edge_scale) * (1.0 - pow(distance_ratio, 1.6))
		var target_height := peak * bell * float(background.size_variance)

		var target_width: float
		var silhouette := background.silhouette_texture as Texture2D
		if silhouette != null:
			var texture_size := silhouette.get_size()
			var aspect := texture_size.x / maxf(texture_size.y, 1.0)
			target_width = target_height * aspect * float(background.width_variance)
			if target_width > max_width:
				target_width = max_width
				target_height = max_width / aspect / maxf(background.width_variance, 0.01)
		else:
			var base_size: Vector2 = _background_base_sizes.get(background, background.building_size)
			target_width = base_size.x * (0.62 + 0.38 * bell) * (1.0 + 0.015 * float(_housing_level)) * float(background.width_variance)

		target_height = clampf(target_height, 22.0, max_height)
		target_width = clampf(target_width, 18.0, max_width)
		_apply_background_size(background, Vector2(target_width, target_height), animate_visible)


func _apply_background_size(background, target_size: Vector2, animate: bool) -> void:
	if background.has_meta("size_tween"):
		var existing = background.get_meta("size_tween")
		if existing is Tween and existing.is_valid():
			existing.kill()

	if not animate or not background.is_revealed():
		background.building_size = target_size
		return

	var tween: Tween = background.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(background, "building_size", target_size, background_size_tween_duration)
	background.set_meta("size_tween", tween)


func get_housing_level() -> int:
	return _housing_level


func upgrade_main_building(building) -> bool:
	var role: int = int(building.get("building_role"))
	if role != 0 and role != 1:
		return false

	var new_size: Vector2 = building.building_size
	var target_height := new_size.y + 20.0
	if (role == 1 or role == 4) and _main_hub:
		target_height = minf(target_height, _main_hub.building_size.y)
	if is_equal_approx(target_height, new_size.y):
		return false

	new_size.y = target_height
	building.building_size = new_size
	if role == 0:
		_unlock_next_main()
	main_building_upgraded.emit(building)
	return true


func _unlock_next_main() -> void:
	if _locked_mains.is_empty():
		_spawn_main_building()
		return
	var next = _locked_mains.pop_front()
	next.building_role = 1
	_unlocked_mains.append(next)
	next.set_revealed(true, true)


func _spawn_housing_background() -> TownBuilding:
	if _background_parent == null or town_building_scene == null:
		return null
	_housing_spawn_count += 1
	var hub_size: Vector2 = _main_hub.building_size if _main_hub else Vector2(140.0, 130.0)
	var hub_position: Vector2 = _main_hub.position if _main_hub else Vector2(960.0, 1090.0)
	var background := town_building_scene.instantiate() as TownBuilding
	if background == null:
		return null
	var side := -1.0 if _housing_spawn_count % 2 == 1 else 1.0
	# Start one lane beyond the seed wings so generated pinks do not stack
	# directly on top of the three hand-placed backdrop buildings.
	var lane := float((_housing_spawn_count + 1) / 2 + 1) * 95.0
	var max_width: float = hub_size.x * 0.9
	var max_height: float = hub_size.y * 0.85

	# Roughly one in three spawned pinks uses one of the hand-drawn silhouettes.
	# Counting every Nth spawn (rather than rolling a chance) guarantees the
	# shapes keep alternating across the left and right wings instead of all
	# clustering on one side. The assets already encode the roof/antenna and
	# slim-to-thicc width variety, so their width comes from the texture aspect.
	var silhouette: Texture2D = null
	if silhouette_every_n_spawns > 0 and _housing_spawn_count % silhouette_every_n_spawns == 0:
		silhouette = BACKGROUND_VARIETY_TEXTURES[_spawn_rng.randi_range(0, BACKGROUND_VARIETY_TEXTURES.size() - 1)]

	var base_height := _spawn_rng.randf_range(max_height * 0.45, max_height * 0.8)
	var base_width := _spawn_rng.randf_range(max_width * 0.4, max_width * 0.85)
	if silhouette != null:
		var texture_size := silhouette.get_size()
		if texture_size.y > 0.0:
			base_width = base_height * texture_size.x / texture_size.y

	background.name = "HousingSpawn%03d" % _housing_spawn_count
	background.display_name = "Housing"
	background.growth_stage = 100 + _housing_spawn_count
	background.district = 1
	background.population = 0
	background.building_role = TownBuilding.BuildingRole.HOUSING_BACKGROUND
	background.clickable = false
	background.silhouette_texture = silhouette
	background.silhouette_flip_h = _spawn_rng.randf() < 0.5
	background.size_variance = _spawn_rng.randf_range(0.82, 1.18)
	background.width_variance = _spawn_rng.randf_range(0.86, 1.14)
	background.building_size = Vector2(base_width, base_height)
	background.body_color = [
		Color(0.40, 0.04, 0.21, 1.0),
		Color(0.46, 0.03, 0.22, 1.0),
		Color(0.34, 0.02, 0.17, 1.0),
	][_housing_spawn_count % 3]
	background.window_seed = _spawn_rng.randi_range(1, 999999)
	background.window_alpha = 0.62
	# A little horizontal jitter keeps the generated skyline from reading as a
	# perfect mirror around the hub.
	background.position = Vector2(
		hub_position.x + side * (170.0 + lane) + _spawn_rng.randf_range(-18.0, 18.0),
		hub_position.y - 2.0 + _spawn_rng.randf_range(-5.0, 5.0)
	)
	background.visible = false

	_background_parent.add_child(background)
	_generated_backgrounds.append(background)
	_background_base_sizes[background] = background.building_size
	background.set_revealed(false, false)
	return background


func _spawn_main_building() -> void:
	if _main_parent == null or town_building_scene == null:
		return
	_main_spawn_count += 1
	var hub_size: Vector2 = _main_hub.building_size if _main_hub else Vector2(140.0, 130.0)
	var hub_position: Vector2 = _main_hub.position if _main_hub else Vector2(960.0, 1090.0)
	var building := town_building_scene.instantiate() as TownBuilding
	var side := -1.0 if _main_spawn_count % 2 == 1 else 1.0
	var lane := float((_main_spawn_count + 1) / 2) * 80.0
	var max_side: float = minf(hub_size.x, hub_size.y) * 0.82
	var square_size := _spawn_rng.randf_range(max_side * 0.55, max_side)
	building.name = "MainSpawn%03d" % _main_spawn_count
	building.display_name = "Main"
	building.growth_stage = 100 + _main_spawn_count
	building.district = 0
	building.population = 0
	building.building_role = TownBuilding.BuildingRole.MAIN
	building.building_size = Vector2(square_size, square_size)
	building.body_color = Color(0.03, 0.006, 0.02, 1.0)
	building.window_seed = _spawn_rng.randi_range(1, 999999)
	building.position = Vector2(
		hub_position.x + side * (165.0 + lane),
		hub_position.y + _spawn_rng.randf_range(-4.0, 4.0)
	)
	building.visible = false
	_main_parent.add_child(building)
	building.building_clicked.connect(_on_building_clicked)
	_generated_mains.append(building)
	building.set_revealed(true, true)


func reset_city() -> void:
	_revealed_count = _starting_count
	_apply_reveal_state(false)
	_housing_level = 0
	for building in _buildings:
		if _initial_sizes.has(building):
			building.building_size = _initial_sizes[building]
	for background in _housing_backgrounds:
		if background.has_meta("size_tween"):
			var size_tween = background.get_meta("size_tween")
			if size_tween is Tween and size_tween.is_valid():
				size_tween.kill()
		if _initial_background_sizes.has(background):
			background.building_size = _initial_background_sizes[background]
		background.set_revealed(false, false)
	for building in _unlocked_mains:
		if _initial_sizes.has(building):
			building.building_size = _initial_sizes[building]
		building.building_role = 4
		building.set_revealed(false, false)
		_locked_mains.append(building)
	_unlocked_mains.clear()
	for background in _generated_backgrounds:
		_background_base_sizes.erase(background)
		background.queue_free()
	_generated_backgrounds.clear()
	for generated_main in _generated_mains:
		generated_main.queue_free()
	_generated_mains.clear()
	_locked_mains.sort_custom(_sort_buildings)
	_housing_spawn_count = 0
	_main_spawn_count = 0
	_spawn_rng.seed = spawn_seed
	state_changed.emit()


func is_complete() -> bool:
	return _revealed_count >= _buildings.size()


func get_revealed_count() -> int:
	return _revealed_count


func get_total_buildings() -> int:
	return _buildings.size()


func get_progress() -> float:
	if _buildings.is_empty():
		return 0.0
	return float(_revealed_count) / float(_buildings.size())


func get_population() -> int:
	var total := base_population
	for index in _revealed_count:
		total += _buildings[index].population
	return total


func get_stage_name() -> String:
	var count := _revealed_count
	if count <= 0:
		return "The Empty Dark"
	match count:
		1:
			return "A Single Hearth"
		2:
			return "Two Lights"
		3, 4:
			return "A Hamlet"
		5, 6:
			return "A Village"
		7, 8:
			return "A Town"
		9, 10, 11:
			return "A City"
		_:
			return "The Last City"


func get_next_building():
	if is_complete():
		return null
	return _buildings[_revealed_count]


func get_revealed_buildings() -> Array:
	var revealed: Array = []
	for index in _revealed_count:
		revealed.append(_buildings[index])
	return revealed


func get_district_totals() -> Array[int]:
	var totals: Array[int] = [0, 0, 0]
	for index in _revealed_count:
		var district := clampi(_buildings[index].district, 0, 2)
		totals[district] += 1
	return totals


func _on_building_clicked(building) -> void:
	# Temporary test behaviour: housing and main buildings gain height on click.
	var role: int = int(building.get("building_role"))
	if role == 2:
		upgrade_housing()
		return
	if role == 0 or role == 1 or role == 4:
		upgrade_main_building(building)
		return
	building_selected.emit(building)
