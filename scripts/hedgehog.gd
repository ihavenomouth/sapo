extends Area2D
## Erizo `*`: patrulla izquierda/derecha por encima de los bloques sin caerse
## de ellos (da media vuelta en bordes y paredes). Es invencible: mata al
## sapo por contacto y, aunque el hachazo lo alcance, no se altera; sólo
## suena `craft` y el sapo recibe el retroceso habitual. Su diseño sigue al
## Porcupo de Super Mario Bros 2 (USA): un erizo con forma de medio círculo,
## lomo gris plata y vientre blanco roto, púas grandes y bien visibles, y cara
## pegada a la base con hocico y sin patas; se apoya directamente sobre la
## plataforma y alterna dos pasos con un leve balanceo.

const Blackout := preload("res://scripts/blackout_style.gd")

const TILE := 24.0
const SCREEN_WIDTH := 384.0
const SPEED := 36.0
const WALK_FRAME_TIME := 0.14

const BACK_COLOR := Color("#b3bac2")
const BACK_LIGHT := Color("#e2e6e9")
const BACK_DARK := Color("#7a838d")
const SPIKE_COLOR := Color("#8d97a1")
const SPIKE_LIGHT := Color("#e2e6e9")
const SPIKE_DARK := Color("#626c76")
const BELLY_COLOR := Color("#f4f0e6")
const BELLY_SHADE := Color("#d8d2c5")
const NOSE_COLOR := Color("#1a1c20")
const EYE_WHITE := Color.WHITE
const PUPIL_COLOR := Color("#102018")

## En mapas "_dark" el erizo es una silueta negra salvo el ojo.
var blackout: bool = false
## +1 camina a la derecha, -1 a la izquierda.
var direction: int = 1

var grid_rows: Array = []
var grid_row: int = 0
var grid_col: int = 0
var _time: float = 0.0


func configure(col: int, row: int, map_rows: Array) -> void:
	grid_col = col
	grid_row = row
	grid_rows = map_rows
	position = Vector2(float(col) * TILE, float(row) * TILE)
	direction = 1


func _ready() -> void:
	add_to_group("hedgehogs")
	collision_layer = 8
	collision_mask = 4
	monitoring = true
	monitorable = true
	if get_node_or_null("CollisionShape2D") == null:
		var collision := CollisionShape2D.new()
		collision.name = "CollisionShape2D"
		var box := RectangleShape2D.new()
		box.size = Vector2(20.0, 12.0)
		collision.shape = box
		collision.position = Vector2(TILE * 0.5, TILE * 0.5 + 6.0)
		add_child(collision)
	body_entered.connect(_on_body_entered)
	queue_redraw()


static func is_obstacle_cell(cell: String) -> bool:
	return cell in ["#", "=", "~", "o", "L", "<", ">", "T", "^", "v"]


static func is_support_cell(cell: String) -> bool:
	return cell in ["#", "=", "T"]


func _cell_at(col: int, row: int) -> String:
	if row < 0 or row >= grid_rows.size() or col < 0 or col >= 16:
		return "#"
	var row_text: String = grid_rows[row]
	if col >= row_text.length():
		return " "
	return row_text[col]


## True si la casilla `col` de la misma fila está libre y tiene apoyo justo
## debajo, de modo que el erizo puede avanzar hacia ella sin caerse.
func can_step_to(col: int) -> bool:
	if col < 0 or col >= 16 or grid_rows.is_empty():
		return false
	if grid_row < 0 or grid_row + 1 >= grid_rows.size():
		return false
	if is_obstacle_cell(_cell_at(col, grid_row)):
		return false
	return is_support_cell(_cell_at(col, grid_row + 1))


## Fotograma del andar (0 pies abiertos, 1 pies juntos), en dos pasos
## alternos como las tortugas de Mario.
func walk_frame() -> int:
	return int(floor(_time / WALK_FRAME_TIME)) % 2


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if grid_rows.is_empty():
		return
	var step := SPEED * delta
	var next_col := grid_col + direction
	if direction > 0:
		next_col = int(floor((position.x + TILE + step) / TILE))
	else:
		next_col = int(floor((position.x - step) / TILE))
	if not can_step_to(next_col):
		direction = -direction
		return
	position.x += float(direction) * step
	# La fila de la rejilla no cambia: el erizo nunca cae de su plataforma.
	grid_col = int(floor((position.x + TILE * 0.5) / TILE))


## El erizo es invencible: el hachazo sólo hace sonar `craft` y deja que el
## sapo retroceda (eso lo gestiona frog.gd al detectar el impacto).
func hit_axe(_direction: int) -> void:
	GameState.play_sfx("craft")


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("die"):
		body.die()


func _draw() -> void:
	_draw_art(self, Vector2.ZERO)


func _draw_art(canvas: CanvasItem, origin: Vector2) -> void:
	# Se espeja según la dirección de marcha; el dibujo base mira a la derecha.
	var flip := 1.0 if direction >= 0 else -1.0
	canvas.draw_set_transform(origin + Vector2(TILE * 0.5, TILE * 0.5), 0.0, Vector2(flip, 1.0))

	var back := BACK_COLOR
	var back_light := BACK_LIGHT
	var back_dark := BACK_DARK
	var spike := SPIKE_COLOR
	var spike_light := SPIKE_LIGHT
	var spike_dark := SPIKE_DARK
	var belly := BELLY_COLOR
	var belly_shade := BELLY_SHADE
	var nose := NOSE_COLOR
	if blackout:
		back = Blackout.BLACK
		back_light = Blackout.BLACK
		back_dark = Blackout.BLACK
		spike = Blackout.BLACK
		spike_light = Blackout.BLACK
		spike_dark = Blackout.BLACK
		belly = Blackout.BLACK
		belly_shade = Blackout.BLACK
		nose = Blackout.BLACK

	var frame := walk_frame()
	# El lomo y las púas suben 1 px en un paso; la base queda clavada al suelo.
	var upper_y := -1.0 if frame == 1 else 0.0

	# Púas grandes y afiladas alrededor del arco: dejan claro que no se pisa.
	# Lado izquierdo.
	canvas.draw_rect(Rect2(-10.0, 2.0 + upper_y, 4.0, 4.0), spike)
	canvas.draw_rect(Rect2(-11.0, 0.0 + upper_y, 3.0, 3.0), spike)
	canvas.draw_rect(Rect2(-12.0, -2.0 + upper_y, 2.0, 2.0), spike_light)
	canvas.draw_rect(Rect2(-12.0, -1.0 + upper_y, 1.0, 1.0), spike_dark)
	# Superior izquierda.
	canvas.draw_rect(Rect2(-8.0, 0.0 + upper_y, 4.0, 5.0), spike)
	canvas.draw_rect(Rect2(-7.0, -3.0 + upper_y, 3.0, 3.0), spike)
	canvas.draw_rect(Rect2(-7.0, -3.0 + upper_y, 1.0, 2.0), spike_dark)
	canvas.draw_rect(Rect2(-6.0, -6.0 + upper_y, 2.0, 3.0), spike_light)
	# Centro izquierda.
	canvas.draw_rect(Rect2(-4.0, -1.0 + upper_y, 4.0, 5.0), spike)
	canvas.draw_rect(Rect2(-3.0, -4.0 + upper_y, 3.0, 3.0), spike)
	canvas.draw_rect(Rect2(-3.0, -4.0 + upper_y, 1.0, 2.0), spike_dark)
	canvas.draw_rect(Rect2(-2.0, -8.0 + upper_y, 2.0, 4.0), spike_light)
	# Centro derecha.
	canvas.draw_rect(Rect2(0.0, -1.0 + upper_y, 4.0, 5.0), spike)
	canvas.draw_rect(Rect2(1.0, -4.0 + upper_y, 3.0, 3.0), spike)
	canvas.draw_rect(Rect2(1.0, -4.0 + upper_y, 1.0, 2.0), spike_dark)
	canvas.draw_rect(Rect2(2.0, -8.0 + upper_y, 2.0, 4.0), spike_light)
	# Superior derecha.
	canvas.draw_rect(Rect2(4.0, 0.0 + upper_y, 4.0, 5.0), spike)
	canvas.draw_rect(Rect2(5.0, -3.0 + upper_y, 3.0, 3.0), spike)
	canvas.draw_rect(Rect2(5.0, -3.0 + upper_y, 1.0, 2.0), spike_dark)
	canvas.draw_rect(Rect2(6.0, -6.0 + upper_y, 2.0, 3.0), spike_light)
	# Lado derecho.
	canvas.draw_rect(Rect2(6.0, 2.0 + upper_y, 4.0, 4.0), spike)
	canvas.draw_rect(Rect2(8.0, 0.0 + upper_y, 3.0, 3.0), spike)
	canvas.draw_rect(Rect2(10.0, -2.0 + upper_y, 2.0, 2.0), spike_light)
	canvas.draw_rect(Rect2(11.0, -1.0 + upper_y, 1.0, 1.0), spike_dark)

	# Lomo gris plata en forma de medio círculo (radio 10, base en y=12).
	canvas.draw_rect(Rect2(-2.0, 0.0 + upper_y, 4.0, 1.0), back)
	canvas.draw_rect(Rect2(-4.0, 1.0 + upper_y, 8.0, 1.0), back)
	canvas.draw_rect(Rect2(-5.0, 2.0 + upper_y, 10.0, 1.0), back)
	canvas.draw_rect(Rect2(-7.0, 3.0 + upper_y, 14.0, 1.0), back)
	canvas.draw_rect(Rect2(-8.0, 4.0 + upper_y, 16.0, 1.0), back)
	canvas.draw_rect(Rect2(-9.0, 5.0 + upper_y, 18.0, 1.0), back)
	canvas.draw_rect(Rect2(-10.0, 6.0 + upper_y, 20.0, 4.0), back)
	canvas.draw_rect(Rect2(-7.0, 1.0 + upper_y, 6.0, 1.0), back_light)
	canvas.draw_rect(Rect2(-8.0, 3.0 + upper_y, 3.0, 1.0), back_light)

	# Vientre blanco roto en la mitad inferior, plano sobre la plataforma.
	canvas.draw_rect(Rect2(-10.0, 7.0, 20.0, 5.0), belly)
	canvas.draw_rect(Rect2(-9.0, 11.0, 18.0, 1.0), belly_shade)
	canvas.draw_rect(Rect2(-9.0, 6.0, 18.0, 1.0), back_dark)

	# Cara abajo del todo: ojo grande y hocico puntiagudo con nariz, sin boca.
	canvas.draw_rect(Rect2(2.0, 5.0, 5.0, 5.0), back_dark)
	canvas.draw_rect(Rect2(3.0, 6.0, 3.0, 3.0), EYE_WHITE)
	canvas.draw_rect(Rect2(5.0, 7.0, 1.0, 1.0), PUPIL_COLOR)
	canvas.draw_rect(Rect2(8.0, 8.0, 3.0, 3.0), belly)
	canvas.draw_rect(Rect2(9.0, 8.0, 2.0, 1.0), belly_shade)
	canvas.draw_rect(Rect2(11.0, 9.0, 1.0, 2.0), nose)
	canvas.draw_rect(Rect2(8.0, 10.0, 3.0, 1.0), belly_shade)

	# Sin patas visibles: el borde inferior (y=12) toca la plataforma.
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_waterfall_silhouette(canvas: CanvasItem, origin: Vector2) -> void:
	_draw_art(canvas, origin)
