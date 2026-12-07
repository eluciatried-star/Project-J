@tool
class_name CityBuilding
extends Node2D
## One hand-placed silhouette in the Vespera skyline.
##
## The component owns its editor-visible architecture and window dressing.
## CitySimulation decides *when* it appears; the scene author decides *where*
## and *what* it looks like through the exported properties below.

signal building_clicked(building: CityBuilding)

enum RoofStyle { FLAT, PITCHED, STEPPED, SPIRE, CROWN }
enum District { FOREGROUND, MIDGROUND, BACKGROUND }

const DISTRICT_LABELS := ["Foreground", "Midground", "Background"]

@export_group("Identity")
@export var display_name: String = "Untitled Hall"
@export_multiline var description: String = "A light in the dark."
@export_range(1, 64, 1) var growth_stage: int = 1
@export var district: District = District.FOREGROUND
@export var population: int = 12

@export_group("Silhouette")
@export var building_size := Vector2(220.0, 360.0):
	set(value):
		building_size = Vector2(maxf(value.x, 32.0), maxf(value.y, 48.0))
		_refresh()
@export var roof_style: RoofStyle = RoofStyle.FLAT:
	set(value):
		roof_style = value
		_refresh()
@export var roof_height: float = 26.0:
	set(value):
		roof_height = maxf(value, 0.0)
		_refresh()
@export_range(0.1, 1.0) var roof_width_ratio: float = 0.58:
	set(value):
		roof_width_ratio = clampf(value, 0.1, 1.0)
		_refresh()
@export_range(-1.0, 1.0) var roof_offset_ratio: float = 0.0:
	set(value):
		roof_offset_ratio = clampf(value, -1.0, 1.0)
		_refresh()
@export var antenna_height: float = 0.0:
	set(value):
		antenna_height = maxf(value, 0.0)
		_refresh()
@export var roof_light: bool = false:
	set(value):
		roof_light = value
		_refresh()
@export var annex_width: float = 0.0:
	set(value):
		annex_width = maxf(value, 0.0)
		_refresh()
@export_range(0.1, 1.0) var annex_height_ratio: float = 0.55:
	set(value):
		annex_height_ratio = clampf(value, 0.1, 1.0)
		_refresh()
@export_enum("Left:-1", "Right:1") var annex_side: int = -1:
	set(value):
		annex_side = value
		_refresh()
@export var body_color: Color = Color("#0b0209"):
	set(value):
		body_color = value
		_refresh()
@export var edge_color: Color = Color(0.98, 0.62, 0.78, 0.14):
	set(value):
		edge_color = value
		_refresh()

@export_group("Windows")
@export var windows_visible: bool = true:
	set(value):
		windows_visible = value
		_refresh()
@export var window_padding := Vector2(3.5, 10.0):
	set(value):
		window_padding = value
		_refresh()
@export var window_cell_size := Vector2(9.0, 8.0):
	set(value):
		window_cell_size = Vector2(maxf(value.x, 2.0), maxf(value.y, 2.0))
		_refresh()
@export var window_cell_margin := Vector2(1.55, 1.55):
	set(value):
		window_cell_margin = Vector2(maxf(value.x, 0.0), maxf(value.y, 0.0))
		_refresh()
@export_range(0.0, 1.0) var window_lit_ratio: float = 0.4:
	set(value):
		window_lit_ratio = clampf(value, 0.0, 1.0)
		_refresh()
@export var window_color: Color = Color("#f39abf"):
	set(value):
		window_color = value
		_refresh()
@export var window_hot_color: Color = Color("#ffe4ee"):
	set(value):
		window_hot_color = value
		_refresh()
@export_range(0.0, 1.0) var window_alpha: float = 0.88:
	set(value):
		window_alpha = clampf(value, 0.0, 1.0)
		_refresh()
@export var window_variation_seed: int = 0:
	set(value):
		window_variation_seed = value
		_refresh()

@export_group("Feel")
@export var reveal_duration: float = 0.85
@export var clickable: bool = true
@export var hover_color: Color = Color(1.0, 0.76, 0.88, 0.42)

var _hovered := false
var _revealed := true
var _reveal_tween: Tween

@onready var _windows_rect: ColorRect = get_node_or_null("Windows")
@onready var _click_area: Area2D = get_node_or_null("ClickArea")
@onready var _collision_shape: CollisionShape2D = get_node_or_null("ClickArea/CollisionShape2D")


func _ready() -> void:
	if not Engine.is_editor_hint():
		if _click_area:
			_click_area.input_event.connect(_on_click_area_input_event)
			_click_area.mouse_entered.connect(_on_mouse_entered)
			_click_area.mouse_exited.connect(_on_mouse_exited)
	_refresh()

	if not Engine.is_editor_hint() and _click_area:
		_click_area.input_pickable = visible
		if _collision_shape and _collision_shape.shape is RectangleShape2D:
			_collision_shape.disabled = not visible


func _refresh() -> void:
	queue_redraw()
	if is_node_ready():
		_update_click_shape()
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
	var extra := 0.0
	if roof_style != RoofStyle.FLAT:
		extra = roof_height
	shape.size = Vector2(building_size.x + annex_width, building_size.y + extra)
	_collision_shape.position = Vector2(0.0, -(building_size.y + extra) * 0.5)


func _update_windows() -> void:
	if not _windows_rect:
		return

	var facade := _get_facade_rect()
	_windows_rect.visible = windows_visible and facade.size.x > 4.0 and facade.size.y > 4.0
	if not _windows_rect.visible:
		return

	_windows_rect.position = facade.position
	_windows_rect.size = facade.size

	var material := _windows_rect.material as ShaderMaterial
	if material == null:
		return
	if not material.resource_local_to_scene:
		material = material.duplicate() as ShaderMaterial
		material.resource_local_to_scene = true
		_windows_rect.material = material

	material.set_shader_parameter("facade_size", facade.size)
	material.set_shader_parameter("cell_size", window_cell_size)
	material.set_shader_parameter("cell_margin", window_cell_margin)
	material.set_shader_parameter("lit_ratio", window_lit_ratio)
	material.set_shader_parameter("base_alpha", window_alpha)
	material.set_shader_parameter("window_color", window_color)
	material.set_shader_parameter("hot_color", window_hot_color)
	var instance_seed := absi(hash(display_name) + growth_stage * 131 + window_variation_seed) % 100003
	material.set_shader_parameter("seed", float(instance_seed) * 0.017)


func _get_facade_rect() -> Rect2:
	var width := maxf(8.0, building_size.x - window_padding.x * 2.0)
	var height := maxf(8.0, building_size.y - window_padding.y * 2.0)
	var left := -building_size.x * 0.5 + window_padding.x
	var top := -building_size.y + window_padding.y
	return Rect2(left, top, width, height)


func get_window_rect() -> Rect2:
	return _get_facade_rect()


func _draw() -> void:
	var width := building_size.x
	var height := building_size.y
	var half := width * 0.5

	_draw_annex(half, height)

	# The main silhouette.
	draw_rect(Rect2(-half, -height, width, height), body_color)

	match roof_style:
		RoofStyle.PITCHED:
			_draw_pitched_roof(half, height)
		RoofStyle.FLAT:
			_draw_flat_roof(half, height)
		RoofStyle.STEPPED:
			_draw_stepped_roof(half, height)
		RoofStyle.SPIRE:
			_draw_spire_roof(half, height)
		RoofStyle.CROWN:
			_draw_crown_roof(half, height)

	_draw_antenna(half, height)
	_draw_roof_light(half, height)

	# A whisper of neon catches the top edge of the silhouette.
	if edge_color.a > 0.0:
		draw_line(
			Vector2(-half + 2.0, -height + 1.0),
			Vector2(half - 2.0, -height + 1.0),
			edge_color,
			1.0
		)

	if _hovered and not Engine.is_editor_hint():
		_draw_hover_outline(half, height)


func _draw_annex(half: float, height: float) -> void:
	if annex_width <= 0.0:
		return
	var annex_height := height * annex_height_ratio
	var x := half if annex_side > 0 else -half - annex_width
	draw_rect(Rect2(x, -annex_height, annex_width, annex_height), body_color)
	draw_line(Vector2(x, -annex_height + 1.0), Vector2(x + annex_width, -annex_height + 1.0), edge_color, 1.0)


func _draw_pitched_roof(half: float, height: float) -> void:
	var overhang := 10.0
	var peak_y := -height - roof_height
	var roof := PackedVector2Array([
		Vector2(-half - overhang, -height + 4.0),
		Vector2(0.0, peak_y),
		Vector2(half + overhang, -height + 4.0),
	])
	draw_colored_polygon(roof, body_color)

	var chimney_x := half * 0.42
	var roof_line_y := -height - roof_height * (1.0 - absf(chimney_x) / (half + overhang))
	draw_rect(Rect2(chimney_x - 8.0, roof_line_y - 24.0, 16.0, 30.0), body_color)

	# Gable trim.
	draw_polyline(roof, edge_color, 1.0)


func _draw_flat_roof(half: float, height: float) -> void:
	if roof_height <= 0.0:
		return
	var block_width := building_size.x * roof_width_ratio
	var block_x := (building_size.x - block_width) * 0.5 * roof_offset_ratio
	var block_height := roof_height * 0.42
	draw_rect(Rect2(block_x - block_width * 0.5, -height - block_height, block_width, block_height), body_color)
	draw_line(
		Vector2(block_x - block_width * 0.5, -height - block_height + 1.0),
		Vector2(block_x + block_width * 0.5, -height - block_height + 1.0),
		edge_color,
		1.0
	)


func _draw_stepped_roof(half: float, height: float) -> void:
	var block_width := building_size.x * roof_width_ratio
	var block_x := (building_size.x - block_width) * 0.5 * roof_offset_ratio
	draw_rect(Rect2(block_x - block_width * 0.5, -height - roof_height, block_width, roof_height), body_color)
	var cap_width := block_width * 0.56
	var cap_height := maxf(8.0, roof_height * 0.38)
	draw_rect(Rect2(-cap_width * 0.5, -height - roof_height - cap_height, cap_width, cap_height), body_color)
	draw_line(
		Vector2(block_x - block_width * 0.5, -height - roof_height + 1.0),
		Vector2(block_x + block_width * 0.5, -height - roof_height + 1.0),
		edge_color,
		1.0
	)


func _draw_spire_roof(half: float, height: float) -> void:
	var block_width := building_size.x * roof_width_ratio
	var block_x := (building_size.x - block_width) * 0.5 * roof_offset_ratio
	var block_height := maxf(10.0, roof_height * 0.5)
	draw_rect(Rect2(block_x - block_width * 0.5, -height - block_height, block_width, block_height), body_color)
	# A tapered mast makes the tallest towers feel needle-thin.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-block_width * 0.22, -height - block_height),
		Vector2(block_width * 0.22, -height - block_height),
		Vector2(0.0, -height - block_height - maxf(10.0, roof_height * 0.5)),
	]), body_color)


func _draw_crown_roof(half: float, height: float) -> void:
	var block_width := building_size.x * roof_width_ratio
	for index in 3:
		var width := block_width * (1.0 - float(index) * 0.22)
		var block_height := maxf(6.0, roof_height * 0.22)
		draw_rect(Rect2(-width * 0.5, -height - block_height * float(index + 1), width, block_height), body_color)


func _draw_antenna(half: float, height: float) -> void:
	if antenna_height <= 0.0:
		return
	var top := _roof_top(height)
	draw_line(Vector2(0.0, top), Vector2(0.0, top - antenna_height), body_color, 3.0)
	draw_line(Vector2(-3.0, top - antenna_height + 10.0), Vector2(3.0, top - antenna_height + 10.0), body_color, 1.5)


func _draw_roof_light(half: float, height: float) -> void:
	if not roof_light:
		return
	var top := _roof_top(height) - antenna_height
	if antenna_height <= 0.0:
		top = _roof_top(height)
	draw_circle(Vector2(0.0, top), 2.0, Color(1.0, 0.45, 0.68, 0.42))


func _roof_top(height: float) -> float:
	match roof_style:
		RoofStyle.PITCHED:
			return -height - roof_height
		RoofStyle.FLAT:
			return -height - roof_height * 0.42
		RoofStyle.STEPPED:
			return -height - roof_height - maxf(8.0, roof_height * 0.38)
		RoofStyle.SPIRE:
			return -height - maxf(10.0, roof_height * 0.5) - maxf(10.0, roof_height * 0.5)
		RoofStyle.CROWN:
			return -height - roof_height
	return -height


func _draw_hover_outline(half: float, height: float) -> void:
	var top := _roof_top(height)
	draw_rect(Rect2(-half, top, building_size.x, -top), hover_color, false, 1.5)
	var base_y := -2.0
	draw_line(Vector2(-half, base_y), Vector2(half, base_y), hover_color, 2.0)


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
