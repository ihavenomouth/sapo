extends Node2D
## Capa de iluminación aditiva de las velas `i` y las luciérnagas `l`.
## Vive en z=60: por encima de todos los tiles (z=30), de las entidades y del
## velo de las salas oscuras (z=50), pero por debajo de HUD, título y fundidos
## (que van en CanvasLayer). Así una vela ilumina de verdad una sala oscura.
##
## Cada luz se dibuja como zonas circulares concéntricas acumulativas:
## - Vela `i`: radio total 1,5 tiles (36 px). Zona interior de 0,5 tile (12 px)
##   la más iluminada; anillo hasta 1 tile (24 px) menos iluminado; anillo
##   hasta 1,5 tiles (36 px) levemente iluminado. Luz cálida.
## - Luciérnaga `l`: radio total 0,5 tile (12 px), con las mismas tres zonas
##   proporcionales. Luz blanquecina/azulada, no tan cálida.

const TILE := 24.0
const LIGHTING_Z := 60

## Vela `i`: 1,5 tiles de radio (36 px), zonas a 0,5 / 1 / 1,5 tiles.
const CANDLE_RADIUS := 36.0
const CANDLE_INNER_RADIUS := 12.0
const CANDLE_MIDDLE_RADIUS := 24.0
const CANDLE_ZONE_RADII := [36.0, 24.0, 12.0]
## Colores acumulativos (de fuera hacia dentro) con blend aditivo.
const CANDLE_ZONE_COLORS := [
	Color(1.0, 0.50, 0.16, 0.07),
	Color(1.0, 0.58, 0.22, 0.11),
	Color(1.0, 0.68, 0.32, 0.20),
]

## Luciérnaga `l`: 0,5 tile de radio (12 px). Dentro de ese único medio tile
## se mantienen tres zonas acumulativas (4, 8 y 12 px) para que la luz tenga
## el mismo aspecto en capas que la vela, sólo que mucho más pequeña y fría.
const FIREFLY_RADIUS := 12.0
const FIREFLY_ZONE_RADII := [12.0, 8.0, 4.0]
const FIREFLY_ZONE_COLORS := [
	Color(0.78, 0.92, 1.0, 0.08),
	Color(0.86, 0.96, 1.0, 0.12),
	Color(0.95, 0.99, 1.0, 0.22),
]

const FLICKER_SPEED := 11.0
const FLICKER_AMOUNT := 0.06
const FIREFLY_PULSE_SPEED := 4.2
const FIREFLY_PULSE_AMOUNT := 0.12

var _candle_cells: Array = []
var _time := 0.0


## Celdas `i` (velas) del mapa, como Vector2i(columna, fila).
static func candle_cells(rows: Array) -> Array:
	var cells: Array = []
	for r in range(rows.size()):
		var row: String = rows[r]
		for c in range(row.length()):
			if row[c] == "i":
				cells.append(Vector2i(c, r))
	return cells


## Celdas `l` (luciérnagas) del mapa, como Vector2i(columna, fila).
static func firefly_cells(rows: Array) -> Array:
	var cells: Array = []
	for r in range(rows.size()):
		var row: String = rows[r]
		for c in range(row.length()):
			if row[c] == "l":
				cells.append(Vector2i(c, r))
	return cells


static func has_lights(rows: Array) -> bool:
	return not candle_cells(rows).is_empty() or not firefly_cells(rows).is_empty()


## Radio total de la luz de un símbolo (`i` vela, `l` luciérnaga).
static func light_radius(symbol: String) -> float:
	if symbol == "i":
		return CANDLE_RADIUS
	if symbol == "l":
		return FIREFLY_RADIUS
	return 0.0


## Radios de las zonas de luz, de la más exterior a la más interior.
static func zone_radii(symbol: String) -> Array:
	if symbol == "i":
		return CANDLE_ZONE_RADII.duplicate()
	if symbol == "l":
		return FIREFLY_ZONE_RADII.duplicate()
	return []


## Color base de la luz (sin alfa) para distinguir la vela cálida de la
## luciérnaga blanquecina.
static func light_color(symbol: String) -> Color:
	if symbol == "i":
		return Color(1.0, 0.58, 0.22)
	if symbol == "l":
		return Color(0.86, 0.96, 1.0)
	return Color.WHITE


func setup(rows: Array) -> void:
	_candle_cells = candle_cells(rows)
	z_index = LIGHTING_Z
	position = Vector2.ZERO
	queue_redraw()


func _ready() -> void:
	add_to_group("lighting_layers")
	z_index = LIGHTING_Z
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive


func _process(delta: float) -> void:
	_time += delta
	# La llama parpadea y las luciérnagas se mueven: hay que redibujar.
	queue_redraw()


func _draw() -> void:
	for cell_value in _candle_cells:
		var cell: Vector2i = cell_value
		var center := Vector2(float(cell.x) * TILE + TILE * 0.5, float(cell.y) * TILE + TILE * 0.5)
		var phase := float(cell.x) * 1.7 + float(cell.y) * 2.3
		var flicker := 1.0 + sin(_time * FLICKER_SPEED + phase) * FLICKER_AMOUNT
		_draw_zones(center, CANDLE_ZONE_RADII, CANDLE_ZONE_COLORS, flicker)
		# Núcleo cálido extra sobre la llama de la vela (la vela mira hacia arriba).
		var flame := Vector2(center.x, float(cell.y) * TILE + 4.0)
		draw_circle(flame, 3.0, Color(1.0, 0.78, 0.36, 0.22 * flicker))

	var parent := get_parent()
	if parent == null:
		return
	for node in get_tree().get_nodes_in_group("fireflies"):
		var firefly := node as Node2D
		if firefly == null or not parent.is_ancestor_of(firefly):
			continue
		var center := firefly.position + Vector2(TILE * 0.5, TILE * 0.5)
		var phase: float = float(firefly.get("phase")) if firefly.get("phase") != null else 0.0
		var pulse := 1.0 + sin(_time * FIREFLY_PULSE_SPEED + phase) * FIREFLY_PULSE_AMOUNT
		_draw_zones(center, FIREFLY_ZONE_RADII, FIREFLY_ZONE_COLORS, pulse)


func _draw_zones(center: Vector2, radii: Array, colors: Array, strength: float) -> void:
	for i in range(radii.size()):
		var radius: float = float(radii[i])
		var color: Color = colors[i]
		draw_circle(center, radius, Color(color.r, color.g, color.b, color.a * strength))
