extends Node2D
## Cascada `a`: capa visual por encima de los personajes (z=20) y por debajo
## de los tiles de primer plano (z=30) y del velo oscuro (z=50).
## Cada `a` inicia una caída de agua en su columna; si hay varios `a` en la
## misma columna se funden en una sola cascada desde el más alto. El patrón
## de líneas se calcula con la coordenada Y absoluta y el tiempo global de la
## capa, así que las cascadas apiladas comparten fase y no hay costuras.
## Es puramente visual y traspasable (sin colisiones). Al cruzar una
## plataforma `=`, un bloque `#` o una plataforma móvil `-`, salpica.

const TILE := 24.0
const SCREEN_WIDTH := 384.0
const SCREEN_HEIGHT := 216.0

## Opacidad alta (80-90 %) para intuir al sapo detrás sin ocultarlo del todo.
const BASE_COLOR := Color(0.08, 0.38, 0.76, 0.76)
const LIGHT_BAND := Color(0.18, 0.56, 0.94, 0.12)
const EDGE_COLOR := Color(0.04, 0.21, 0.48, 0.30)
const FOAM_TOP := Color(0.82, 0.95, 1.0, 0.45)
const STREAK_COLOR := Color(0.90, 0.98, 1.0, 1.0)

## Cada carril: [x_local, ancho, velocidad_px_s, periodo, longitud_visible,
## desfase, alfa]. Todos bajan (la fase usa y - velocidad * tiempo).
const LANES := [
	[2.0, 3.0, 112.0, 40.0, 14.0, 0.0, 0.50],
	[7.5, 2.0, 138.0, 34.0, 11.0, 9.0, 0.40],
	[12.0, 4.0, 96.0, 48.0, 18.0, 21.0, 0.44],
	[18.5, 2.0, 124.0, 38.0, 12.0, 5.0, 0.46],
]

const WATERFALL_Z := 20
const SPLASH_RATE := 16.0
const SPLASH_GRAVITY := 340.0
const SPLASH_LIGHT := Color(0.72, 0.92, 1.0, 1.0)
const SPLASH_WHITE := Color(0.95, 0.99, 1.0, 1.0)

var _rows: Array = []
## Inicios de cascada (Vector2i(columna, fila)): el `a` más alto de cada columna.
var _starts: Array = []
## Superficies estáticas `#`/`=` que la cascada golpea (Vector2i(columna, fila)).
var _static_surfaces: Array = []
var _time := 0.0
var _particles: Array = []
var _emit_accum := 0.0
var _rng := RandomNumberGenerator.new()


static func waterfall_starts(rows: Array) -> Array:
	# Un único inicio por columna (el `a` más alto): los `a` apilados debajo
	# forman parte de la misma caída y no reinician la animación.
	var starts: Array = []
	for c in range(16):
		for r in range(rows.size()):
			var row: String = rows[r]
			if c < row.length() and row[c] == "a":
				starts.append(Vector2i(c, r))
				break
	return starts


static func splash_surfaces(rows: Array) -> Array:
	# Cara superior de cada bloque `#` o plataforma `=` estática que recibe
	# agua: sólo la primera casilla sólida de cada tramo vertical. Las
	# plataformas móviles `-` se comprueban en tiempo real por su posición.
	var surfaces: Array = []
	for start_value in waterfall_starts(rows):
		var start: Vector2i = start_value
		var c := start.x
		for r in range(start.y + 1, rows.size()):
			var row: String = rows[r]
			if c >= row.length():
				continue
			var cell := row[c]
			if not (cell in ["#", "="]):
				continue
			var above := ""
			var above_row: String = rows[r - 1]
			if c < above_row.length():
				above = above_row[c]
			if not (above in ["#", "="]):
				surfaces.append(Vector2i(c, r))
	return surfaces


func setup(rows: Array) -> void:
	_rows = rows.duplicate()
	_starts = waterfall_starts(_rows)
	_static_surfaces = splash_surfaces(_rows)
	z_index = WATERFALL_Z
	position = Vector2.ZERO
	queue_redraw()


func _ready() -> void:
	add_to_group("waterfalls")
	z_index = WATERFALL_Z
	_rng.seed = 0x51A70


func _process(delta: float) -> void:
	_time += delta
	_update_splashes(delta)
	queue_redraw()


## Puntos donde salpica el agua ahora mismo: superficies estáticas bajo cada
## cascada más las plataformas móviles que en este instante se solapan con ella.
func _splash_points() -> Array:
	var points: Array = []
	for surface_value in _static_surfaces:
		var cell: Vector2i = surface_value
		points.append(Vector2(float(cell.x) * TILE + TILE * 0.5, float(cell.y) * TILE))
	var parent := get_parent()
	if parent == null:
		return points
	for node in get_tree().get_nodes_in_group("moving_platforms"):
		var platform := node as Node2D
		if platform == null or platform.get_parent() != parent:
			continue
		var platform_left := platform.position.x
		var platform_right := platform_left + TILE
		var platform_y := platform.position.y
		for start_value in _starts:
			var start: Vector2i = start_value
			var col_left := float(start.x) * TILE
			var start_y := float(start.y) * TILE
			if platform_y < start_y:
				continue
			var overlap_left := maxf(col_left, platform_left)
			var overlap_right := minf(col_left + TILE, platform_right)
			if overlap_right > overlap_left:
				points.append(Vector2((overlap_left + overlap_right) * 0.5, platform_y))
	return points


func _update_splashes(delta: float) -> void:
	var points := _splash_points()
	if points.is_empty():
		_emit_accum = 0.0
	else:
		_emit_accum += delta * SPLASH_RATE * float(points.size())
		var emitted := 0
		while _emit_accum >= 1.0 and emitted < 12:
			_emit_accum -= 1.0
			emitted += 1
			var point: Vector2 = points[_rng.randi_range(0, points.size() - 1)]
			_spawn_splash(point)

	for i in range(_particles.size() - 1, -1, -1):
		var item: Dictionary = _particles[i]
		var pos: Vector2 = item["pos"]
		var vel: Vector2 = item["vel"]
		var life: float = float(item["life"]) - delta
		if life <= 0.0:
			_particles.remove_at(i)
			continue
		vel.y += SPLASH_GRAVITY * delta
		pos += vel * delta
		if pos.y > SCREEN_HEIGHT + 4.0:
			_particles.remove_at(i)
			continue
		item["pos"] = pos
		item["vel"] = vel
		item["life"] = life
		_particles[i] = item


func _spawn_splash(point: Vector2) -> void:
	var particle := {
		"pos": point + Vector2(_rng.randf_range(-4.0, 4.0), -1.0),
		"vel": Vector2(_rng.randf_range(-1.0, 1.0) * _rng.randf_range(18.0, 46.0), -_rng.randf_range(42.0, 92.0)),
		"life": 0.0,
		"max_life": 0.0,
		"size": 2.0 if _rng.randf() < 0.35 else 1.0,
		"color": SPLASH_LIGHT if _rng.randf() < 0.6 else SPLASH_WHITE,
	}
	var max_life := _rng.randf_range(0.26, 0.44)
	particle["life"] = max_life
	particle["max_life"] = max_life
	_particles.append(particle)


func _draw() -> void:
	for start_value in _starts:
		var start: Vector2i = start_value
		_draw_column(start.x, start.y)
	for item in _particles:
		var pos: Vector2 = item["pos"]
		var size: float = float(item["size"])
		var base_color: Color = item["color"]
		var alpha: float = clampf(float(item["life"]) / float(item["max_life"]), 0.0, 1.0)
		draw_rect(Rect2(roundf(pos.x - size * 0.5), roundf(pos.y - size * 0.5), size, size), Color(base_color.r, base_color.g, base_color.b, alpha))


func _draw_column(col: int, start_row: int) -> void:
	var x0 := float(col) * TILE
	var y0 := float(start_row) * TILE
	var height := SCREEN_HEIGHT - y0
	if height <= 0.0:
		return
	# Fondo azul de la cascada, de ancho completo del tile.
	draw_rect(Rect2(x0, y0, TILE, height), BASE_COLOR)
	# Banda central algo más clara y bordes más oscuros.
	draw_rect(Rect2(x0 + 2.0, y0, TILE - 4.0, height), LIGHT_BAND)
	draw_rect(Rect2(x0, y0, 1.0, height), EDGE_COLOR)
	draw_rect(Rect2(x0 + TILE - 1.0, y0, 1.0, height), EDGE_COLOR)
	# Líneas verticales blancas que bajan en bucle. Se usa la Y absoluta de
	# pantalla para que dos tramos apilados queden perfectamente en fase.
	for lane_value in LANES:
		var lane: Array = lane_value
		var lane_x: float = float(lane[0])
		var lane_w: float = float(lane[1])
		var speed: float = float(lane[2])
		var period: float = float(lane[3])
		var dash: float = float(lane[4])
		var offset: float = float(lane[5])
		var lane_alpha: float = float(lane[6])
		var shift := speed * _time - offset
		var dash_y := y0 - fposmod(y0 - shift, period)
		if dash_y + dash <= y0:
			dash_y += period
		while dash_y < SCREEN_HEIGHT:
			var top := maxf(dash_y, y0)
			var bottom := minf(dash_y + dash, SCREEN_HEIGHT)
			if bottom > top:
				draw_rect(
					Rect2(x0 + lane_x, top, lane_w, bottom - top),
					Color(STREAK_COLOR.r, STREAK_COLOR.g, STREAK_COLOR.b, lane_alpha)
				)
			dash_y += period
	# Espuma clara justo en el borde superior del tile de inicio.
	draw_rect(Rect2(x0, y0, TILE, 2.0), FOAM_TOP)
