extends TextureButton
## The rift: a slow-breathing portal button with a soft additive halo.

@export_range(0.0, 0.08) var idle_pulse: float = 0.018
@export var pulse_speed: float = 2.8

@onready var _halo: TextureRect = get_node_or_null("Halo")

var _hovered := false
var _breath_tween: Tween


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pivot_offset = size * 0.5
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_start_breathing()
	if _halo:
		_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		pivot_offset = size * 0.5


func _start_breathing() -> void:
	if _breath_tween and _breath_tween.is_valid():
		_breath_tween.kill()
	_breath_tween = create_tween().set_loops()
	var up := 1.0 + idle_pulse
	var duration := maxf(pulse_speed, 0.4)
	_breath_tween.tween_property(self, "scale", Vector2(up, up), duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_breath_tween.tween_property(self, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_mouse_entered() -> void:
	_hovered = true
	if _halo:
		var glow_tween := create_tween()
		glow_tween.tween_property(_halo, "modulate:a", 0.5, 0.18)


func _on_mouse_exited() -> void:
	_hovered = false
	if _halo:
		var glow_tween := create_tween()
		glow_tween.tween_property(_halo, "modulate:a", 0.24, 0.24)
