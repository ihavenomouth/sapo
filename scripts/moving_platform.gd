extends AnimatableBody2D
## Plataforma móvil horizontal de 1 tile. Se dibuja con el mismo estilo que
## las plataformas `=` y recorre en vaivén las casillas `-` contiguas del
## mapa: empieza en el centro del recorrido (mitad exacta también con un
## número par de casillas) y se mueve primero hacia la derecha.

const TILE := 24.0
const SPEED := 48.0
## Altura del tablón (lo demás del tile es aire).
const BOARD_HEIGHT := 11.0
const WaterfallLayerScript := preload("res://scripts/waterfall_layer.gd")
const Blackout := preload("res://scripts/blackout_style.gd")

var start_col := 0
var map_row := 0
var run_length := 1
var min_x := 0.0
var max_x := 0.0
var initial_x := 0.0
var direction := 1
## En mapas "_dark" el tablón es una silueta negra.
var blackout: bool = false


func setup(col: int, row: int, length: int) -> void:
	start_col = col
	map_row = row
	run_length = maxi(1, length)
	min_x = float(start_col) * TILE
	max_x = float(start_col + run_length - 1) * TILE
	initial_x = (min_x + max_x) * 0.5
	direction = 1
	position = Vector2(initial_x, float(map_row) * TILE)


func _ready() -> void:
	add_to_group("moving_platforms")
	collision_layer = 2
	collision_mask = 0
	var collision := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(TILE, TILE)
	collision.shape = box
	collision.position = Vector2(TILE * 0.5, TILE * 0.5)
	collision.one_way_collision = true
	add_child(collision)


func _physics_process(delta: float) -> void:
	if max_x - min_x <= 0.001:
		queue_redraw()
		return
	var next_x := position.x + float(direction) * SPEED * delta
	if next_x >= max_x:
		position.x = max_x
		direction = -1
	elif next_x <= min_x:
		position.x = min_x
		direction = 1
	else:
		position.x = next_x
	# La silueta azul de la parte del tablón que queda detrás de una cascada
	# depende de la posición actual: hay que redibujar al moverse (si no, se
	# quedaría congelada la zona calculada al cargar el nivel).
	queue_redraw()


## Tramos del tablón que en este instante quedan dentro de una columna de
## cascada `a` (en coordenadas locales del tile). La plataforma se dibuja en
## primer plano (z=30), pero donde el agua la cubre se pinta como silueta azul
## muy oscuro; el resto conserva el tablón normal.
func waterfall_overlap_rects() -> Array:
	var result: Array = []
	var parent := get_parent()
	if parent == null:
		return result
	var layer := parent.get_node_or_null("WaterfallLayer")
	if layer == null:
		return result
	var starts_value: Variant = layer.get("_starts")
	if not (starts_value is Array):
		return result
	var board_rect := Rect2(position, Vector2(TILE, BOARD_HEIGHT))
	for start_value in starts_value:
		var start: Vector2i = start_value
		var column_rect := Rect2(float(start.x) * TILE, float(start.y) * TILE, TILE, 216.0 - float(start.y) * TILE)
		var overlap := board_rect.intersection(column_rect)
		if overlap.size.x > 0.0 and overlap.size.y > 0.0:
			result.append(Rect2(overlap.position.x - position.x, overlap.position.y - position.y, overlap.size.x, overlap.size.y))
	return result


## Silueta de la parte del tablón que queda detrás de la cascada. La usa
## WaterfallLayer.behind_entities() para detectar también las plataformas
## (aunque su dibujo real va en z=30 y pinta su propio recorte).
func draw_waterfall_silhouette(canvas: CanvasItem, origin: Vector2) -> void:
	for overlap_value in waterfall_overlap_rects():
		var overlap: Rect2 = overlap_value
		canvas.draw_rect(Rect2(origin + overlap.position, overlap.size), WaterfallLayerScript.SILHOUETTE_COLOR)


func _draw() -> void:
	if blackout:
		draw_rect(Rect2(0.0, 0.0, TILE, BOARD_HEIGHT), Blackout.BLACK)
		return
	# Mismo tablón que las plataformas `=` (coordenadas locales al tile).
	draw_rect(Rect2(0.0, 0.0, TILE, 7.0), Color("#c58b4a"))
	draw_rect(Rect2(0.0, 0.0, TILE, 2.0), Color("#e3b06a"))
	draw_rect(Rect2(0.0, 7.0, TILE, 4.0), Color("#6b4326"))
	draw_rect(Rect2(11.0, 0.0, 2.0, 7.0), Color("#9a6735"))
	# Zonas del tablón que quedan detrás de la cascada: silueta azul oscuro.
	for overlap_value in waterfall_overlap_rects():
		var overlap: Rect2 = overlap_value
		draw_rect(overlap, WaterfallLayerScript.SILHOUETTE_COLOR)
