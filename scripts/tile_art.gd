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


## Paletas de los muros `#`, agrupadas de diez en diez pantallas: las diez
## primeras usan la piedra original, las diez siguientes una piedra verdosa y
## las diez siguientes una rojiza; después el ciclo vuelve a empezar.
const BLOCK_THEME_ORIGINAL := 0
const BLOCK_THEME_MOSSY := 1
const BLOCK_THEME_EMBER := 2
const BLOCK_PALETTES := [
	[
		[Color("#3a4054"), Color("#5b6480"), Color("#222736"), Color("#2a2f3f")],
		[Color("#343a4c"), Color("#545d78"), Color("#202533"), Color("#282d3c")],
		[Color("#3f465c"), Color("#626b88"), Color("#242938"), Color("#2d3243")],
	],
	[
		[Color("#385445"), Color("#6f8f72"), Color("#1d2d26"), Color("#294034")],
		[Color("#324d3f"), Color("#68876b"), Color("#1b2a23"), Color("#263b30")],
		[Color("#3d5b49"), Color("#789878"), Color("#203128"), Color("#2c4537")],
	],
	[
		[Color("#5a3a3e"), Color("#956164"), Color("#321f24"), Color("#42292d")],
		[Color("#523438"), Color("#8b585d"), Color("#2e1c20"), Color("#3d2529")],
		[Color("#603f43"), Color("#9e696c"), Color("#352126"), Color("#452b30")],
	],
]


## Tema de muros según la posición de la pantalla en MAPS (0 = original).
static func block_theme_for_ordinal(ordinal: int) -> int:
	if ordinal < 0:
		return BLOCK_THEME_ORIGINAL
	return int(ordinal / 10) % 3


## Colores [base, banda superior, banda inferior, ranura] de un muro.
static func block_colors(theme: int, variant: int) -> Array:
	var safe_theme := clampi(theme, 0, BLOCK_PALETTES.size() - 1)
	var safe_variant := clampi(variant, 0, 2)
	return BLOCK_PALETTES[safe_theme][safe_variant]


static func draw_block(canvas: CanvasItem, c: int, r: int, blackout: bool = false, theme: int = BLOCK_THEME_ORIGINAL) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	if blackout:
		canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), Blackout.BLACK)
		return
	var variant := (c * 7 + r * 13) % 3
	var colors := block_colors(theme, variant)
	canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), colors[0])
	canvas.draw_rect(Rect2(pos, Vector2(TILE, 3.0)), colors[1])
	canvas.draw_rect(Rect2(pos + Vector2(0.0, TILE - 3.0), Vector2(TILE, 3.0)), colors[2])
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 11.0), Vector2(TILE, 2.0)), colors[3])
	canvas.draw_rect(Rect2(pos + Vector2(8.0, 0.0), Vector2(2.0, 11.0)), colors[3])
	canvas.draw_rect(Rect2(pos + Vector2(16.0, 13.0), Vector2(2.0, 11.0)), colors[3])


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
	for piece_value in door_rects(c):
		var piece: Array = piece_value
		var rect: Rect2 = piece[0]
		var color: Color = piece[1]
		canvas.draw_rect(Rect2(pos + rect.position, rect.size), color)


## Piezas [Rect2 local del tile, color] de una puerta `H`. Las puertas del
## borde izquierdo llevan el marco y las bisagras hacia fuera (izquierda) y el
## picaporte hacia dentro; las del borde derecho se dibujan espejadas para
## distinguirlas de un vistazo. Son de madera oscura con herrajes metálicos,
## sin detalles amarillos.
static func door_rects(c: int) -> Array:
	var mirror := door_is_right(c)
	var spec := [
		[0.0, 0.0, 24.0, 24.0, Color("#171b28")],
		[0.0, 0.0, 3.0, 24.0, Color("#3a2d22")],
		[3.0, 0.0, 2.0, 24.0, Color("#241d18")],
		# Tablas horizontales del portón.
		[5.0, 5.0, 19.0, 2.0, Color("#22283a")],
		[5.0, 14.0, 19.0, 2.0, Color("#22283a")],
		# Bisagras metálicas en el lado exterior y picaporte en el interior.
		[1.0, 4.0, 3.0, 2.0, Color("#8b93ab")],
		[1.0, 17.0, 3.0, 2.0, Color("#8b93ab")],
		[15.0, 10.0, 2.0, 4.0, Color("#8b93ab")],
		[17.0, 11.0, 1.0, 2.0, Color("#5a6178")],
	]
	var result: Array = []
	for raw in spec:
		var x: float = raw[0]
		var y: float = raw[1]
		var w: float = raw[2]
		var h: float = raw[3]
		var draw_x := float(TILE) - x - w if mirror else x
		result.append([Rect2(draw_x, y, w, h), raw[4]])
	return result


## True para las puertas del borde derecho de la pantalla.
static func door_is_right(c: int) -> bool:
	return c >= 8
