extends RefCounted
## Dibujo de los tiles estáticos del mapa. Se comparte entre el fondo del nivel
## y la capa de primer plano que tapa la cascada `a` (paredes, plataformas,
## pinchos y puertas se dibujan por delante del agua).

const TILE := 24.0
const Blackout := preload("res://scripts/blackout_style.gd")
## Pinchos (Lote 11): dos tonos planos y bloques de 2 px, sin brillos ni
## remates blancos, para que se lean como pixel-art gordo y no como vectores.
const SPIKE_BODY_COLOR := Color("#b84758")
const SPIKE_SHADOW_COLOR := Color("#843245")
const SPIKE_BASE_COLOR := Color("#262b3b")
const SPIKE_BASE_EDGE := Color("#3a4058")
## Escalones [ancho, alto] de cada pincho, de la punta a la base (en px).
const SPIKE_STEPS := [[2.0, 2.0], [4.0, 2.0], [4.0, 2.0], [6.0, 2.0], [6.0, 2.0], [6.0, 2.0]]


static func draw_tile(canvas: CanvasItem, cell: String, c: int, r: int, blackout: bool = false) -> void:
	match cell:
		"#":
			draw_block(canvas, c, r, blackout)
		"=":
			draw_platform(canvas, c, r, blackout)
		"^":
			draw_pit(canvas, c, r, blackout)
		"v":
			draw_ceiling_pit(canvas, c, r, blackout)
		"H":
			draw_door(canvas, c, r, blackout)
		"i":
			draw_candle(canvas, c, r, blackout)


static func draw_candle(canvas: CanvasItem, c: int, r: int, blackout: bool = false) -> void:
	# Candelabro con vela encendida (tile decorativo `i`, sin colisión). La
	# luz cálida la pinta LightingLayer alrededor de esta celda; aquí va el
	# objeto con su llama.
	var pos := Vector2(c * TILE, r * TILE)
	if blackout:
		# Silueta negra del candelabro (sin colores ni luz).
		for rect in [Rect2(6.0, 21.0, 12.0, 2.0), Rect2(8.0, 19.0, 8.0, 2.0), Rect2(11.0, 13.0, 2.0, 6.0), Rect2(8.0, 13.0, 8.0, 2.0), Rect2(9.0, 6.0, 6.0, 7.0), Rect2(10.0, 1.0, 4.0, 5.0)]:
			canvas.draw_rect(Rect2(pos + rect.position, rect.size), Blackout.BLACK)
		return
	# Base y pie del candelabro.
	canvas.draw_rect(Rect2(pos + Vector2(6.0, 21.0), Vector2(12.0, 2.0)), Color("#241f2e"))
	canvas.draw_rect(Rect2(pos + Vector2(8.0, 19.0), Vector2(8.0, 2.0)), Color("#8a6a2f"))
	canvas.draw_rect(Rect2(pos + Vector2(8.0, 19.0), Vector2(8.0, 1.0)), Color("#d9aa4a"))
	canvas.draw_rect(Rect2(pos + Vector2(11.0, 14.0), Vector2(2.0, 5.0)), Color("#b88a3a"))
	canvas.draw_rect(Rect2(pos + Vector2(8.0, 13.0), Vector2(8.0, 2.0)), Color("#d9aa4a"))
	canvas.draw_rect(Rect2(pos + Vector2(8.0, 13.0), Vector2(8.0, 1.0)), Color("#f0cb6a"))
	# Vela de cera con sombra lateral y goterón.
	canvas.draw_rect(Rect2(pos + Vector2(9.0, 6.0), Vector2(6.0, 7.0)), Color("#f2e4bc"))
	canvas.draw_rect(Rect2(pos + Vector2(9.0, 6.0), Vector2(1.0, 7.0)), Color("#fff6d6"))
	canvas.draw_rect(Rect2(pos + Vector2(14.0, 6.0), Vector2(1.0, 7.0)), Color("#cdb98a"))
	canvas.draw_rect(Rect2(pos + Vector2(13.0, 8.0), Vector2(2.0, 3.0)), Color("#e6d3a3"))
	# Mecha y llama en tres tonos.
	canvas.draw_rect(Rect2(pos + Vector2(11.0, 5.0), Vector2(1.0, 2.0)), Color("#3b2a1e"))
	canvas.draw_rect(Rect2(pos + Vector2(10.0, 2.0), Vector2(4.0, 3.0)), Color("#f08a24"))
	canvas.draw_rect(Rect2(pos + Vector2(11.0, 1.0), Vector2(2.0, 4.0)), Color("#ffb838"))
	canvas.draw_rect(Rect2(pos + Vector2(11.0, 3.0), Vector2(2.0, 3.0)), Color("#ffe066"))
	canvas.draw_rect(Rect2(pos + Vector2(11.0, 4.0), Vector2(1.0, 2.0)), Color("#fff6d0"))


static func draw_block(canvas: CanvasItem, c: int, r: int, blackout: bool = false) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	if blackout:
		canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), Blackout.BLACK)
		return
	var variant := (c * 7 + r * 13) % 3
	var base := Color("#3a4054") if variant == 0 else (Color("#343a4c") if variant == 1 else Color("#3f465c"))
	canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), base)
	canvas.draw_rect(Rect2(pos, Vector2(TILE, 3.0)), Color("#5b6480"))
	canvas.draw_rect(Rect2(pos + Vector2(0.0, TILE - 3.0), Vector2(TILE, 3.0)), Color("#222736"))
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 11.0), Vector2(TILE, 2.0)), Color("#2a2f3f"))
	canvas.draw_rect(Rect2(pos + Vector2(8.0, 0.0), Vector2(2.0, 11.0)), Color("#2a2f3f"))
	canvas.draw_rect(Rect2(pos + Vector2(16.0, 13.0), Vector2(2.0, 11.0)), Color("#2a2f3f"))


static func draw_platform(canvas: CanvasItem, c: int, r: int, blackout: bool = false) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	if blackout:
		canvas.draw_rect(Rect2(pos, Vector2(TILE, 11.0)), Blackout.BLACK)
		return
	canvas.draw_rect(Rect2(pos, Vector2(TILE, 7.0)), Color("#c58b4a"))
	canvas.draw_rect(Rect2(pos, Vector2(TILE, 2.0)), Color("#e3b06a"))
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 7.0), Vector2(TILE, 4.0)), Color("#6b4326"))
	canvas.draw_rect(Rect2(pos + Vector2(11.0, 0.0), Vector2(2.0, 7.0)), Color("#9a6735"))


## Rectángulos [x, y, ancho, alto] de un pincho de 24x24 con centro `cx`.
## La construcción en escalones de 2 px da el aspecto pixelado (Lote 11).
static func spike_rects(cx: float, tip_y: float) -> Array:
	var rects: Array = []
	var y := tip_y
	for step in SPIKE_STEPS:
		var width: float = float(step[0])
		var height: float = float(step[1])
		rects.append(Rect2(cx - width * 0.5, y, width, height))
		y += height
	return rects


static func draw_pit(canvas: CanvasItem, c: int, r: int, blackout: bool = false) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	# Fondo de la mazmorra (no negro): el foso se lee como un hueco del suelo.
	canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), Color("#0a0d16"))
	# Base metálica donde van montados los pinchos, en bloques gruesos.
	var base_color := Blackout.color(SPIKE_BASE_COLOR, blackout)
	var edge_color := Blackout.color(SPIKE_BASE_EDGE, blackout)
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 20.0), Vector2(TILE, 4.0)), base_color)
	if not blackout:
		canvas.draw_rect(Rect2(pos + Vector2(0.0, 20.0), Vector2(TILE, 2.0)), edge_color)
	# Tres pinchos escalonados de dos tonos planos.
	var body_color := Blackout.color(SPIKE_BODY_COLOR, blackout)
	var shadow_color := Blackout.color(SPIKE_SHADOW_COLOR, blackout)
	for i in range(3):
		var cx := 6.0 + float(i) * 6.0
		for rect_value in spike_rects(cx, 8.0):
			var rect: Rect2 = rect_value
			canvas.draw_rect(Rect2(pos + rect.position, rect.size), body_color)
			# Mitad derecha en sombra, también a bloques de 2 px.
			canvas.draw_rect(Rect2(pos + rect.position + Vector2(rect.size.x * 0.5, 0.0), Vector2(rect.size.x * 0.5, rect.size.y)), shadow_color)


static func draw_ceiling_pit(canvas: CanvasItem, c: int, r: int, blackout: bool = false) -> void:
	# Pinchos `v` colgando del techo: mismo dibujo que `^` invertido.
	var pos := Vector2(c * TILE, r * TILE)
	canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), Color("#0a0d16"))
	var base_color := Blackout.color(SPIKE_BASE_COLOR, blackout)
	var edge_color := Blackout.color(SPIKE_BASE_EDGE, blackout)
	canvas.draw_rect(Rect2(pos, Vector2(TILE, 4.0)), base_color)
	if not blackout:
		canvas.draw_rect(Rect2(pos + Vector2(0.0, 2.0), Vector2(TILE, 2.0)), edge_color)
	var body_color := Blackout.color(SPIKE_BODY_COLOR, blackout)
	var shadow_color := Blackout.color(SPIKE_SHADOW_COLOR, blackout)
	for i in range(3):
		var cx := 6.0 + float(i) * 6.0
		# La punta empieza abajo (y=16) y los escalones suben hacia la base (y=4).
		var y := 16.0
		for step in SPIKE_STEPS:
			var width: float = float(step[0])
			var height: float = float(step[1])
			y -= height
			var rect := Rect2(cx - width * 0.5, y, width, height)
			canvas.draw_rect(Rect2(pos + rect.position, rect.size), body_color)
			canvas.draw_rect(Rect2(pos + rect.position + Vector2(rect.size.x * 0.5, 0.0), Vector2(rect.size.x * 0.5, rect.size.y)), shadow_color)


static func draw_door(canvas: CanvasItem, c: int, r: int, blackout: bool = false) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	if blackout:
		canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), Blackout.BLACK)
		return
	canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), Color("#171b28"))
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 0.0), Vector2(3.0, TILE)), Color("#f2c94c"))
	canvas.draw_rect(Rect2(pos + Vector2(3.0, 0.0), Vector2(2.0, TILE)), Color("#7a6420"))
