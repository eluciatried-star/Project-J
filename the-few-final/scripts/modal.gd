class_name CityModal
extends Control
## A single modal dialog used by every corner of the city HUD.

@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _confirm: Button = %ConfirmButton
@onready var _cancel: Button = %CancelButton
@onready var _dim: ColorRect = %Dim

var _confirm_action: Callable
var _cancel_action: Callable
var _fade_tween: Tween


func _ready() -> void:
	hide()
	_confirm.pressed.connect(_on_confirm_pressed)
	_cancel.pressed.connect(_on_cancel_pressed)
	_dim.gui_input.connect(_on_dim_input)


func open(
	title_text: String,
	body_text: String,
	confirm_text: String = "RETURN",
	confirm_action: Callable = Callable(),
	cancel_text: String = "",
	cancel_action: Callable = Callable()
) -> void:
	_title.text = title_text
	_body.text = body_text
	_confirm.text = confirm_text
	_confirm_action = confirm_action
	_cancel_action = cancel_action
	_cancel.visible = not cancel_text.is_empty()
	if _cancel.visible:
		_cancel.text = cancel_text

	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	show()
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.16)
	_confirm.grab_focus.call_deferred()


func close() -> void:
	if not visible:
		return
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 0.0, 0.12)
	_fade_tween.tween_callback(hide)


func is_open() -> bool:
	return visible


func _on_confirm_pressed() -> void:
	var action := _confirm_action
	close()
	if action.is_valid():
		action.call()


func _on_cancel_pressed() -> void:
	var action := _cancel_action
	close()
	if action.is_valid():
		action.call()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			close()
