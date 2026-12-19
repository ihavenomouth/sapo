extends AnimatableBody2D
## Plataforma móvil horizontal de 1 tile. Se dibuja con el mismo estilo que
## las plataformas `=` y recorre en vaivén las casillas `-` contiguas del
## mapa: empieza en el centro del recorrido (mitad exacta también con un
## número par de casillas) y se mueve primero hacia la derecha.

const TILE := 24.0
const SPEED := 48.0

var start_col := 0
var map_row := 0
var run_length := 1
var min_x := 0.0
var max_x := 0.0
var initial_x := 0.0
var direction := 1


func setup(col: int, row: int, length: int) -> void:
	start_col = col
	map_row = row
	run_length = maxi(1, length)
	min_x = float(start_col) * TILE
	max_x = float(start_col + run_length - 1) * TILE
	initial_x = (min_x + max_x) * 0.5
	direction = 1
	position = Vector2(initial_x, float(map_row) * TILE)


func _ready() -> void:
	add_to_group("moving_platforms")
	collision_layer = 2
	collision_mask = 0
	var collision := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(TILE, TILE)
	collision.shape = box
	collision.position = Vector2(TILE * 0.5, TILE * 0.5)
	collision.one_way_collision = true
	add_child(collision)


func _physics_process(delta: float) -> void:
	if max_x - min_x <= 0.001:
		return
	var next_x := position.x + float(direction) * SPEED * delta
	if next_x >= max_x:
		position.x = max_x
		direction = -1
	elif next_x <= min_x:
		position.x = min_x
		direction = 1
	else:
		position.x = next_x


func _draw() -> void:
	# Mismo tablón que las plataformas `=` (coordenadas locales al tile).
	draw_rect(Rect2(0.0, 0.0, TILE, 7.0), Color("#c58b4a"))
	draw_rect(Rect2(0.0, 0.0, TILE, 2.0), Color("#e3b06a"))
	draw_rect(Rect2(0.0, 7.0, TILE, 4.0), Color("#6b4326"))
	draw_rect(Rect2(11.0, 0.0, 2.0, 7.0), Color("#9a6735"))
