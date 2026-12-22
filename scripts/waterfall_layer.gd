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
const Blackout := preload("res://scripts/blackout_style.gd")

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
## Silueta azul muy oscuro de lo que queda detrás del agua (Lote 10). Se pinta
## en z=25: por encima de la cascada (z=20) y por debajo de los tiles en primer
## plano (z=30), que siguen tapando la silueta al cruzarse con ella.
const SILHOUETTE_COLOR := Color("#06172f")
const SILHOUETTE_Z := 25
## Entidades que se siluetean al quedar detrás de una cascada. Las plataformas
## móviles se dibujan en z=30 y pintan su propia silueta en su tablón.
const SILHOUETTE_GROUPS := ["player", "bats", "wasps", "hedgehogs", "fish", "snails", "moving_platforms", "fireballs"]
const SILHOUETTE_PLATFORM_HEIGHT := 11.0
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
var _silhouette_columns: Array = []
var _blackout: bool = false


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


func setup(rows: Array, blackout: bool = false) -> void:
	_rows = rows.duplicate()
	_blackout = blackout
	_starts = waterfall_starts(_rows)
	_static_surfaces = splash_surfaces(_rows)
	z_index = WATERFALL_Z
	position = Vector2.ZERO
	_build_silhouette_columns()
	queue_redraw()


func _ready() -> void:
	add_to_group("waterfalls")
	z_index = WATERFALL_Z
	_rng.seed = 0x51A70
	if _silhouette_columns.is_empty() and not _starts.is_empty():
		_build_silhouette_columns()


func _process(delta: float) -> void:
	_time += delta
	_update_splashes(delta)
	queue_redraw()


func _build_silhouette_columns() -> void:
	for child in get_children():
		if child.has_meta("waterfall_silhouette"):
			remove_child(child)
			child.queue_free()
	_silhouette_columns.clear()
	for start_value in _starts:
		var start: Vector2i = start_value
		var column := SilhouetteColumn.new()
		column.name = "SilhouetteCol%d" % start.x
		column.set_meta("waterfall_silhouette", true)
		column.layer = self
		column.col = start.x
		column.start_row = start.y
		column.silhouette_color = Blackout.BLACK if _blackout else SILHOUETTE_COLOR
		add_child(column)
		_silhouette_columns.append(column)


## Columnas máscara de las siluetas (una por inicio de cascada). Expuesto para
## las pruebas de orden de dibujo y recorte.
func silhouette_columns() -> Array:
	return _silhouette_columns.duplicate()


## Rectángulo que ocupa visualmente una entidad a efectos de "estar detrás de
## una cascada" (coordenadas locales del nivel).
static func entity_silhouette_rect(entity: Node2D) -> Rect2:
	if entity.is_in_group("player") or entity.is_in_group("bats") or entity.is_in_group("wasps") or entity.is_in_group("hedgehogs") or entity.is_in_group("fish"):
		return Rect2(entity.position, Vector2(TILE, TILE))
	if entity.is_in_group("snails"):
		return Rect2(entity.position, Vector2(TILE * 3.0, TILE * 2.0))
	if entity.is_in_group("moving_platforms"):
		return Rect2(entity.position, Vector2(TILE, SILHOUETTE_PLATFORM_HEIGHT))
	if entity.is_in_group("fireballs"):
		return Rect2(entity.position - Vector2(5.0, 5.0), Vector2(10.0, 10.0))
	return Rect2(entity.position, Vector2(TILE, TILE))


static func rect_behind_starts(starts: Array, rect: Rect2) -> bool:
	for start_value in starts:
		var start: Vector2i = start_value
		var column_rect := Rect2(float(start.x) * TILE, float(start.y) * TILE, TILE, SCREEN_HEIGHT - float(start.y) * TILE)
		if rect.intersects(column_rect):
			return true
	return false


func _entity_behind_any(entity: Node2D) -> bool:
	return rect_behind_starts(_starts, entity_silhouette_rect(entity))


## Entidades (sapo, murciélagos, plataformas móviles y bolas de fuego) que en
## este instante están espacialmente detrás de alguna columna de cascada.
func behind_entities() -> Array:
	var result: Array = []
	var parent := get_parent()
	if parent == null or not is_inside_tree():
		return result
	for group_name in SILHOUETTE_GROUPS:
		for node in get_tree().get_nodes_in_group(group_name):
			var entity := node as Node2D
			if entity == null or result.has(entity):
				continue
			if not parent.is_ancestor_of(entity):
				continue
			if not entity.has_method("draw_waterfall_silhouette"):
				continue
			if _entity_behind_any(entity):
				result.append(entity)
	return result


## Entidades que debe pintar como silueta una columna concreta: sólo las que
## están por detrás del agua (z < 20) e intersecan esa columna. Las plataformas
## móviles (z=30) quedan fuera porque dibujan su propia silueta en el tablón.
func entities_behind_column(col: int, start_row: int) -> Array:
	var result: Array = []
	var column_rect := Rect2(float(col) * TILE, float(start_row) * TILE, TILE, SCREEN_HEIGHT - float(start_row) * TILE)
	for entity in behind_entities():
		var entity2d := entity as Node2D
		if entity2d == null or entity2d.z_index >= WATERFALL_Z:
			continue
		if not entity_silhouette_rect(entity2d).intersects(column_rect):
			continue
		result.append(entity2d)
	return result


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
		"color": (Blackout.BLACK if _blackout else (SPLASH_LIGHT if _rng.randf() < 0.6 else SPLASH_WHITE)),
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
	# Fondo azul de la cascada, de ancho completo del tile (o silueta negra).
	draw_rect(Rect2(x0, y0, TILE, height), Blackout.color(BASE_COLOR, _blackout))
	if not _blackout:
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
					Blackout.color(Color(STREAK_COLOR.r, STREAK_COLOR.g, STREAK_COLOR.b, lane_alpha), _blackout)
				)
			dash_y += period
	# Espuma clara justo en el borde superior del tile de inicio.
	draw_rect(Rect2(x0, y0, TILE, 2.0), Blackout.color(FOAM_TOP, _blackout))


## Máscara de una columna de cascada: su única función es recortar a sus hijos
## (el lienzo de siluetas) a la forma del agua. No se dibuja a sí misma.
class SilhouetteColumn extends Node2D:
	var layer: Node2D
	var col: int = 0
	var start_row: int = 0
	var silhouette_color: Color = Color.WHITE

	func _ready() -> void:
		z_index = 25
		position = Vector2.ZERO
		clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		var canvas := SilhouetteCanvas.new()
		canvas.name = "Canvas"
		canvas.layer = layer
		canvas.col = col
		canvas.start_row = start_row
		canvas.silhouette_color = silhouette_color
		add_child(canvas)

	func _draw() -> void:
		# Área que define el recorte: exactamente la columna de agua.
		draw_rect(Rect2(float(col) * 24.0, float(start_row) * 24.0, 24.0, 216.0 - float(start_row) * 24.0), Color.WHITE)


## Lienzo que dibuja las entidades detrás de esta columna con el arte real de
## cada una (incluido aleteo, hachazo, muerte, estela...), pero un shader los
## tiñe por completo de `silhouette_color` conservando su alfa.
class SilhouetteCanvas extends Node2D:
	var layer: Node2D
	var col: int = 0
	var start_row: int = 0
	var silhouette_color: Color = Color.WHITE

	func _ready() -> void:
		z_index = 0
		var shader := Shader.new()
		shader.code = """
shader_type canvas_item;
render_mode unshaded;

uniform vec4 silhouette_color : source_color = vec4(0.024, 0.09, 0.184, 1.0);

void fragment() {
	COLOR = vec4(silhouette_color.rgb, COLOR.a * silhouette_color.a);
}
"""
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("silhouette_color", silhouette_color)
		self.material = material

	func _process(_delta: float) -> void:
		# Las entidades se mueven/animan: la silueta debe seguirlas cada frame.
		queue_redraw()

	func _draw() -> void:
		if layer == null:
			return
		for entity in layer.entities_behind_column(col, start_row):
			var entity2d := entity as Node2D
			if entity2d == null:
				continue
			entity2d.draw_waterfall_silhouette(self, entity2d.position)
