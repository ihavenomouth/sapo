extends Control
## HUD de prototipo: dos marcos amarillos (hacha y llave).

const FRAME := Vector2(26.0, 26.0)
const FRAME_Y := 4.0
const FRAME_X := 4.0
const GAP := 4.0
const Icons := preload("res://scripts/icons.gd")
const PixelifyFont := preload("res://assets/font/PixelifySans-Regular.ttf")
## El inventario es translúcido para no tapar al sapo cuando pasa por detrás
## (esquina superior izquierda).
const INVENTORY_ALPHA := 0.60
const MAP_NAME_DURATION := 2.0
const MAP_NAME_TEXT_SIZE := 12
const SCREEN_WIDTH := 384.0

var _has_axe: bool = false
var _has_key: bool = false
var _font: Font
var _map_name: String = ""
var _map_name_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = PixelifyFont
	modulate = Color(1.0, 1.0, 1.0, INVENTORY_ALPHA)
	GameState.inventory_changed.connect(_on_inventory_changed)
	_on_inventory_changed()


func _process(delta: float) -> void:
	if _map_name_time > 0.0:
		_map_name_time = maxf(_map_name_time - delta, 0.0)
		queue_redraw()


## Muestra temporalmente el identificador de la pantalla actual (atajo U).
func show_map_name(map_id: String) -> void:
	_map_name = map_id
	_map_name_time = MAP_NAME_DURATION
	queue_redraw()


## Nombre que se está mostrando ahora mismo ("" si ya se ocultó).
func displayed_map_name() -> String:
	return _map_name if _map_name_time > 0.0 else ""


## True si el rótulo del mapa sigue visible.
func is_map_name_visible() -> bool:
	return _map_name_time > 0.0


func _on_inventory_changed() -> void:
	_has_axe = GameState.has_axe
	_has_key = GameState.has_key
	queue_redraw()


func _draw() -> void:
	_draw_frame(Vector2(FRAME_X, FRAME_Y), _has_axe, "axe")
	_draw_frame(Vector2(FRAME_X + FRAME.x + GAP, FRAME_Y), _has_key, "key")
	if _map_name_time > 0.0 and _font != null:
		_draw_map_name()


func _draw_map_name() -> void:
	var text := "MAPA %s" % _map_name
	var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, MAP_NAME_TEXT_SIZE)
	var panel := Rect2(SCREEN_WIDTH - text_size.x - 14.0, 4.0, text_size.x + 10.0, 18.0)
	draw_rect(panel, Color(0.04, 0.05, 0.09, 0.82))
	draw_rect(panel, Color(0.95, 0.79, 0.30, 0.75), false, 1.0)
	draw_string(_font, Vector2(panel.position.x + 5.0, panel.position.y + 13.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, MAP_NAME_TEXT_SIZE, Color("#ffe9a3"))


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
