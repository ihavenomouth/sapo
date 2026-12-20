extends RefCounted
## Dibujo pixel-art del sapo (24x24), compartido por el juego y la portada.

const BODY := Color("#4faa52")
const BODY_DARK := Color("#2f7134")
const BELLY := Color("#8fd36a")
const BELLY_PUFF := Color("#b6ee8c")
## Paleta algo más clara para las salas oscuras: el sapo se ve menos apagado
## sin añadir ningún halo ni contorno postizo.
const DARK_ROOM_BODY := Color("#6fd473")
const DARK_ROOM_BODY_DARK := Color("#3f9748")
const DARK_ROOM_BELLY := Color("#b3ef8b")
const DARK_ROOM_BELLY_PUFF := Color("#d4fab4")
const Blackout := preload("res://scripts/blackout_style.gd")


static func draw_frog(canvas: CanvasItem, facing: int, surprised: bool = false, head_drop: float = 0.0, eyes_closed: bool = false, puff: int = 0, blackout: bool = false, dark_room: bool = false) -> void:
	# En mapas "_dark" el cuerpo es negro y sólo los ojos conservan su color.
	# En salas oscuras normales se usa una paleta más clara para que el sapo
	# destaque sin llevar halo.
	var body_color := Blackout.BLACK if blackout else (DARK_ROOM_BODY if dark_room else BODY)
	var body_dark := Blackout.BLACK if blackout else (DARK_ROOM_BODY_DARK if dark_room else BODY_DARK)
	var belly := Blackout.BLACK if blackout else (DARK_ROOM_BELLY if dark_room else BELLY)
	var belly_puff := Blackout.BLACK if blackout else (DARK_ROOM_BELLY_PUFF if dark_room else BELLY_PUFF)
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
		canvas.draw_rect(Rect2(0.0, 7.0, 2.0, 6.0), body_dark)
		canvas.draw_rect(Rect2(22.0, 7.0, 2.0, 6.0), body_dark)

	canvas.draw_rect(Rect2(1.0, 18.0, 6.0, 5.0), body_dark)
	canvas.draw_rect(Rect2(17.0, 18.0, 6.0, 5.0), body_dark)
	canvas.draw_rect(Rect2(2.0, 9.0, 20.0, 11.0), body_color)
	if not surprised and puff > 0:
		# Garganta y estómago hinchados: la barriga se ensancha y sube
		# en dos pasos de píxel entero, como cuando un sapo hincha la papada.
		if puff == 1:
			canvas.draw_rect(Rect2(4.0 + lean, 12.0, 16.0, 8.0), belly)
		else:
			canvas.draw_rect(Rect2(3.0 + lean, 11.0, 18.0, 9.0), belly)
	else:
		canvas.draw_rect(Rect2(5.0 + lean, 13.0, 14.0, 6.0), belly)
	canvas.draw_rect(Rect2(4.0, 5.0 + drop, 16.0, 9.0), body_color)

	if surprised:
		# Ojos muy abiertos y boca en forma de O.
		canvas.draw_rect(Rect2(6.0, 3.0, 5.0, 6.0), Color.WHITE)
		canvas.draw_rect(Rect2(13.0, 3.0, 5.0, 6.0), Color.WHITE)
		canvas.draw_rect(Rect2(8.0, 5.0, 2.0, 2.0), Color.BLACK)
		canvas.draw_rect(Rect2(14.0, 5.0, 2.0, 2.0), Color.BLACK)
		canvas.draw_rect(Rect2(10.0, 11.0, 4.0, 4.0), body_dark)
		canvas.draw_rect(Rect2(11.0, 12.0, 2.0, 2.0), body_dark)
		return

	if puff > 0:
		# Papada clara bajo la boca, encima del pecho.
		if puff == 1:
			canvas.draw_rect(Rect2(7.0 + lean, 11.0, 10.0, 4.0), belly_puff)
		else:
			canvas.draw_rect(Rect2(5.0 + lean, 11.0, 14.0, 6.0), belly_puff)

	if eyes_closed:
		# Ojos cerrados: párpado oscuro en la misma franja que las pupilas.
		canvas.draw_rect(Rect2(7.0 + lean, 6.0 + drop, 4.0, 2.0), body_dark)
		canvas.draw_rect(Rect2(13.0 + lean, 6.0 + drop, 4.0, 2.0), body_dark)
	else:
		canvas.draw_rect(Rect2(7.0 + lean, 4.0 + drop, 4.0, 5.0), Color.WHITE)
		canvas.draw_rect(Rect2(13.0 + lean, 4.0 + drop, 4.0, 5.0), Color.WHITE)
		canvas.draw_rect(Rect2(8.0 + 2.0 * lean, 5.0 + drop, 2.0, 3.0), Color.BLACK)
		canvas.draw_rect(Rect2(14.0 + 2.0 * lean, 5.0 + drop, 2.0, 3.0), Color.BLACK)
	canvas.draw_rect(Rect2(10.0, 10.0 + drop, 4.0, 2.0), body_dark)
