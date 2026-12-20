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
## Animación de recogida: el marco del objeto nuevo encoge un poco, rebota
## hasta 1,30×, sube 3 px y vuelve a su tamaño con un destello en el borde.
const INVENTORY_POP_DURATION := 0.34
const INVENTORY_POP_ATTACK := 0.28
const INVENTORY_POP_START := 0.82
const INVENTORY_POP_PEAK := 1.30
const INVENTORY_POP_LIFT := 3.0

var _has_axe: bool = false
var _has_key: bool = false
var _font: Font
var _map_name: String = ""
var _map_name_time: float = 0.0
var _axe_pop_time: float = -1.0
var _key_pop_time: float = -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = PixelifyFont
	modulate = Color(1.0, 1.0, 1.0, INVENTORY_ALPHA)
	GameState.inventory_changed.connect(_on_inventory_changed)
	_on_inventory_changed()


func _process(delta: float) -> void:
	var dirty := false
	if _map_name_time > 0.0:
		_map_name_time = maxf(_map_name_time - delta, 0.0)
		dirty = true
	if _axe_pop_time >= 0.0:
		_axe_pop_time += delta
		if _axe_pop_time >= INVENTORY_POP_DURATION:
			_axe_pop_time = -1.0
		dirty = true
	if _key_pop_time >= 0.0:
		_key_pop_time += delta
		if _key_pop_time >= INVENTORY_POP_DURATION:
			_key_pop_time = -1.0
		dirty = true
	if dirty:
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
	var had_axe := _has_axe
	var had_key := _has_key
	_has_axe = GameState.has_axe
	_has_key = GameState.has_key
	# Sólo rebota el marco que acaba de llenarse; si el objeto desaparece
	# (gastar la llave o reiniciar), se cancela cualquier animación pendiente.
	if _has_axe and not had_axe:
		_axe_pop_time = 0.0
	elif not _has_axe:
		_axe_pop_time = -1.0
	if _has_key and not had_key:
		_key_pop_time = 0.0
	elif not _has_key:
		_key_pop_time = -1.0
	queue_redraw()


## Escala del marco durante la animación de recogida: empieza en 0,82,
## alcanza 1,30 en el 28 % de la animación y vuelve suavemente a 1.
static func pop_scale(elapsed: float) -> float:
	var t := clampf(elapsed / INVENTORY_POP_DURATION, 0.0, 1.0)
	if t < INVENTORY_POP_ATTACK:
		var k := t / INVENTORY_POP_ATTACK
		return lerpf(INVENTORY_POP_START, INVENTORY_POP_PEAK, 1.0 - pow(1.0 - k, 2.0))
	var rest := (t - INVENTORY_POP_ATTACK) / (1.0 - INVENTORY_POP_ATTACK)
	return lerpf(INVENTORY_POP_PEAK, 1.0, smoothstep(0.0, 1.0, rest))


## Desplazamiento vertical (px) del marco durante la animación de recogida.
static func pop_lift(elapsed: float) -> float:
	var t := clampf(elapsed / INVENTORY_POP_DURATION, 0.0, 1.0)
	return -roundf(INVENTORY_POP_LIFT * sin(t * PI))


func is_pop_animating(kind: String) -> bool:
	return _axe_pop_time >= 0.0 if kind == "axe" else _key_pop_time >= 0.0


func _draw() -> void:
	_draw_frame(Vector2(FRAME_X, FRAME_Y), _has_axe, "axe", _axe_pop_time)
	_draw_frame(Vector2(FRAME_X + FRAME.x + GAP, FRAME_Y), _has_key, "key", _key_pop_time)
	if _map_name_time > 0.0 and _font != null:
		_draw_map_name()


func _draw_map_name() -> void:
	var text := "MAPA %s" % _map_name
	var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, MAP_NAME_TEXT_SIZE)
	var panel := Rect2(SCREEN_WIDTH - text_size.x - 14.0, 4.0, text_size.x + 10.0, 18.0)
	draw_rect(panel, Color(0.04, 0.05, 0.09, 0.82))
	draw_rect(panel, Color(0.95, 0.79, 0.30, 0.75), false, 1.0)
	draw_string(_font, Vector2(panel.position.x + 5.0, panel.position.y + 13.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, MAP_NAME_TEXT_SIZE, Color("#ffe9a3"))


func _draw_frame(pos: Vector2, filled: bool, kind: String, pop_time: float = -1.0) -> void:
	var animated := filled and pop_time >= 0.0
	var scale := pop_scale(pop_time) if animated else 1.0
	var center := pos + FRAME * 0.5 + Vector2(0.0, pop_lift(pop_time) if animated else 0.0)
	var flash := 0.0
	if animated:
		flash = clampf(1.0 - pop_time / (INVENTORY_POP_DURATION * 0.6), 0.0, 1.0)
	draw_set_transform(center, 0.0, Vector2.ONE * scale)
	var frame_rect := Rect2(-FRAME * 0.5, FRAME)
	if flash > 0.0:
		draw_rect(frame_rect.grow(1.0), Color(1.0, 0.95, 0.72, 0.55 * flash), false, 1.0)
	draw_rect(frame_rect, Color("#f2c94c").lerp(Color("#fff4bf"), flash))
	draw_rect(Rect2(-FRAME * 0.5 + Vector2(2.0, 2.0), FRAME - Vector2(4.0, 4.0)), Color("#14121a"))
	if filled:
		if kind == "axe":
			draw_rect(Rect2(-1.0, -5.0, 3.0, 12.0), Color("#8b5a2b"))
			draw_rect(Rect2(-6.0, -7.0, 12.0, 5.0), Color("#c4cbd3"))
			draw_rect(Rect2(-6.0, -2.0, 3.0, 3.0), Color("#7f8994"))
		else:
			Icons.draw_key(self, Vector2(-8.0, -8.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
