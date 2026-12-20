extends RefCounted
## Iconos pixel-art compartidos (caja de 16x16, origen arriba-izquierda).

const GOLD := Color("#f2c94c")
const GOLD_LIGHT := Color("#ffe9a3")
const GOLD_SHADE := Color("#c79a2e")
const HOLE := Color("#14121a")


static func draw_axe(canvas: CanvasItem, origin: Vector2, blackout: bool = false) -> void:
	# En mapas "_dark" el mango se vuelve negro, pero la hoja conserva su color.
	canvas.draw_rect(Rect2(origin + Vector2(6.0, 4.0), Vector2(4.0, 11.0)), Color(0.0, 0.0, 0.0) if blackout else Color("#8b5a2b"))
	canvas.draw_rect(Rect2(origin + Vector2(3.0, 2.0), Vector2(10.0, 5.0)), Color("#c4cbd3"))
	canvas.draw_rect(Rect2(origin + Vector2(3.0, 6.0), Vector2(3.0, 3.0)), Color("#7f8994"))


static func draw_key(canvas: CanvasItem, origin: Vector2) -> void:
	# Llave a bloques gruesos: anilla octogonal de 8x8 con hueco de 4x4,
	# asta de 4 px y dos dientes de 2 px. Tres tonos dorados en bandas de
	# 2 px para dar volumen sin detalles pequeños.
	# Anilla.
	canvas.draw_rect(Rect2(origin + Vector2(5.0, 0.0), Vector2(6.0, 2.0)), GOLD_LIGHT)
	canvas.draw_rect(Rect2(origin + Vector2(4.0, 2.0), Vector2(2.0, 4.0)), GOLD)
	canvas.draw_rect(Rect2(origin + Vector2(10.0, 2.0), Vector2(2.0, 4.0)), GOLD)
	canvas.draw_rect(Rect2(origin + Vector2(5.0, 6.0), Vector2(6.0, 2.0)), GOLD_SHADE)
	canvas.draw_rect(Rect2(origin + Vector2(6.0, 2.0), Vector2(4.0, 4.0)), HOLE)
	# Asta (sin hombro): queda un tramo limpio de 3 px antes de los dientes.
	canvas.draw_rect(Rect2(origin + Vector2(6.0, 8.0), Vector2(4.0, 8.0)), GOLD)
	canvas.draw_rect(Rect2(origin + Vector2(6.0, 8.0), Vector2(2.0, 8.0)), GOLD_LIGHT)
	canvas.draw_rect(Rect2(origin + Vector2(8.0, 8.0), Vector2(2.0, 8.0)), GOLD_SHADE)
	# Dientes.
	canvas.draw_rect(Rect2(origin + Vector2(10.0, 11.0), Vector2(4.0, 2.0)), GOLD)
	canvas.draw_rect(Rect2(origin + Vector2(10.0, 14.0), Vector2(3.0, 2.0)), GOLD)
