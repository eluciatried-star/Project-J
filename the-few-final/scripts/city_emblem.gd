@tool
class_name CityEmblem
extends Control
## Customisable city crest. Assign emblem_texture to use your own logo, or keep
## the built-in monogram and edit its letters, colours, name and subtitle.

@export var emblem_texture: Texture2D:
	set(value):
		emblem_texture = value
		_refresh()
@export var monogram: String = "V":
	set(value):
		monogram = value
		_refresh()
@export var city_name: String = "VESPERA":
	set(value):
		city_name = value
		_refresh()
@export var subtitle: String = "T H E   L A S T   H A V E N":
	set(value):
		subtitle = value
		_refresh()
@export var accent_color: Color = Color(0.99, 0.84, 0.92, 0.96):
	set(value):
		accent_color = value
		_refresh()
@export var line_color: Color = Color(0.94, 0.48, 0.68, 0.42):
	set(value):
		line_color = value
		_refresh()
@export var show_caption: bool = true:
	set(value):
		show_caption = value
		_refresh()

var _texture: TextureRect
var _monogram_label: Label
var _name_label: Label
var _subtitle_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh()


func _refresh() -> void:
	if not is_inside_tree():
		return
	_texture = get_node_or_null("EmblemTexture") as TextureRect
	_monogram_label = get_node_or_null("Monogram") as Label
	_name_label = get_node_or_null("CityName") as Label
	_subtitle_label = get_node_or_null("Subtitle") as Label
	if _texture:
		_texture.texture = emblem_texture
		_texture.visible = emblem_texture != null
		_texture.modulate = accent_color
	if _monogram_label:
		_monogram_label.text = monogram
		_monogram_label.visible = emblem_texture == null
		_monogram_label.add_theme_color_override("font_color", accent_color)
	if _name_label:
		_name_label.text = city_name.to_upper()
		_name_label.visible = show_caption
	if _subtitle_label:
		_subtitle_label.text = subtitle.to_upper()
		_subtitle_label.visible = show_caption
	queue_redraw()


func _draw() -> void:
	var center_x := size.x * 0.5
	var center_y := 39.0
	var left_edge := 26.0
	var right_edge := size.x - 26.0

	# Fine horizontal ornaments frame the crest without turning it into a box.
	draw_line(Vector2(left_edge, center_y), Vector2(center_x - 55.0, center_y), line_color, 1.0, true)
	draw_line(Vector2(center_x + 55.0, center_y), Vector2(right_edge, center_y), line_color, 1.0, true)
	_draw_diamond(Vector2(left_edge, center_y), 3.0, line_color)
	_draw_diamond(Vector2(right_edge, center_y), 3.0, line_color)
	_draw_diamond(Vector2(center_x - 49.0, center_y), 2.5, accent_color)
	_draw_diamond(Vector2(center_x + 49.0, center_y), 2.5, accent_color)

	var shield := PackedVector2Array([
		Vector2(center_x, 3.0),
		Vector2(center_x + 24.0, 12.0),
		Vector2(center_x + 34.0, 32.0),
		Vector2(center_x + 29.0, 57.0),
		Vector2(center_x, 75.0),
		Vector2(center_x - 29.0, 57.0),
		Vector2(center_x - 34.0, 32.0),
		Vector2(center_x - 24.0, 12.0),
		Vector2(center_x, 3.0),
	])
	draw_polyline(shield, line_color, 1.2, true)

	# A second, shorter facet gives the crest a little engraved depth.
	var inner_line := accent_color
	inner_line.a *= 0.34
	draw_line(Vector2(center_x - 24.0, 16.0), Vector2(center_x, 7.0), inner_line, 1.0, true)
	draw_line(Vector2(center_x, 7.0), Vector2(center_x + 24.0, 16.0), inner_line, 1.0, true)
	_draw_diamond(Vector2(center_x, 1.0), 3.0, accent_color)
	draw_circle(Vector2(center_x, 80.0), 1.6, line_color)


func _draw_diamond(center: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius, 0.0),
	]), color)
