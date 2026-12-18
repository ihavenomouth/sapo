extends Control
## HUD de prototipo: dos marcos amarillos (hacha y llave).

const FRAME := Vector2(26.0, 26.0)
const FRAME_Y := 4.0
const FRAME_X := 4.0
const GAP := 4.0
const Icons := preload("res://scripts/icons.gd")

var _has_axe: bool = false
var _has_key: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.inventory_changed.connect(_on_inventory_changed)
	_on_inventory_changed()


func _on_inventory_changed() -> void:
	_has_axe = GameState.has_axe
	_has_key = GameState.has_key
	queue_redraw()


func _draw() -> void:
	_draw_frame(Vector2(FRAME_X, FRAME_Y), _has_axe, "axe")
	_draw_frame(Vector2(FRAME_X + FRAME.x + GAP, FRAME_Y), _has_key, "key")


func _draw_frame(pos: Vector2, filled: bool, kind: String) -> void:
	draw_rect(Rect2(pos, FRAME), Color("#f2c94c"))
	draw_rect(Rect2(pos + Vector2(2.0, 2.0), FRAME - Vector2(4.0, 4.0)), Color("#14121a"))
	if not filled:
		return

	var center := pos + FRAME * 0.5
	if kind == "axe":
		draw_rect(Rect2(center + Vector2(-1.0, -5.0), Vector2(3.0, 12.0)), Color("#8b5a2b"))
		draw_rect(Rect2(center + Vector2(-6.0, -7.0), Vector2(12.0, 5.0)), Color("#c4cbd3"))
		draw_rect(Rect2(center + Vector2(-6.0, -2.0), Vector2(3.0, 3.0)), Color("#7f8994"))
	else:
		Icons.draw_key(self, center - Vector2(8.0, 8.0))
