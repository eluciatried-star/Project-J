@tool
extends Control
## The moon is drawn rather than textured so it can glow softly at any size.

@export var moon_color: Color = Color("#fff0f6"):
	set(value):
		moon_color = value
		queue_redraw()
@export var halo_color: Color = Color(1.0, 0.73, 0.89, 0.18):
	set(value):
		halo_color = value
		queue_redraw()
@export_range(2.0, 32.0) var halo_steps: float = 7.0:
	set(value):
		halo_steps = value
		queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.25
	var steps := int(maxf(halo_steps, 1.0))
	for index in range(steps, 0, -1):
		var fraction := float(index) / float(steps)
		var halo := halo_color
		halo.a *= (1.0 - fraction) * 0.7
		draw_circle(center, radius + fraction * radius * 1.8, halo)
	draw_circle(center, radius, moon_color)
	# A faint, cool crater keeps the disc from feeling like a flat sticker.
	draw_circle(center + Vector2(-radius * 0.22, -radius * 0.14), radius * 0.18, Color(0.93, 0.82, 0.9, 0.45))
