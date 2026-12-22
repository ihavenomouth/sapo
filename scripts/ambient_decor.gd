extends Node2D
## Pequeños adornos ambientales sin colisión (Lote 12):
## - gotas que caen desde la cara inferior de algunos bloques `#` y se
##   desvanecen a los pocos píxeles;
## - telarañas pixeladas en esquinas interiores formadas por bloques `#`;
## - bichillos (gusano, escarabajo o mariquita) paseando por superficies `#`;
## - haces de luz diagonales desde aberturas del techo en uno de cada tres
##   mapas iluminados.
## Se dibuja en z=-10, detrás de los tiles y de las entidades, y no crea
## cuerpos ni áreas de colisión. En mapas `_dark` no se añade (todo allí es
## silueta negra).

const TILE := 24.0
const SCREEN_WIDTH := 384.0
const SCREEN_HEIGHT := 216.0
const DECOR_Z := -10
const LIGHT_SHAFT_EVERY := 3
const SOLID_ABOVE := ["#", "=", "^", "v", "L", "<", ">", "T", "~", "I", "C"]
const SOLID_BELOW := ["#", "=", "^", "v", "L", "-", "~", "o", "<", ">", "T", "I", "C"]
const DRIP_MAX := 6
const COBWEB_MAX := 2

var _rows: Array = []
var _time: float = 0.0
var _shafts: Array = []
var _drips: Array = []
var _webs: Array = []
var _bugs: Array = []


func setup(rows: Array, ordinal: int = -1, dark: bool = false, blackout: bool = false) -> void:
	_rows = rows.duplicate()
	_time = 0.0
	_shafts = []
	_drips = []
	_webs = []
	_bugs = []
	z_index = DECOR_Z
	position = Vector2.ZERO
	if blackout:
		return
	if should_show_light_shafts(_rows, ordinal, dark, blackout):
		_shafts = light_shaft_specs(_rows)
	_drips = drip_specs(_rows)
	_webs = cobweb_specs(_rows)
	_bugs = bug_specs(_rows, ordinal)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	for bug in _bugs:
		var pos: float = float(bug["pos"])
		var direction: int = int(bug["dir"])
		var speed: float = float(bug["speed"])
		pos += float(direction) * speed * delta
		var min_x: float = float(bug["min_x"])
		var max_x: float = float(bug["max_x"])
		if pos >= max_x:
			pos = max_x
			direction = -1
		elif pos <= min_x:
			pos = min_x
			direction = 1
		bug["pos"] = pos
		bug["dir"] = direction
	queue_redraw()


func has_light_shafts() -> bool:
	return not _shafts.is_empty()


func drip_count() -> int:
	return _drips.size()


func cobweb_count() -> int:
	return _webs.size()


func bug_count() -> int:
	return _bugs.size()


func bug_positions() -> Array:
	var result: Array = []
	for bug in _bugs:
		result.append(Vector2(float(bug["pos"]), float(bug["row"]) * TILE))
	return result


static func char_at(rows: Array, c: int, r: int) -> String:
	if r < 0 or r >= rows.size() or c < 0:
		return ""
	var row: String = rows[r]
	if c >= row.length():
		return ""
	return row[c]


static func _hash(a: int, b: int, seed: int = 0) -> int:
	var h: int = (a * 374761393 + b * 668265263 + seed * 1274126177) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	h = (h ^ (h >> 16)) & 0x7fffffff
	return h


## Columnas interiores de la fila 0 sin techo (huecos contiguos de 2+ tiles).
static func open_top_gaps(rows: Array) -> Array:
	var gaps: Array = []
	if rows.is_empty():
		return gaps
	var top: String = rows[0]
	var c := 1
	while c < 15:
		if c >= top.length() or top[c] in ["#", "H", "L"]:
			c += 1
			continue
		var start := c
		while c < 15 and c < top.length() and not (top[c] in ["#", "H", "L"]):
			c += 1
		if c - start >= 2:
			gaps.append(Vector2i(start, c - 1))
	return gaps


## Haces de luz sólo en mapas iluminados (no oscuros ni `_dark`), una vez
## cada tres mapas y si la fila superior tiene una abertura amplia.
static func should_show_light_shafts(rows: Array, ordinal: int, dark: bool = false, blackout: bool = false) -> bool:
	if dark or blackout or ordinal < 0 or ordinal % LIGHT_SHAFT_EVERY != 0:
		return false
	return not open_top_gaps(rows).is_empty()


static func light_shaft_specs(rows: Array) -> Array:
	var specs: Array = []
	for gap_value in open_top_gaps(rows):
		var gap: Vector2i = gap_value
		var h := _hash(gap.x, gap.y, 5)
		var span := float(gap.y - gap.x + 1) * TILE
		var width := clampf(minf(span * 0.55, 30.0), 14.0, 30.0)
		var cx := (float(gap.x) + float(gap.y - gap.x + 1) * 0.5) * TILE + float(h % 25 - 12)
		var direction := 1.0 if h % 2 == 0 else -1.0
		var height := 168.0 + float(h % 44)
		specs.append({
			"x": cx,
			"width": width,
			"height": height,
			"lean": direction * (38.0 + float((h >> 4) % 24)),
			"phase": float(h % 100) * 0.1,
		})
		if specs.size() >= 2:
			break
	return specs


## Celdas `#` con la cara inferior al aire: de ahí pueden caer gotas.
static func drip_cells(rows: Array) -> Array:
	var cells: Array = []
	for r in range(rows.size() - 1):
		var row: String = rows[r]
		for c in range(row.length()):
			if row[c] != "#":
				continue
			var below := char_at(rows, c, r + 1)
			if below == "" or below in SOLID_BELOW or below == "a":
				continue
			cells.append(Vector2i(c, r))
	return cells


static func drip_specs(rows: Array) -> Array:
	var specs: Array = []
	for cell_value in drip_cells(rows):
		var cell: Vector2i = cell_value
		var h := _hash(cell.x, cell.y, 11)
		if h % 3 != 0:
			continue
		specs.append(_make_drip(cell.x, cell.y, h))
		if specs.size() >= DRIP_MAX:
			break
	if specs.is_empty():
		var cells := drip_cells(rows)
		if not cells.is_empty():
			var only: Vector2i = cells[0]
			specs.append(_make_drip(only.x, only.y, _hash(only.x, only.y, 11)))
	return specs


static func _make_drip(c: int, r: int, h: int) -> Dictionary:
	var period := 1.9 + float((h >> 3) % 100) * 0.032
	return {
		"x": float(c) * TILE + 4.0 + float((h >> 7) % 17),
		"y": float(r + 1) * TILE,
		"period": period,
		"phase": float((h >> 5) % 100) * 0.031,
		"fall": 9.0 + float((h >> 9) % 7),
	}


## Esquinas interiores: celda vacía con dos vecinos perpendiculares `#`.
## Devuelve {anchor, sx, sy, size} donde sx/sy apuntan hacia el interior.
static func cobweb_candidates(rows: Array) -> Array:
	var result: Array = []
	for r in range(rows.size()):
		var row: String = rows[r]
		for c in range(row.length()):
			if not (row[c] in [".", " "]):
				continue
			var up := char_at(rows, c, r - 1) == "#"
			var down := char_at(rows, c, r + 1) == "#"
			var left := char_at(rows, c - 1, r) == "#"
			var right := char_at(rows, c + 1, r) == "#"
			var base_x := float(c) * TILE
			var base_y := float(r) * TILE
			if up and left:
				result.append({"anchor": Vector2(base_x, base_y), "sx": 1.0, "sy": 1.0, "c": c, "r": r, "k": 0})
			if up and right:
				result.append({"anchor": Vector2(base_x + TILE, base_y), "sx": -1.0, "sy": 1.0, "c": c, "r": r, "k": 1})
			if down and left:
				result.append({"anchor": Vector2(base_x, base_y + TILE), "sx": 1.0, "sy": -1.0, "c": c, "r": r, "k": 2})
			if down and right:
				result.append({"anchor": Vector2(base_x + TILE, base_y + TILE), "sx": -1.0, "sy": -1.0, "c": c, "r": r, "k": 3})
	return result


static func cobweb_specs(rows: Array) -> Array:
	var chosen: Array = []
	for candidate in cobweb_candidates(rows):
		var info: Dictionary = candidate
		var h := _hash(int(info["c"]), int(info["r"]), 17 + int(info["k"]))
		if h % 5 != 0:
			continue
		var spec := info.duplicate()
		spec["size"] = 8.0 + float((h >> 4) % 4)
		chosen.append(spec)
		if chosen.size() >= COBWEB_MAX:
			break
	return chosen


## Tramos horizontales de `#` con la casilla superior libre: superficies por
## las que puede pasear un bicho (suelo, repisas y bloques flotantes).
static func bug_surfaces(rows: Array) -> Array:
	var surfaces: Array = []
	for r in range(1, rows.size()):
		var row: String = rows[r]
		var c := 0
		while c < row.length():
			if row[c] != "#":
				c += 1
				continue
			var start := c
			while c < row.length() and row[c] == "#":
				c += 1
			var end := c - 1
			# Recorta el tramo a las celdas que tienen el cielo libre encima.
			var run_start := -1
			for cc in range(start, end + 1):
				var above := char_at(rows, cc, r - 1)
				var free_above := above != "" and not (above in SOLID_ABOVE)
				if free_above and run_start < 0:
					run_start = cc
				if (not free_above or cc == end) and run_start >= 0:
					var run_end := cc if free_above else cc - 1
					if run_end - run_start + 1 >= 2:
						surfaces.append({"row": r, "start": run_start, "end": run_end})
					run_start = -1
	return surfaces


static func bug_specs(rows: Array, ordinal: int) -> Array:
	var candidates := bug_surfaces(rows)
	if candidates.is_empty():
		return []
	var key_ordinal := maxi(ordinal, 0)
	candidates.sort_custom(func(a, b):
		var ha := _hash(int(a["start"]) + int(a["row"]) * 31, key_ordinal, 23)
		var hb := _hash(int(b["start"]) + int(b["row"]) * 31, key_ordinal, 23)
		return ha < hb
	)
	var wanted := 1 + (_hash(key_ordinal, 3, 41) % 2)
	var count := mini(wanted, candidates.size())
	var specs: Array = []
	for i in range(count):
		var surface: Dictionary = candidates[i]
		var s := int(surface["start"])
		var e := int(surface["end"])
		var row := int(surface["row"])
		var h := _hash(s + row * 17, i, 29 + key_ordinal)
		var min_x := float(s) * TILE + 4.0
		var max_x := float(e + 1) * TILE - 4.0
		var t := float(h % 100) / 100.0
		specs.append({
			"min_x": min_x,
			"max_x": max_x,
			"pos": lerpf(min_x, max_x, t),
			"row": row,
			"dir": 1 if (h >> 3) % 2 == 0 else -1,
			"speed": 4.5 + float((h >> 5) % 7),
			"kind": (h >> 7) % 3,
			"phase": float((h >> 9) % 100) * 0.1,
		})
	return specs


func _draw() -> void:
	if _rows.is_empty():
		return
	_draw_light_shafts()
	_draw_cobwebs()
	_draw_drips()
	_draw_bugs()


func _draw_light_shafts() -> void:
	for shaft in _shafts:
		var cx: float = float(shaft["x"])
		var width: float = float(shaft["width"])
		var height: float = float(shaft["height"])
		var lean: float = float(shaft["lean"])
		var phase: float = float(shaft["phase"])
		var shimmer := 0.86 + 0.14 * sin(_time * 0.7 + phase)
		# Tres bandas concéntricas muy tenues dan sensación de haz suave.
		for layer in range(3):
			var grow := float(layer) * 7.0
			var half_top := width * 0.5 + grow * 0.4
			var half_bottom := width * 0.5 + grow
			var alpha := (0.030 - float(layer) * 0.008) * shimmer
			if alpha <= 0.0:
				continue
			var points := PackedVector2Array([
				Vector2(cx - half_top, 0.0),
				Vector2(cx + half_top, 0.0),
				Vector2(cx + lean + half_bottom, height),
				Vector2(cx + lean - half_bottom, height),
			])
			draw_colored_polygon(points, Color(1.0, 0.92, 0.70, alpha))


func _draw_cobwebs() -> void:
	var color := Color(0.78, 0.86, 0.98, 0.38)
	for web in _webs:
		var anchor: Vector2 = web["anchor"]
		var sx: float = float(web["sx"])
		var sy: float = float(web["sy"])
		var size: float = float(web["size"])
		var rays := [Vector2(1.0, 0.12), Vector2(0.68, 0.68), Vector2(0.12, 1.0)]
		var endpoints: Array = []
		for ray_value in rays:
			var ray: Vector2 = ray_value
			var end := anchor + Vector2(ray.x * sx, ray.y * sy) * size
			endpoints.append(end)
			_pixel_line(anchor, end, color)
		for factor in [0.52, 0.84]:
			for i in range(endpoints.size() - 1):
				var ray_a: Vector2 = rays[i]
				var ray_b: Vector2 = rays[i + 1]
				var r1: float = size * float(factor)
				var p1 := anchor + Vector2(ray_a.x * sx, ray_a.y * sy) * r1
				var p2 := anchor + Vector2(ray_b.x * sx, ray_b.y * sy) * r1
				var mid := (p1 + p2) * 0.5
				mid = mid.lerp(anchor, 0.14)
				_pixel_line(p1, mid, color)
				_pixel_line(mid, p2, color)


func _pixel_line(from: Vector2, to: Vector2, color: Color) -> void:
	var delta := to - from
	var steps := maxi(1, int(ceil(maxf(absf(delta.x), absf(delta.y)))))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var p := from + delta * t
		draw_rect(Rect2(roundf(p.x), roundf(p.y), 1.0, 1.0), color)


func _draw_drips() -> void:
	var grow_time := 0.16
	var fall_time := 0.46
	for drip in _drips:
		var x: float = float(drip["x"])
		var y0: float = float(drip["y"])
		var period: float = float(drip["period"])
		var cycle := fmod(_time + float(drip["phase"]), period)
		if cycle < grow_time:
			# Gota que se forma en el borde del bloque.
			var k := cycle / grow_time
			var alpha := 0.55 * k
			draw_rect(Rect2(x, y0, 2.0, 2.0), Color(0.72, 0.90, 1.0, alpha))
			draw_rect(Rect2(x, y0 + 1.0, 1.0, 1.0), Color(0.95, 0.99, 1.0, alpha))
		elif cycle < grow_time + fall_time:
			var p := (cycle - grow_time) / fall_time
			var fall: float = float(drip["fall"])
			var y := y0 + fall * p * p
			var alpha := (1.0 - p) * 0.85
			draw_rect(Rect2(x, roundf(y), 2.0, 2.0), Color(0.72, 0.90, 1.0, alpha))
			draw_rect(Rect2(x, roundf(y), 1.0, 1.0), Color(1.0, 1.0, 1.0, alpha))


func _draw_bugs() -> void:
	for bug in _bugs:
		var px := roundf(float(bug["pos"]))
		var py := float(bug["row"]) * TILE
		var direction := int(bug["dir"])
		var kind := int(bug["kind"])
		var phase: float = float(bug["phase"])
		match kind:
			0:
				_draw_worm(px, py, direction, phase)
			1:
				_draw_beetle(px, py, direction, phase)
			_:
				_draw_ladybug(px, py, direction, phase)


func _draw_worm(px: float, py: float, direction: int, phase: float) -> void:
	# Gusano rosado que se estira y encoge al avanzar.
	var stretch := 0.72 + 0.28 * (0.5 + 0.5 * sin(_time * 3.6 + phase))
	var length := maxi(3, int(roundf(5.0 * stretch)))
	var x0 := px - float(length) * 0.5
	var body := Color("#d8a7a0")
	var shade := Color("#a87677")
	var head := Color("#f0c7b8")
	for i in range(length):
		var x := roundf(x0 + float(i))
		var bob := roundf(sin(_time * 5.2 + phase + float(i) * 0.7) * 0.5)
		var y := py - 2.0 + bob
		draw_rect(Rect2(x, y, 1.0, 2.0), body)
		draw_rect(Rect2(x, y + 1.0, 1.0, 1.0), shade)
	var head_x := roundf(x0 + (float(length - 1) if direction > 0 else 0.0))
	draw_rect(Rect2(head_x, py - 3.0, 1.0, 2.0), head)
	draw_rect(Rect2(head_x, py - 2.0, 1.0, 1.0), Color("#3a2a2a"))


func _draw_beetle(px: float, py: float, direction: int, phase: float) -> void:
	# Escarabajo azulado con patas alternas.
	var body := Color("#3c516d")
	var shine := Color("#7c97ba")
	var head := Color("#202a3a")
	draw_rect(Rect2(px - 2.0, py - 4.0, 5.0, 3.0), body)
	draw_rect(Rect2(px - 1.0, py - 4.0, 2.0, 1.0), shine)
	var head_x := px + (2.0 if direction > 0 else -3.0)
	draw_rect(Rect2(head_x, py - 4.0, 2.0, 2.0), head)
	var step := int(floorf((_time * 9.0 + phase) / PI))
	for i in range(3):
		var lx := px - 2.0 + float(i) * 2.0
		var lift := 1.0 if (step + i) % 2 == 0 else 0.0
		draw_rect(Rect2(lx, py - 1.0 - lift, 1.0, 1.0), head)


func _draw_ladybug(px: float, py: float, direction: int, phase: float) -> void:
	# Mariquita roja de 5x3 px con puntos negros.
	var red := Color("#d64a4a")
	var bright := Color("#f07a6a")
	var dark := Color("#1b1620")
	draw_rect(Rect2(px - 2.0, py - 4.0, 5.0, 3.0), red)
	draw_rect(Rect2(px - 1.0, py - 4.0, 2.0, 1.0), bright)
	draw_rect(Rect2(px, py - 4.0, 1.0, 3.0), dark)
	draw_rect(Rect2(px - 1.0, py - 3.0, 1.0, 1.0), dark)
	draw_rect(Rect2(px + 1.0, py - 3.0, 1.0, 1.0), dark)
	var head_x := px + (2.0 if direction > 0 else -3.0)
	draw_rect(Rect2(head_x, py - 4.0, 2.0, 2.0), dark)
	var wobble := 1.0 if sin(_time * 8.0 + phase) > 0.0 else 0.0
	draw_rect(Rect2(px - 2.0, py - 1.0 - wobble, 1.0, 1.0), dark)
	draw_rect(Rect2(px + 2.0, py - 1.0 - (1.0 - wobble), 1.0, 1.0), dark)
