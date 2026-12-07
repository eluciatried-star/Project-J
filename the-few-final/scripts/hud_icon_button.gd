@tool
class_name HudIconButton
extends Button
## Reusable square icon action for the right-hand rail.

@export var icon_texture: Texture2D:
	set(value):
		icon_texture = value
		_refresh()
@export var icon_color: Color = Color("#f4d8e5"):
	set(value):
		icon_color = value
		_refresh()
@export_range(12.0, 64.0) var icon_size: float = 36.0:
	set(value):
		icon_size = value
		_refresh()

@onready var _icon: TextureRect = get_node_or_null("Icon")


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_refresh()


func _refresh() -> void:
	if not is_inside_tree():
		return
	if not _icon:
		_icon = get_node_or_null("Icon")
	if not _icon:
		return
	_icon.texture = icon_texture
	_icon.modulate = icon_color
	_icon.anchor_left = 0.5
	_icon.anchor_top = 0.5
	_icon.anchor_right = 0.5
	_icon.anchor_bottom = 0.5
	_icon.offset_left = -icon_size * 0.5
	_icon.offset_top = -icon_size * 0.5
	_icon.offset_right = icon_size * 0.5
	_icon.offset_bottom = icon_size * 0.5
