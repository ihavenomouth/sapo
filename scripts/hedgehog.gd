extends Area2D
## Erizo `*`: patrulla izquierda/derecha por encima de los bloques sin caerse
## de ellos (da media vuelta en bordes y paredes). Es invencible: mata al
## sapo por contacto y, aunque el hachazo lo alcance, no se altera; sólo
## suena `craft` y el sapo recibe el retroceso habitual. Su diseño es propio:
## un erizo rechoncho de cuerpo oxidado con púas oscuras peinadas hacia atrás,
## cara crema abajo a la derecha y andar en dos pasos con leve balanceo.

const Blackout := preload("res://scripts/blackout_style.gd")

const TILE := 24.0
const SCREEN_WIDTH := 384.0
const SPEED := 36.0
const WALK_FRAME_TIME := 0.14

const BODY_COLOR := Color("#b9553a")
const BODY_LIGHT := Color("#dc7d52")
const BODY_DARK := Color("#823423")
const QUILL_COLOR := Color("#552d27")
const QUILL_TIP := Color("#e0a468")
const FACE_COLOR := Color("#f6e7c6")
const FACE_SHADE := Color("#d7bc92")
const EYE_COLOR := Color("#2b1511")
const EYE_GLINT := Color("#ffffff")
const NOSE_COLOR := Color("#3c1d17")

## Parpadeo idle: cierra los ojos un instante cada pocos segundos.
const BLINK_INTERVAL := 3.0
const BLINK_DURATION := 0.14

## Sprite original de 16x15: `B` cuerpo, `b` luz, `d` sombra, `S` púas,
## `h` punta de púa, `F` cara, `f` sombra de cara, `K` ojo, `W` brillo del ojo,
## `N` hocico y espacio transparente.
const SPRITE_ROWS := [
	"     h   h      ",
	" h   SS  S      ",
	" SS SSS SSS h   ",
	" SSSSbbbbbBSSS  ",
	" SSbbbbbBBBBBS  ",
	"hSbbbbbBBBBBBBS ",
	"SBbbbBBBBBBBBBB ",
	"SBbbBBBBBBFFFBB ",
	"SBBBBBBBBFWKKFB ",
	" BBBBBBBFFKKKfB ",
	" BBBBBBBFFKKKFN ",
	" BBBBBBBFFFFFFN ",
	" BBBBBBBBFFFffd ",
	" ddddddddffffdd ",
	"  dddddddddddd  ",
]
## Límites en píxeles de pantalla al escalar el sprite 16x15 a la casilla 24
## (1,5x en horizontal y ~1,53x en vertical), con enteros para que quede nítido.
const X_BOUNDS := [0, 1, 3, 4, 6, 7, 9, 10, 12, 13, 15, 16, 18, 19, 21, 22, 24]
const Y_BOUNDS := [0, 1, 3, 4, 6, 7, 9, 10, 12, 13, 15, 16, 18, 19, 21, 23]

## En mapas "_dark" el erizo es una silueta negra salvo la cara.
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
		collision.position = Vector2(TILE * 0.5, TILE * 0.5 + 5.0)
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


## Fotograma del andar (0 y 1), en dos pasos alternos como las tortugas de Mario.
func walk_frame() -> int:
	return int(floor(_time / WALK_FRAME_TIME)) % 2


## True durante el breve parpadeo idle.
func is_blinking() -> bool:
	var phase := fmod(_time, BLINK_INTERVAL)
	return phase >= BLINK_INTERVAL - BLINK_DURATION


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


func _sprite_color(cell: String) -> Color:
	if cell == " ":
		return Color(0, 0, 0, 0)
	if blackout:
		return Color.WHITE if cell in ["F", "W"] else Blackout.BLACK
	match cell:
		"F":
			return FACE_COLOR
		"f":
			return FACE_SHADE
		"K":
			return EYE_COLOR
		"W":
			return EYE_GLINT
		"N":
			return NOSE_COLOR
		"S":
			return QUILL_COLOR
		"h":
			return QUILL_TIP
		"b":
			return BODY_LIGHT
		"d":
			return BODY_DARK
		_:
			return BODY_COLOR


func _draw_art(canvas: CanvasItem, origin: Vector2) -> void:
	# Se espeja según la dirección de marcha; el dibujo base mira a la derecha.
	var flip := 1.0 if direction >= 0 else -1.0
	canvas.draw_set_transform(origin + Vector2(TILE * 0.5, TILE * 0.5), 0.0, Vector2(flip, 1.0))


	var frame := walk_frame()
	# El sprite completo sube 1 px en un paso; la fila inferior toca el bloque.
	var upper_y := -1.0 if frame == 1 else 0.0
	var top_left := Vector2(-TILE * 0.5, -TILE * 0.5 + 1.0 + upper_y)
	for row_index in range(SPRITE_ROWS.size()):
		var row_text: String = SPRITE_ROWS[row_index]
		var y0: float = top_left.y + float(Y_BOUNDS[row_index])
		var row_height: float = float(Y_BOUNDS[row_index + 1] - Y_BOUNDS[row_index])
		var x := 0
		while x < row_text.length():
			var cell := row_text[x]
			if cell == " ":
				x += 1
				continue
			var start_x := x
			while x < row_text.length() and row_text[x] == cell:
				x += 1
			var rect := Rect2(
				top_left.x + float(X_BOUNDS[start_x]),
				y0,
				float(X_BOUNDS[x] - X_BOUNDS[start_x]),
				row_height
			)
			canvas.draw_rect(rect, _sprite_color(cell))
	if is_blinking():
		_draw_blink(canvas, top_left)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_source_block(canvas: CanvasItem, top_left: Vector2, x0: int, y0: int, x1: int, y1: int, color: Color) -> void:
	var rect := Rect2(
		top_left.x + float(X_BOUNDS[x0]),
		top_left.y + float(Y_BOUNDS[y0]),
		float(X_BOUNDS[x1] - X_BOUNDS[x0]),
		float(Y_BOUNDS[y1] - Y_BOUNDS[y0])
	)
	canvas.draw_rect(rect, color)


## Cierra el ojo: rellena la cuenca con la cara y deja una línea de párpado.
func _draw_blink(canvas: CanvasItem, top_left: Vector2) -> void:
	var face := Color.WHITE if blackout else FACE_COLOR
	var lid := Blackout.BLACK if blackout else QUILL_COLOR
	_draw_source_block(canvas, top_left, 10, 8, 13, 11, face)
	_draw_source_block(canvas, top_left, 10, 9, 13, 10, lid)


func draw_waterfall_silhouette(canvas: CanvasItem, origin: Vector2) -> void:
	_draw_art(canvas, origin)
