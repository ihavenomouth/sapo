extends Node2D
## Luz cálida del exterior que entra por la salida derecha de la última
## pantalla de MAPS (la que lleva al FIN), para señalar visualmente que es la
## salida y el final de la mazmorra.
##
## No conoce ningún mapa concreto: Level le pasa las bandas de salida derecha
## de la pantalla final, de modo que si se añade o reordena un mapa en MAPS la
## luz pasa sola a la nueva última pantalla. Vive en z=58 (por encima de
## tiles, entidades y velo oscuro, y por debajo de HUD y fundidos), usa mezcla
## aditiva y no crea cuerpos ni áreas de colisión. En mapas `_dark` no se añade
## para conservar la silueta negra.

const TILE := 24.0
const SCREEN_WIDTH := 384.0
const SCREEN_HEIGHT := 216.0
const EXIT_LIGHT_Z := 58
const FAN_LENGTH := 176.0
const FAN_SPREAD := 116.0
const BEAM_COUNT := 4
const MOTE_COUNT := 12

const COL_WARM := Color(1.0, 0.86, 0.55)
const COL_GOLD := Color(1.0, 0.74, 0.36)
const COL_CREAM := Color(1.0, 0.96, 0.82)

var _rows: Array = []
var _bands: Array = []
var _dark: bool = false
var _time: float = 0.0
var _motes: Array = []


## Identificador de la última pantalla del diccionario de mapas.
static func last_map_id(maps: Dictionary) -> String:
	var ids: Array = maps.keys()
	if ids.is_empty():
		return ""
	return str(ids[ids.size() - 1])


## Bandas de filas abiertas en el borde derecho (columna 15, cualquier cosa
## menos `#`), igual que Level.edge_openings(rows, "right").
static func right_openings(rows: Array) -> Array:
	var bands: Array = []
	var start := -1
	for r in range(rows.size()):
		var row: String = rows[r]
		var is_open: bool = row.length() > 15 and row[15] != "#"
		if is_open and start < 0:
			start = r
		elif not is_open and start >= 0:
			bands.append(Vector2i(start, r - 1))
			start = -1
	if start >= 0:
		bands.append(Vector2i(start, rows.size() - 1))
	return bands


## Bandas de salida derecha de la pantalla final. Si game.gd ya declaró
## exit_zones se usan ésas; si el nivel se crea aislado se derivan del mapa.
static func final_exit_bands(rows: Array, exit_zones: Array, is_final: bool) -> Array:
	if not is_final or rows.is_empty():
		return []
	var bands: Array = []
	for zone in exit_zones:
		if typeof(zone) != TYPE_DICTIONARY:
			continue
		var info: Dictionary = zone
		if str(info.get("side", "")) != "right" or not info.has("rows"):
			continue
		var span: Vector2i = info["rows"]
		if not bands.has(span):
			bands.append(span)
	if bands.is_empty():
		bands = right_openings(rows)
	bands.sort_custom(func(a, b): return a.x < b.x)
	return bands


func setup(rows: Array, bands: Array, dark: bool = false) -> void:
	_rows = rows.duplicate()
	_bands = []
	for band in bands:
		var span: Vector2i = band
		_bands.append(Vector2i(span.x, span.y))
	_dark = dark
	_time = 0.0
	z_index = EXIT_LIGHT_Z
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive
	_motes = _make_motes()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if not _bands.is_empty():
		queue_redraw()


func band_count() -> int:
	return _bands.size()


func exit_bands() -> Array:
	return _bands.duplicate()


func mote_count() -> int:
	return _motes.size()


func mote_positions() -> Array:
	var result: Array = []
	for mote in _motes:
		result.append(_mote_position(mote))
	return result


static func _hash(a: int, b: int, seed: int = 0) -> int:
	var h: int = (a * 374761393 + b * 668265263 + seed * 1274126177) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return (h ^ (h >> 16)) & 0x7fffffff


func _make_motes() -> Array:
	var motes: Array = []
	var bands_count := maxi(1, _bands.size())
	var per_band := maxi(3, int(ceil(float(MOTE_COUNT) / float(bands_count))))
	for band in _bands:
		var span: Vector2i = band
		var center := (float(span.x) + float(span.y + 1)) * TILE * 0.5
		var half_h := float(span.y - span.x + 1) * TILE * 0.5
		for i in range(per_band):
			var h := _hash(span.x * 13 + i, span.y * 7 + 3, 77)
			motes.append({
				"center_y": center,
				"half_h": half_h,
				"phase": float(h % 1000) / 1000.0,
				"speed": 0.045 + float((h >> 7) % 45) / 1000.0,
				"span": 80.0 + float((h >> 11) % 90),
				"y_frac": float((h >> 17) % 161 - 80) / 100.0,
				"size": 1.0 if (h >> 23) % 3 != 0 else 2.0,
				"wobble": 0.8 + float((h >> 2) % 9) * 0.2,
				"phase2": float((h >> 5) % 100) / 100.0 * TAU,
				"gold": ((h >> 9) % 2) == 0,
			})
	return motes


func _mote_position(mote: Dictionary) -> Vector2:
	var u := fmod(float(mote["phase"]) + _time * float(mote["speed"]), 1.0)
	var travel: float = float(mote["span"])
	var x := SCREEN_WIDTH - 8.0 - travel * u
	var spread := lerpf(float(mote["half_h"]) * 0.65, FAN_SPREAD * 0.82, u)
	var y := float(mote["center_y"]) + float(mote["y_frac"]) * spread + sin(_time * 1.6 * float(mote["wobble"]) + float(mote["phase2"])) * 5.0
	return Vector2(x, y)


func _draw() -> void:
	if _bands.is_empty():
		return
	var pulse := 0.90 + 0.10 * sin(_time * 1.25)
	for band in _bands:
		_draw_band(band, pulse)
	_draw_motes(pulse)


func _draw_band(band: Vector2i, pulse: float) -> void:
	var top := float(band.x) * TILE
	var bottom := float(band.y + 1) * TILE
	var center := (top + bottom) * 0.5
	var half_h := (bottom - top) * 0.5
	var far_x := maxf(0.0, SCREEN_WIDTH - FAN_LENGTH)
	var far_half := maxf(FAN_SPREAD, half_h + 74.0)

	# Abanico cálido en tres capas concéntricas: entra por toda la salida y se
	# abre hacia la izquierda, invadiendo suavemente la sala.
	var scales := [1.0, 0.64, 0.32]
	var alphas := [0.042, 0.054, 0.074]
	for i in range(scales.size()):
		var fh := far_half * float(scales[i])
		var half_open := half_h * (0.92 - 0.28 * float(i))
		var points := PackedVector2Array([
			Vector2(SCREEN_WIDTH, center - half_open),
			Vector2(SCREEN_WIDTH, center + half_open),
			Vector2(far_x, center + fh),
			Vector2(far_x, center - fh),
		])
		draw_colored_polygon(points, Color(COL_WARM.r, COL_WARM.g, COL_WARM.b, float(alphas[i]) * pulse))

	# Haces estrechos y brillantes que parpadean muy despacio.
	for i in range(BEAM_COUNT):
		var t := float(i) / float(BEAM_COUNT - 1)
		var y_right := lerpf(top + 6.0, bottom - 6.0, t)
		var y_far := lerpf(center - far_half * 0.70, center + far_half * 0.70, t)
		var ray_len := FAN_LENGTH * (0.78 + 0.08 * float(i))
		var x_end := maxf(0.0, SCREEN_WIDTH - ray_len)
		var half_right := 3.0 + float(i)
		var half_far := 10.0 + float(i) * 2.0
		var shimmer := 0.82 + 0.18 * sin(_time * 1.7 + float(i) * 1.9)
		var ray := PackedVector2Array([
			Vector2(SCREEN_WIDTH, y_right - half_right),
			Vector2(SCREEN_WIDTH, y_right + half_right),
			Vector2(x_end, y_far + half_far),
			Vector2(x_end, y_far - half_far),
		])
		draw_colored_polygon(ray, Color(COL_CREAM.r, COL_CREAM.g, COL_CREAM.b, 0.032 * shimmer * pulse))

	# Resplandor pegado al marco derecho: cuanto más cerca del borde, más
	# claro y dorado, como un amanecer justo detrás de la salida.
	var edge_pulse := 0.92 + 0.08 * sin(_time * 2.1)
	var strips := [
		[48.0, 12.0, 0.030, COL_WARM],
		[32.0, 6.0, 0.050, COL_GOLD],
		[18.0, 2.0, 0.085, COL_GOLD],
		[8.0, 0.0, 0.16, COL_CREAM],
		[4.0, 2.0, 0.28, COL_CREAM],
	]
	for strip in strips:
		var width: float = float(strip[0])
		var grow: float = float(strip[1])
		var alpha: float = float(strip[2]) * edge_pulse
		var col: Color = strip[3]
		draw_rect(Rect2(SCREEN_WIDTH - width, top - grow * 0.5, width, bottom - top + grow), Color(col.r, col.g, col.b, alpha))
	# Núcleo vertical brillante en el propio hueco de salida.
	draw_rect(Rect2(SCREEN_WIDTH - 3.0, top, 3.0, bottom - top), Color(COL_CREAM.r, COL_CREAM.g, COL_CREAM.b, 0.36 * edge_pulse))


func _draw_motes(pulse: float) -> void:
	for mote in _motes:
		var u := fmod(float(mote["phase"]) + _time * float(mote["speed"]), 1.0)
		var fade := sin(u * PI)
		if fade <= 0.05:
			continue
		var p := _mote_position(mote)
		var size: float = float(mote["size"])
		var col: Color = COL_GOLD if bool(mote["gold"]) else COL_CREAM
		var twinkle := 0.72 + 0.28 * sin(_time * 4.0 + float(mote["phase2"]))
		var alpha := (0.50 + 0.22 * twinkle) * fade * pulse
		draw_rect(Rect2(roundf(p.x), roundf(p.y), size, size), Color(col.r, col.g, col.b, alpha))
