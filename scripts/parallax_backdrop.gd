extends Node2D
## Fondo lejano con micro-parallax y polvo flotante.
##
## Vive en z=-20, detrás de los tiles del nivel, y se añade a todas las salas.
## El fondo base es fijo; encima se dibujan dos capas de siluetas de mazmorra
## (arcos lejanos y pilares cercanos) que se desplazan como mucho 1,5 y 3 px
## en sentido contrario al movimiento horizontal/vertical del sapo dentro de
## la sala. El movimiento es deliberadamente diminuto: da profundidad sin
## mover la rejilla de juego ni afectar a colisiones.
##
## También dibuja motas de polvo a la deriva; en las salas oscuras (mapas con
## espacios en vez de puntos) son algo más visibles, como polvo iluminado
## por las velas y luciérnagas. En los mapas "_dark" no se dibujan los arcos
## ni los pilares del fondo (podrían confundirse con terreno), pero sí las
## motas de polvo, en negro como el resto de la sala.

const Blackout := preload("res://scripts/blackout_style.gd")
const SCREEN_SIZE := Vector2(384.0, 216.0)
const BACKDROP_Z := -20
const BASE_COLOR := Color("#0a0d16")
const FAR_SILHOUETTE_COLOR := Color("#0d1320")
const NEAR_SILHOUETTE_COLOR := Color("#101827")
const FAR_LAYER_FACTOR := 0.008
const NEAR_LAYER_FACTOR := 0.018
const MAX_FAR_OFFSET := 1.5
const MAX_NEAR_OFFSET := 3.0
const FOLLOW_SPEED := 6.0
const DUST_COLOR := Color("#c9dcff")
const DUST_COUNT := 24
const DARK_DUST_ALPHA := 0.62
const LIGHT_DUST_ALPHA := 0.28
const BLACKOUT_DUST_ALPHA := 0.85

var _is_dark: bool = false
var _blackout: bool = false
var _time: float = 0.0
var _offsets: Array = [Vector2.ZERO, Vector2.ZERO]


func setup(rows: Array, dark: bool = false, blackout: bool = false) -> void:
	_is_dark = dark
	_blackout = blackout
	_offsets = [Vector2.ZERO, Vector2.ZERO]
	queue_redraw()


func _ready() -> void:
	add_to_group("parallax_backdrops")
	z_index = BACKDROP_Z
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	var targets := target_offsets_for_frog(_frog_center())
	var weight := 1.0 - exp(-FOLLOW_SPEED * delta)
	_offsets[0] = (_offsets[0] as Vector2).lerp(targets[0], weight)
	_offsets[1] = (_offsets[1] as Vector2).lerp(targets[1], weight)
	queue_redraw()


## Busca el sapo de esta misma sala (durante el deslizamiento entre salas
## conviven dos niveles y dos sapos). Devuelve Vector2.INF si no hay sapo.
func _frog_center() -> Vector2:
	var level := get_parent()
	if level == null or not is_inside_tree():
		return Vector2.INF
	for node in get_tree().get_nodes_in_group("player"):
		var candidate := node as Node2D
		if candidate == null or not level.is_ancestor_of(candidate):
			continue
		return candidate.position + Vector2(12.0, 12.0)
	return Vector2.INF


## Desplazamientos objetivo [lejano, cercano] para el centro del sapo dado.
## El centro de la pantalla es (192, 108): en los extremos se alcanza el tope
## de 1,5 px en la capa lejana y 3 px en la cercana.
static func target_offsets_for_point(point: Vector2) -> Array:
	if not point.is_finite():
		return [Vector2.ZERO, Vector2.ZERO]
	var rel := point - SCREEN_SIZE * 0.5
	var far_offset := Vector2(-rel.x * FAR_LAYER_FACTOR, -rel.y * FAR_LAYER_FACTOR)
	var near_offset := Vector2(-rel.x * NEAR_LAYER_FACTOR, -rel.y * NEAR_LAYER_FACTOR)
	far_offset.x = clampf(far_offset.x, -MAX_FAR_OFFSET, MAX_FAR_OFFSET)
	far_offset.y = clampf(far_offset.y, -MAX_FAR_OFFSET, MAX_FAR_OFFSET)
	near_offset.x = clampf(near_offset.x, -MAX_NEAR_OFFSET, MAX_NEAR_OFFSET)
	near_offset.y = clampf(near_offset.y, -MAX_NEAR_OFFSET, MAX_NEAR_OFFSET)
	return [far_offset, near_offset]


## Desplazamientos objetivo para el sapo cuyo centro está en `frog_center`.
func target_offsets_for_frog(frog_center: Vector2) -> Array:
	return target_offsets_for_point(frog_center)


## Desplazamientos actuales [lejano, cercano]; útil para las pruebas.
func layer_offsets() -> Array:
	return [(_offsets[0] as Vector2), (_offsets[1] as Vector2)]


func is_dark_room() -> bool:
	return _is_dark


func dust_alpha() -> float:
	if _blackout:
		return BLACKOUT_DUST_ALPHA
	return DARK_DUST_ALPHA if _is_dark else LIGHT_DUST_ALPHA


func is_blackout() -> bool:
	return _blackout


## En mapas "_dark" no se dibujan arcos ni pilares: son adornos que podrían
## confundirse con muros o plataformas. El polvo sí se mantiene.
func shows_decorations() -> bool:
	return not _blackout


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), BASE_COLOR)
	if _blackout:
		_draw_dust()
		return
	_draw_far_layer(_offsets[0])
	_draw_near_layer(_offsets[1])
	_draw_dust()


func _draw_far_layer(offset: Vector2) -> void:
	# Arcos y columnas lejanas, apenas unos tonos por encima del fondo.
	for i in range(-1, 6):
		var x := float(i) * 96.0 + offset.x
		draw_rect(Rect2(x, 0.0, 18.0, SCREEN_SIZE.y), FAR_SILHOUETTE_COLOR)
		draw_rect(Rect2(x - 10.0, 0.0, 38.0, 10.0), FAR_SILHOUETTE_COLOR)
		draw_rect(Rect2(x - 5.0, 10.0, 28.0, 6.0), FAR_SILHOUETTE_COLOR)
		draw_rect(Rect2(x + 18.0, 16.0, 3.0, SCREEN_SIZE.y - 16.0), Color("#0c111c"))


func _draw_near_layer(offset: Vector2) -> void:
	# Pilares cercanos más estrechos y algo más marcados; su desplazamiento
	# es mayor que el de los arcos para que se note la separación de planos.
	for i in range(-1, 4):
		var x := 36.0 + float(i) * 144.0 + offset.x
		draw_rect(Rect2(x, 0.0, 10.0, SCREEN_SIZE.y), NEAR_SILHOUETTE_COLOR)
		draw_rect(Rect2(x - 3.0, 0.0, 16.0, 8.0), NEAR_SILHOUETTE_COLOR)
		draw_rect(Rect2(x - 3.0, SCREEN_SIZE.y - 14.0, 16.0, 14.0), NEAR_SILHOUETTE_COLOR)
		# Juntas de los bloques del pilar.
		for row in range(24, 200, 24):
			draw_rect(Rect2(x, float(row) + offset.y * 0.5, 10.0, 1.0), Color("#0c131f"))


func _draw_dust() -> void:
	var alpha := dust_alpha()
	var dust_color := Blackout.BLACK if _blackout else DUST_COLOR
	var halo_factor := 0.40 if _blackout else 0.24
	for i in range(DUST_COUNT):
		var speed := 3.0 + float(i % 5) * 1.1
		var seed_x := fmod(float(i) * 97.0 + 31.0, SCREEN_SIZE.x)
		var seed_y := fmod(float(i) * 53.0 + 17.0, SCREEN_SIZE.y)
		var y := fmod(seed_y - _time * speed + 2160.0, SCREEN_SIZE.y)
		var depth := 0.55 + fmod(float(i) * 0.37, 0.45)
		var x := seed_x + sin(_time * (0.4 + float(i % 3) * 0.13) + float(i)) * 6.0 + (_offsets[1] as Vector2).x * depth
		var twinkle := 0.65 + 0.35 * sin(_time * (1.4 + float(i % 4) * 0.3) + float(i) * 1.7)
		# Motas de 2 px (3 px las más grandes) con un halo tenue alrededor para
		# que se noten flotando sin parecer estrellas ni tapar el pixel-art.
		var size := 3.0 if i % 4 == 0 else 2.0
		var px := roundf(x)
		var py := roundf(y)
		var mote_alpha := minf(1.0, alpha * twinkle)
		draw_rect(Rect2(px - 1.0, py - 1.0, size + 2.0, size + 2.0), Color(dust_color.r, dust_color.g, dust_color.b, mote_alpha * halo_factor))
		draw_rect(Rect2(px, py, size, size), Color(dust_color.r, dust_color.g, dust_color.b, mote_alpha))
