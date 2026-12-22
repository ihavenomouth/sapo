extends Area2D
## Erizo `*`: patrulla izquierda/derecha por encima de los bloques sin caerse
## de ellos (da media vuelta en bordes y paredes). Es invencible: mata al
## sapo por contacto y, aunque el hachazo lo alcance, no se altera; sólo
## suena `craft` y el sapo recibe el retroceso habitual. Su diseño es un
## guiño azul con púas y zapatos rojos al erizo de Sonic, como el Porcupo
## de Super Mario Bros 2 (USA), con andar alterno de dos pasos.

const Blackout := preload("res://scripts/blackout_style.gd")

const TILE := 24.0
const SCREEN_WIDTH := 384.0
const SPEED := 36.0
const WALK_FRAME_TIME := 0.14

const FUR_COLOR := Color("#2f6fd6")
const FUR_LIGHT := Color("#5b9bff")
const FUR_DARK := Color("#1d479e")
const SKIN_COLOR := Color("#f2c99b")
const SKIN_LIGHT := Color("#ffe3bd")
const NOSE_COLOR := Color("#1a1420")
const SHOE_COLOR := Color("#d8343f")
const SHOE_LIGHT := Color("#ff6b72")
const SHOE_DARK := Color("#8e1b27")
const GLOVE_COLOR := Color.WHITE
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
		box.size = Vector2(18.0, 14.0)
		collision.shape = box
		collision.position = Vector2(TILE * 0.5, TILE * 0.5 + 2.0)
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

	var fur := FUR_COLOR
	var fur_light := FUR_LIGHT
	var fur_dark := FUR_DARK
	var skin := SKIN_COLOR
	var skin_light := SKIN_LIGHT
	var nose := NOSE_COLOR
	var shoe := SHOE_COLOR
	var shoe_light := SHOE_LIGHT
	var shoe_dark := SHOE_DARK
	var glove := GLOVE_COLOR
	if blackout:
		fur = Blackout.BLACK
		fur_light = Blackout.BLACK
		fur_dark = Blackout.BLACK
		skin = Blackout.BLACK
		skin_light = Blackout.BLACK
		nose = Blackout.BLACK
		shoe = Blackout.BLACK
		shoe_light = Blackout.BLACK
		shoe_dark = Blackout.BLACK
		glove = Blackout.BLACK

	var frame := walk_frame()
	# El cuerpo sube 1 px en el paso con los pies juntos; los zapatos no.
	var upper_y := -1.0 if frame == 1 else 0.0

	# Púas azules barridas hacia atrás, con brillo superior y sombra inferior.
	canvas.draw_rect(Rect2(-2.0, -6.0 + upper_y, 5.0, 4.0), fur)
	canvas.draw_rect(Rect2(-6.0, -7.0 + upper_y, 5.0, 3.0), fur)
	canvas.draw_rect(Rect2(-9.0, -8.0 + upper_y, 4.0, 3.0), fur)
	canvas.draw_rect(Rect2(-11.0, -7.0 + upper_y, 2.0, 2.0), fur)
	canvas.draw_rect(Rect2(-9.0, -8.0 + upper_y, 4.0, 1.0), fur_light)
	canvas.draw_rect(Rect2(-6.0, -7.0 + upper_y, 3.0, 1.0), fur_light)
	canvas.draw_rect(Rect2(-11.0, -5.0 + upper_y, 4.0, 1.0), fur_dark)
	canvas.draw_rect(Rect2(-3.0, -2.0 + upper_y, 7.0, 4.0), fur)
	canvas.draw_rect(Rect2(-7.0, -3.0 + upper_y, 5.0, 4.0), fur)
	canvas.draw_rect(Rect2(-10.0, -2.0 + upper_y, 4.0, 3.0), fur)
	canvas.draw_rect(Rect2(-11.0, -1.0 + upper_y, 2.0, 2.0), fur)
	canvas.draw_rect(Rect2(-9.0, -3.0 + upper_y, 4.0, 1.0), fur_light)
	canvas.draw_rect(Rect2(-8.0, 0.0 + upper_y, 5.0, 1.0), fur_dark)
	canvas.draw_rect(Rect2(-2.0, 2.0 + upper_y, 5.0, 4.0), fur)
	canvas.draw_rect(Rect2(-5.0, 3.0 + upper_y, 4.0, 3.0), fur)
	canvas.draw_rect(Rect2(-8.0, 4.0 + upper_y, 4.0, 2.0), fur)
	canvas.draw_rect(Rect2(-10.0, 5.0 + upper_y, 2.0, 2.0), fur)
	canvas.draw_rect(Rect2(-7.0, 4.0 + upper_y, 3.0, 1.0), fur_light)
	canvas.draw_rect(Rect2(-8.0, 6.0 + upper_y, 4.0, 1.0), fur_dark)

	# Zapatos rojos con calcetín/ribete blanco: dos pasos alternos.
	var back_x := -7.0 if frame == 0 else -4.0
	var front_x := 3.0 if frame == 0 else 2.0
	canvas.draw_rect(Rect2(back_x + 1.0, 7.0, 2.0, 2.0), glove)
	canvas.draw_rect(Rect2(front_x + 3.0, 7.0, 2.0, 2.0), glove)
	canvas.draw_rect(Rect2(back_x, 8.0, 5.0, 3.0), shoe)
	canvas.draw_rect(Rect2(front_x, 8.0, 5.0, 3.0), shoe)
	canvas.draw_rect(Rect2(back_x + 1.0, 8.0, 2.0, 1.0), shoe_light)
	canvas.draw_rect(Rect2(front_x + 1.0, 8.0, 2.0, 1.0), shoe_light)
	canvas.draw_rect(Rect2(back_x + 2.0, 8.0, 1.0, 2.0), glove)
	canvas.draw_rect(Rect2(front_x + 2.0, 8.0, 1.0, 2.0), glove)
	canvas.draw_rect(Rect2(back_x, 10.0, 5.0, 1.0), shoe_dark)
	canvas.draw_rect(Rect2(front_x, 10.0, 5.0, 1.0), shoe_dark)

	# Cuerpo azul redondeado con panza clara.
	canvas.draw_rect(Rect2(-6.0, 0.0 + upper_y, 11.0, 7.0), fur)
	canvas.draw_rect(Rect2(-5.0, -2.0 + upper_y, 9.0, 9.0), fur)
	canvas.draw_rect(Rect2(-5.0, -2.0 + upper_y, 6.0, 2.0), fur_light)
	canvas.draw_rect(Rect2(-2.0, 2.0 + upper_y, 6.0, 5.0), skin)
	canvas.draw_rect(Rect2(-1.0, 1.0 + upper_y, 4.0, 6.0), skin)
	canvas.draw_rect(Rect2(0.0, 3.0 + upper_y, 2.0, 2.0), skin_light)

	# Cabeza con oreja puntiaguda, hocico, ojo grande y nariz negra.
	canvas.draw_rect(Rect2(2.0, -3.0 + upper_y, 6.0, 7.0), fur)
	canvas.draw_rect(Rect2(4.0, -6.0 + upper_y, 2.0, 3.0), fur)
	canvas.draw_rect(Rect2(4.0, -5.0 + upper_y, 1.0, 1.0), skin)
	canvas.draw_rect(Rect2(7.0, 1.0 + upper_y, 4.0, 4.0), skin)
	canvas.draw_rect(Rect2(8.0, 0.0 + upper_y, 2.0, 2.0), skin)
	canvas.draw_rect(Rect2(10.0, 2.0 + upper_y, 2.0, 2.0), nose)
	canvas.draw_rect(Rect2(8.0, 5.0 + upper_y, 2.0, 1.0), fur_dark)
	canvas.draw_rect(Rect2(4.0, -2.0 + upper_y, 4.0, 4.0), EYE_WHITE)
	canvas.draw_rect(Rect2(7.0, -1.0 + upper_y, 2.0, 3.0), EYE_WHITE)
	canvas.draw_rect(Rect2(7.0, 0.0 + upper_y, 2.0, 2.0), PUPIL_COLOR)
	canvas.draw_rect(Rect2(7.0, 0.0 + upper_y, 1.0, 1.0), Color.WHITE)

	# Guante blanco balanceándose con el paso.
	var glove_x := 0.0 if frame == 0 else 1.0
	canvas.draw_rect(Rect2(-1.0 + glove_x, 4.0 + upper_y, 2.0, 2.0), glove)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_waterfall_silhouette(canvas: CanvasItem, origin: Vector2) -> void:
	_draw_art(canvas, origin)
