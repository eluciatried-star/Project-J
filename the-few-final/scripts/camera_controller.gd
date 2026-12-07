extends Camera2D
## Mouse camera for the city hub.
##
## Pan: hold middle mouse and drag.
## Zoom: mouse wheel around the cursor.

@export var min_zoom: float = 0.4
@export var max_zoom: float = 3.0
@export var zoom_step: float = 1.12
@export var pan_drag_buttons: Array[int] = [MOUSE_BUTTON_MIDDLE]

var _panning := false


func _ready() -> void:
	make_current()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP or mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var factor := zoom_step if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / zoom_step
			_zoom_at_mouse(factor)
			get_viewport().set_input_as_handled()
			return

		if mouse_event.button_index in pan_drag_buttons:
			_panning = mouse_event.pressed
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion and _panning:
		var motion_event := event as InputEventMouseMotion
		position -= motion_event.relative / maxf(zoom.x, 0.001)
		get_viewport().set_input_as_handled()


func _zoom_at_mouse(factor: float) -> void:
	var old_zoom := zoom.x
	var new_zoom := clampf(old_zoom * factor, min_zoom, max_zoom)
	if is_equal_approx(old_zoom, new_zoom):
		return

	var viewport_size := get_viewport_rect().size
	var mouse_offset := get_viewport().get_mouse_position() - viewport_size * 0.5
	position += mouse_offset * (1.0 / old_zoom - 1.0 / new_zoom)
	zoom = Vector2.ONE * new_zoom
