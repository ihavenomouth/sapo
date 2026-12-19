extends RefCounted
## Dibujo pixel-art del sapo (24x24), compartido por el juego y la portada.

const BODY := Color("#4faa52")
const BODY_DARK := Color("#2f7134")
const BELLY := Color("#8fd36a")
const BELLY_PUFF := Color("#b6ee8c")


static func draw_frog(canvas: CanvasItem, facing: int, surprised: bool = false, head_drop: float = 0.0, eyes_closed: bool = false, puff: int = 0) -> void:
	# Ligero giro de la cara hacia la dirección de avance: ojos y barriga
	# (verde claro) se desplazan 1 px hacia el lado al que mira el sapo.
	# La cara de sorpresa de la muerte queda centrada.
	var lean := 0.0 if surprised else (1.0 if facing > 0 else -1.0)
	# La animación de reposo baja la cabeza 1 px y parpadea cada 10 s.
	var drop := head_drop
	if surprised:
		drop = 0.0

	if surprised:
		# Brazos en alto por la sorpresa.
		canvas.draw_rect(Rect2(0.0, 7.0, 2.0, 6.0), BODY_DARK)
		canvas.draw_rect(Rect2(22.0, 7.0, 2.0, 6.0), BODY_DARK)

	canvas.draw_rect(Rect2(1.0, 18.0, 6.0, 5.0), BODY_DARK)
	canvas.draw_rect(Rect2(17.0, 18.0, 6.0, 5.0), BODY_DARK)
	canvas.draw_rect(Rect2(2.0, 9.0, 20.0, 11.0), BODY)
	if not surprised and puff > 0:
		# Garganta y estómago hinchados: la barriga se ensancha y sube
		# en dos pasos de píxel entero, como cuando un sapo hincha la papada.
		if puff == 1:
			canvas.draw_rect(Rect2(4.0 + lean, 12.0, 16.0, 8.0), BELLY)
		else:
			canvas.draw_rect(Rect2(3.0 + lean, 11.0, 18.0, 9.0), BELLY)
	else:
		canvas.draw_rect(Rect2(5.0 + lean, 13.0, 14.0, 6.0), BELLY)
	canvas.draw_rect(Rect2(4.0, 5.0 + drop, 16.0, 9.0), BODY)

	if surprised:
		# Ojos muy abiertos y boca en forma de O.
		canvas.draw_rect(Rect2(6.0, 3.0, 5.0, 6.0), Color.WHITE)
		canvas.draw_rect(Rect2(13.0, 3.0, 5.0, 6.0), Color.WHITE)
		canvas.draw_rect(Rect2(8.0, 5.0, 2.0, 2.0), Color.BLACK)
		canvas.draw_rect(Rect2(14.0, 5.0, 2.0, 2.0), Color.BLACK)
		canvas.draw_rect(Rect2(10.0, 11.0, 4.0, 4.0), Color("#1e3b24"))
		canvas.draw_rect(Rect2(11.0, 12.0, 2.0, 2.0), Color("#14121a"))
		return

	if puff > 0:
		# Papada clara bajo la boca, encima del pecho.
		if puff == 1:
			canvas.draw_rect(Rect2(7.0 + lean, 11.0, 10.0, 4.0), BELLY_PUFF)
		else:
			canvas.draw_rect(Rect2(5.0 + lean, 11.0, 14.0, 6.0), BELLY_PUFF)

	if eyes_closed:
		# Ojos cerrados: párpado oscuro en la misma franja que las pupilas.
		canvas.draw_rect(Rect2(7.0 + lean, 6.0 + drop, 4.0, 2.0), BODY_DARK)
		canvas.draw_rect(Rect2(13.0 + lean, 6.0 + drop, 4.0, 2.0), BODY_DARK)
	else:
		canvas.draw_rect(Rect2(7.0 + lean, 4.0 + drop, 4.0, 5.0), Color.WHITE)
		canvas.draw_rect(Rect2(13.0 + lean, 4.0 + drop, 4.0, 5.0), Color.WHITE)
		canvas.draw_rect(Rect2(8.0 + 2.0 * lean, 5.0 + drop, 2.0, 3.0), Color.BLACK)
		canvas.draw_rect(Rect2(14.0 + 2.0 * lean, 5.0 + drop, 2.0, 3.0), Color.BLACK)
	canvas.draw_rect(Rect2(10.0, 10.0 + drop, 4.0, 2.0), BODY_DARK)
