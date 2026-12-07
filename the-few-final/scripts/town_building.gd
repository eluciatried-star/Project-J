@tool
class_name TownBuilding
extends Node2D
## A minimal block building for the starting town and pink background skyline.
##
## Plain instances draw a flat rectangle. When silhouette_texture is assigned,
## the supplied building silhouette supplies the roof/width shape instead, and
## its alpha clips the window sheet so the windows stay inside the silhouette.
## The window crop itself is fixed-scale and tiles vertically.

signal building_clicked(building)

enum BuildingRole { MAIN_HUB, MAIN, HOUSING, HOUSING_BACKGROUND, MAIN_LOCKED }

const DISTRICT_LABELS := ["Foreground", "Midground", "Background"]

@export_group("Identity")
@export var display_name: String = "House"
@export_multiline var description: String = ""
@export_range(1, 64, 1) var growth_stage: int = 1
@export var district: int = 0
@export var population: int = 1
@export var building_role: BuildingRole = BuildingRole.MAIN

@export_group("Shape")
@export var building_size := Vector2(120.0, 120.0):
	set(value):
		building_size = Vector2(maxf(value.x, 8.0), maxf(value.y, 8.0))
		_refresh()
@export var body_color: Color = Color("#0b0209"):
	set(value):
		body_color = value
		_refresh()
@export_range(0.6, 1.4, 0.01) var size_variance: float = 1.0
@export_range(0.6, 1.4, 0.01) var width_variance: float = 1.0

@export_group("Silhouette Variety")
## Optional full-building silhouette. The supplied black PNGs carry the varied
## roofs, antennas and widths; their alpha is also used to clip the windows.
@export var silhouette_texture: Texture2D:
	set(value):
		silhouette_texture = value
		_refresh()
@export var silhouette_flip_h: bool = false:
	set(value):
		silhouette_flip_h = value
		_refresh()

@export_group("Windows")
@export var window_texture: Texture2D = preload("res://assets/building assets/window assets thing.png"):
	set(value):
		window_texture = value
		_refresh()
@export var windows_visible: bool = true:
	set(value):
		windows_visible = value
		_refresh()
@export var window_inset := Vector2(7.0, 7.0):
	set(value):
		window_inset = value
		_refresh()
@export_range(0, 1000000, 1) var window_seed: int = 1:
	set(value):
		window_seed = value
		_refresh()
@export var window_flip_enabled: bool = true:
	set(value):
		window_flip_enabled = value
		_refresh()
@export_range(0.0, 1.0) var window_alpha: float = 0.9:
	set(value):
		window_alpha = clampf(value, 0.0, 1.0)
		_refresh()
@export_range(0.1, 2.0) var window_scale: float = 0.5:
	set(value):
		window_scale = clampf(value, 0.1, 2.0)
		_refresh()
@export var window_tint: Color = Color("#ffffff"):
	set(value):
		window_tint = value
		_refresh()

@export_group("Feel")
@export var reveal_duration: float = 0.8
@export var clickable: bool = true

var _hovered := false
var _revealed := true
var _reveal_tween: Tween

@onready var _window_mask: Control = get_node_or_null("WindowMask")
@onready var _windows: ColorRect = get_node_or_null("WindowMask/Windows")
@onready var _silhouette: Sprite2D = get_node_or_null("BodySilhouette")
@onready var _click_area: Area2D = get_node_or_null("ClickArea")
@onready var _collision_shape: CollisionShape2D = get_node_or_null("ClickArea/CollisionShape2D")


func _ready() -> void:
	if Engine.is_editor_hint():
		_refresh()
		return

	if _click_area:
		_click_area.input_event.connect(_on_click_area_input_event)
		_click_area.mouse_entered.connect(_on_mouse_entered)
		_click_area.mouse_exited.connect(_on_mouse_exited)
	_refresh()
	if _click_area:
		_click_area.input_pickable = visible and clickable
	if _collision_shape and _collision_shape.shape is RectangleShape2D:
		_collision_shape.disabled = not (visible and clickable)


func _refresh() -> void:
	queue_redraw()
	if not is_node_ready():
		return
	_update_click_shape()
	_update_silhouette()
	_update_windows()


func _update_click_shape() -> void:
	if not _collision_shape:
		return
	var shape := _collision_shape.shape as RectangleShape2D
	if shape == null:
		shape = RectangleShape2D.new()
		_collision_shape.shape = shape
	if not shape.resource_local_to_scene:
		shape = shape.duplicate() as RectangleShape2D
		shape.resource_local_to_scene = true
		_collision_shape.shape = shape
	shape.size = building_size
	_collision_shape.position = Vector2(0.0, -building_size.y * 0.5)


func _update_silhouette() -> void:
	if not _silhouette:
		return
	var has_silhouette := silhouette_texture != null
	_silhouette.visible = has_silhouette
	if not has_silhouette:
		return

	var texture_size := silhouette_texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		_silhouette.visible = false
		return

	_silhouette.texture = silhouette_texture
	_silhouette.centered = false
	_silhouette.flip_h = silhouette_flip_h
	_silhouette.position = Vector2(-building_size.x * 0.5, -building_size.y)
	_silhouette.scale = Vector2(
		building_size.x / texture_size.x,
		building_size.y / texture_size.y
	)

	var material := _silhouette.material as ShaderMaterial
	if material == null:
		return
	if not material.resource_local_to_scene:
		material = material.duplicate() as ShaderMaterial
		material.resource_local_to_scene = true
		_silhouette.material = material
	material.set_shader_parameter("tint", body_color)


func _update_windows() -> void:
	if not _window_mask or not _windows or not window_texture:
		return

	# Shaped buildings clip windows to the silhouette itself, so they use the
	# full rectangle. Roof steps stay solid (no window rows on antennas/ledges).
	var has_silhouette := silhouette_texture != null
	var inset := Vector2.ZERO if has_silhouette else window_inset
	var area := Vector2(
		maxf(4.0, building_size.x - inset.x * 2.0),
		maxf(4.0, building_size.y - inset.y * 2.0)
	)
	_window_mask.visible = windows_visible
	_window_mask.position = Vector2(-building_size.x * 0.5 + inset.x, -building_size.y + inset.y)
	_window_mask.size = area
	_windows.visible = windows_visible
	if not windows_visible:
		return

	var texture_size := window_texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return

	var material := _windows.material as ShaderMaterial
	if material == null:
		return
	if not material.resource_local_to_scene:
		material = material.duplicate() as ShaderMaterial
		material.resource_local_to_scene = true
		_windows.material = material

	var safe_scale := maxf(window_scale, 0.1)
	var source_width := area.x / safe_scale
	var random := RandomNumberGenerator.new()
	random.seed = window_seed + absi(hash(display_name))
	var max_x := maxi(0, int(texture_size.x - source_width))
	var source_x := random.randi_range(0, max_x) if max_x > 0 else 0
	var source_y := random.randf_range(0.0, texture_size.y)

	material.set_shader_parameter("window_tex", window_texture)
	material.set_shader_parameter("window_area_px", area)
	material.set_shader_parameter("texture_px", texture_size)
	material.set_shader_parameter("window_scale", safe_scale)
	material.set_shader_parameter("source_x", float(source_x))
	material.set_shader_parameter("source_y", source_y)
	material.set_shader_parameter("flip_h", window_flip_enabled and random.randf() > 0.5)
	material.set_shader_parameter("flip_v", window_flip_enabled and random.randf() > 0.5)
	material.set_shader_parameter("mask_enabled", has_silhouette)
	material.set_shader_parameter("mask_tex", silhouette_texture if has_silhouette else null)
	material.set_shader_parameter("roof_ratio", 0.06 if has_silhouette else 0.0)
	material.set_shader_parameter("tint", Color(window_tint.r, window_tint.g, window_tint.b, window_alpha))


func _draw() -> void:
	if silhouette_texture == null:
		draw_rect(Rect2(-building_size.x * 0.5, -building_size.y, building_size.x, building_size.y), body_color)
	if _hovered and not Engine.is_editor_hint():
		draw_rect(
			Rect2(-building_size.x * 0.5, -building_size.y, building_size.x, building_size.y),
			Color(1.0, 0.78, 0.89, 0.38),
			false,
			1.0
		)


func _on_mouse_entered() -> void:
	_hovered = true
	queue_redraw()


func _on_mouse_exited() -> void:
	_hovered = false
	queue_redraw()


func _on_click_area_input_event(_viewport: Node, event: InputEvent, _shape_index: int) -> void:
	if not clickable:
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			building_clicked.emit(self)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			building_clicked.emit(self)
			get_viewport().set_input_as_handled()


func set_revealed(revealed: bool, animate: bool = false) -> void:
	if _reveal_tween and _reveal_tween.is_valid():
		_reveal_tween.kill()

	_revealed = revealed
	visible = revealed
	if _click_area:
		_click_area.input_pickable = revealed and clickable
	if _collision_shape:
		_collision_shape.set_deferred("disabled", not revealed)

	if not revealed:
		scale = Vector2.ONE
		modulate = Color.WHITE
		return

	if not animate:
		scale = Vector2.ONE
		modulate = Color.WHITE
		return

	scale = Vector2(1.0, 0.03)
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	_reveal_tween = create_tween()
	_reveal_tween.set_parallel(true)
	_reveal_tween.tween_property(self, "scale", Vector2.ONE, reveal_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_reveal_tween.tween_property(self, "modulate:a", 1.0, reveal_duration * 0.55)


func is_revealed() -> bool:
	return _revealed


func get_district_label() -> String:
	return DISTRICT_LABELS[clampi(district, 0, DISTRICT_LABELS.size() - 1)]
