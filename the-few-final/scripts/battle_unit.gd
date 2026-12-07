@tool
class_name BattleUnit
extends Node2D
## One temp battle unit. Builds a looping idle animation from a 100x100-frame
## sheet so every scene instance can switch between Soldier and Orc sheets in
## the inspector without hand-authoring SpriteFrames resources.

const FRAME_SIZE := 100

@export var display_name: String = "Unit"
@export_enum("Ally", "Enemy") var team: int = 0
@export var idle_sheet: Texture2D:
	set(value):
		idle_sheet = value
		_refresh()
@export_range(1.0, 20.0, 0.1) var sprite_scale: float = 9.0:
	set(value):
		sprite_scale = value
		_refresh()
@export_range(0.5, 24.0, 0.5) var animation_fps: float = 6.0:
	set(value):
		animation_fps = value
		_refresh()
@export var facing_left: bool = false:
	set(value):
		facing_left = value
		_refresh()
@export var tint: Color = Color.WHITE:
	set(value):
		tint = value
		_refresh()
@export_range(0.0, 0.99, 0.01) var idle_phase: float = 0.0:
	set(value):
		idle_phase = value
		_refresh()
## Y coordinate of the character's feet inside the 100px source frame.
@export var foot_pixel: float = 59.0:
	set(value):
		foot_pixel = value
		_refresh()

@onready var _sprite: AnimatedSprite2D = get_node_or_null("Sprite")


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	if _sprite == null:
		_sprite = get_node_or_null("Sprite") as AnimatedSprite2D
	if _sprite == null:
		return
	if idle_sheet == null:
		_sprite.sprite_frames = null
		return

	var frame_count: int = maxi(1, int(idle_sheet.get_width() / FRAME_SIZE))
	var frames := SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_loop("idle", true)
	frames.set_animation_speed("idle", maxf(animation_fps, 0.5))
	for index in frame_count:
		var atlas := AtlasTexture.new()
		atlas.atlas = idle_sheet
		atlas.region = Rect2(index * FRAME_SIZE, 0, FRAME_SIZE, FRAME_SIZE)
		frames.add_frame("idle", atlas)
	if frames.has_animation("default"):
		frames.remove_animation("default")

	_sprite.sprite_frames = frames
	_sprite.scale = Vector2(sprite_scale, sprite_scale)
	_sprite.flip_h = facing_left
	_sprite.modulate = tint
	# AnimatedSprite2D is centred on its 100x100 source frame. Shift it up so
	# the character's feet sit exactly on this node's position.
	_sprite.position = Vector2(0.0, -(foot_pixel - FRAME_SIZE * 0.5) * sprite_scale)
	_sprite.play("idle")
	_sprite.frame = int(round(idle_phase * frame_count)) % frame_count
