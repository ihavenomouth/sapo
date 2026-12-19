extends RefCounted
## Dibujo de los tiles estáticos del mapa. Se comparte entre el fondo del nivel
## y la capa de primer plano que tapa la cascada `a` (paredes, plataformas,
## pinchos y puertas se dibujan por delante del agua).

const TILE := 24.0


static func draw_tile(canvas: CanvasItem, cell: String, c: int, r: int) -> void:
	match cell:
		"#":
			draw_block(canvas, c, r)
		"=":
			draw_platform(canvas, c, r)
		"^":
			draw_pit(canvas, c, r)
		"v":
			draw_ceiling_pit(canvas, c, r)
		"H":
			draw_door(canvas, c, r)
		"i":
			draw_candle(canvas, c, r)


static func draw_candle(canvas: CanvasItem, c: int, r: int) -> void:
	# Candelabro con vela encendida (tile sólido `i`). La luz cálida la pinta
	# LightingLayer alrededor de esta celda; aquí va el objeto con su llama.
	var pos := Vector2(c * TILE, r * TILE)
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


static func draw_block(canvas: CanvasItem, c: int, r: int) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	var variant := (c * 7 + r * 13) % 3
	var base := Color("#3a4054") if variant == 0 else (Color("#343a4c") if variant == 1 else Color("#3f465c"))
	canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), base)
	canvas.draw_rect(Rect2(pos, Vector2(TILE, 3.0)), Color("#5b6480"))
	canvas.draw_rect(Rect2(pos + Vector2(0.0, TILE - 3.0), Vector2(TILE, 3.0)), Color("#222736"))
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 11.0), Vector2(TILE, 2.0)), Color("#2a2f3f"))
	canvas.draw_rect(Rect2(pos + Vector2(8.0, 0.0), Vector2(2.0, 11.0)), Color("#2a2f3f"))
	canvas.draw_rect(Rect2(pos + Vector2(16.0, 13.0), Vector2(2.0, 11.0)), Color("#2a2f3f"))


static func draw_platform(canvas: CanvasItem, c: int, r: int) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	canvas.draw_rect(Rect2(pos, Vector2(TILE, 7.0)), Color("#c58b4a"))
	canvas.draw_rect(Rect2(pos, Vector2(TILE, 2.0)), Color("#e3b06a"))
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 7.0), Vector2(TILE, 4.0)), Color("#6b4326"))
	canvas.draw_rect(Rect2(pos + Vector2(11.0, 0.0), Vector2(2.0, 7.0)), Color("#9a6735"))


static func draw_pit(canvas: CanvasItem, c: int, r: int) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	# Fondo de la mazmorra (no negro): el foso se lee como un hueco del suelo.
	canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), Color("#0a0d16"))
	# Base metálica donde van montados los pinchos.
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 19.0), Vector2(TILE, 5.0)), Color("#262b3b"))
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 19.0), Vector2(TILE, 1.0)), Color("#454c66"))
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 23.0), Vector2(TILE, 1.0)), Color("#151925"))
	# Tres pinchos con luz y sombra para darles volumen.
	for i in range(3):
		var cx := pos.x + 6.0 + float(i) * 6.0
		var tip_y := pos.y + 8.0
		var base_y := pos.y + 20.0
		var half := 3.5
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(cx - half, base_y),
			Vector2(cx, tip_y),
			Vector2(cx + half, base_y),
		]), Color("#c04a5c"))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(cx, tip_y),
			Vector2(cx + half, base_y),
			Vector2(cx + 1.0, base_y),
		]), Color("#8a3042"))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(cx - half + 1.0, base_y),
			Vector2(cx, tip_y + 1.0),
			Vector2(cx - 1.5, base_y),
		]), Color("#e07a88"))
		canvas.draw_rect(Rect2(cx - 1.0, tip_y + 1.0, 2.0, 2.0), Color("#ffe1e6"))


static func draw_ceiling_pit(canvas: CanvasItem, c: int, r: int) -> void:
	# Pinchos `v` colgando del techo: mismo dibujo que `^` invertido.
	var pos := Vector2(c * TILE, r * TILE)
	canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), Color("#0a0d16"))
	canvas.draw_rect(Rect2(pos, Vector2(TILE, 5.0)), Color("#262b3b"))
	canvas.draw_rect(Rect2(pos, Vector2(TILE, 1.0)), Color("#454c66"))
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 5.0), Vector2(TILE, 1.0)), Color("#151925"))
	for i in range(3):
		var cx := pos.x + 6.0 + float(i) * 6.0
		var base_y := pos.y + 4.0
		var tip_y := pos.y + 16.0
		var half := 3.5
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(cx - half, base_y),
			Vector2(cx, tip_y),
			Vector2(cx + half, base_y),
		]), Color("#c04a5c"))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(cx, tip_y),
			Vector2(cx + half, base_y),
			Vector2(cx + 1.0, base_y),
		]), Color("#8a3042"))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(cx - half + 1.0, base_y),
			Vector2(cx, tip_y),
			Vector2(cx - 1.5, base_y),
		]), Color("#e07a88"))
		canvas.draw_rect(Rect2(cx - 1.0, tip_y - 3.0, 2.0, 2.0), Color("#ffe1e6"))


static func draw_door(canvas: CanvasItem, c: int, r: int) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	canvas.draw_rect(Rect2(pos, Vector2(TILE, TILE)), Color("#171b28"))
	canvas.draw_rect(Rect2(pos + Vector2(0.0, 0.0), Vector2(3.0, TILE)), Color("#f2c94c"))
	canvas.draw_rect(Rect2(pos + Vector2(3.0, 0.0), Vector2(2.0, TILE)), Color("#7a6420"))
