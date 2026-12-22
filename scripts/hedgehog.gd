extends Area2D
## Erizo `*`: patrulla izquierda/derecha por encima de los bloques sin caerse
## de ellos (da media vuelta en bordes y paredes). Es invencible: mata al
## sapo por contacto y, aunque el hachazo lo alcance, no se altera; sólo
## suena `craft` y el sapo recibe el retroceso habitual.

const Blackout := preload("res://scripts/blackout_style.gd")

const TILE := 24.0
const SCREEN_WIDTH := 384.0
const SPEED := 36.0
const BODY_COLOR := Color("#8a5a32")
const BODY_DARK := Color("#5b3a20")
const SPIKES_DARK := Color("#3f2c1e")
const SPIKES_LIGHT := Color("#a97945")
const SNOUT_COLOR := Color("#d9b07a")
const NOSE_COLOR := Color("#2a1c14")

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

	var body := BODY_COLOR
	var dark := BODY_DARK
	var spike_dark := SPIKES_DARK
	var spike_light := SPIKES_LIGHT
	var snout := SNOUT_COLOR
	if blackout:
		body = Blackout.BLACK
		dark = Blackout.BLACK
		spike_dark = Blackout.BLACK
		spike_light = Blackout.BLACK
		snout = Blackout.BLACK

	# Patas cortas pegadas al suelo.
	canvas.draw_rect(Rect2(-8.0, 8.0, 4.0, 3.0), dark)
	canvas.draw_rect(Rect2(2.0, 8.0, 4.0, 3.0), dark)
	# Cuerpo redondeado a bloques y hocico claro.
	canvas.draw_rect(Rect2(-10.0, 2.0, 18.0, 7.0), body)
	canvas.draw_rect(Rect2(-8.0, 0.0, 14.0, 9.0), body)
	canvas.draw_rect(Rect2(-10.0, 5.0, 20.0, 3.0), dark)
	canvas.draw_rect(Rect2(7.0, 4.0, 5.0, 4.0), snout)
	canvas.draw_rect(Rect2(11.0, 5.0, 2.0, 2.0), NOSE_COLOR if not blackout else Blackout.BLACK)
	# Púas escalonadas en el lomo.
	var spikes := [
		Rect2(-9.0, -2.0, 4.0, 3.0), Rect2(-4.0, -5.0, 4.0, 6.0),
		Rect2(0.0, -6.0, 4.0, 7.0), Rect2(4.0, -4.0, 4.0, 5.0),
		Rect2(-6.0, -3.0, 3.0, 3.0),
	]
	var highlight := [Rect2(-3.0, -4.0, 2.0, 3.0), Rect2(1.0, -5.0, 2.0, 3.0), Rect2(5.0, -3.0, 2.0, 2.0)]
	for rect_value in spikes:
		var spike_rect: Rect2 = rect_value
		canvas.draw_rect(spike_rect, spike_dark)
	for rect_value in highlight:
		var light_rect: Rect2 = rect_value
		canvas.draw_rect(light_rect, spike_light)
	# Ojo.
	canvas.draw_rect(Rect2(6.0, 2.0, 2.0, 2.0), Color.WHITE)
	canvas.draw_rect(Rect2(7.0, 2.0, 1.0, 1.0), Color("#1a1420"))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_waterfall_silhouette(canvas: CanvasItem, origin: Vector2) -> void:
	_draw_art(canvas, origin)
