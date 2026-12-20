extends StaticBody2D
## Tótem escupefuego `<` / `>`: bloque sólido de 24x24 que se comporta como un
## `#`, pero con un muesca en el lado hacia el que mira (aspecto más delgado).
## Dispara una bola de fuego cada 5 s en su dirección. Si hay varios tótems en
## la sala, los pares (2.º, 4.º...) empiezan a disparar a los 2,5 s de cargar
## la fase; los impares lo hacen a los 5 s. Después mantienen el ciclo de 5 s.

const FIREBALL_SCRIPT := preload("res://scripts/fireball.gd")
const Blackout := preload("res://scripts/blackout_style.gd")
const TILE := 24.0
const FIRE_INTERVAL := 5.0
const EVEN_INITIAL_DELAY := 2.5
const ODD_INITIAL_DELAY := 5.0
const FLASH_DURATION := 0.14
const RECOIL_DURATION := 0.10
## Distancia del centro del tile al centro de la bola al nacer (fuera del
## bloque, para no chocar con el propio tótem).
const SPAWN_OFFSET := 17.0
const CEILING_EXTENSION_HEIGHT := 480.0

## +1 mira/dispara a la derecha (`>`), -1 a la izquierda (`<`).
var direction: int = 1
## Orden de aparición del tótem en la sala (1, 2, 3...).
var totem_index: int = 1
var grid_col: int = 0
var grid_row: int = 0
## En mapas "_dark" el tótem es una silueta negra (y sus bolas también).
var blackout: bool = false

var _cooldown: float = ODD_INITIAL_DELAY
var _time: float = 0.0
var _flash_time: float = 0.0
var _recoil_time: float = 0.0


static func initial_delay_for(index: int) -> float:
	return EVEN_INITIAL_DELAY if index > 1 and index % 2 == 0 else ODD_INITIAL_DELAY


func configure(col: int, row: int, dir: int, index: int) -> void:
	grid_col = col
	grid_row = row
	direction = 1 if dir > 0 else -1
	totem_index = maxi(1, index)
	position = Vector2(float(col) * TILE, float(row) * TILE)
	_cooldown = initial_delay_for(totem_index)


func _ready() -> void:
	add_to_group("totems")
	collision_layer = 1
	collision_mask = 0
	var collision := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(TILE, TILE)
	collision.shape = box
	collision.position = Vector2(TILE * 0.5, TILE * 0.5)
	add_child(collision)
	if grid_row == 0:
		# Como un `#` de la fila 0: prolonga su colisión hacia arriba.
		var ceiling := CollisionShape2D.new()
		var ceiling_box := RectangleShape2D.new()
		ceiling_box.size = Vector2(TILE, CEILING_EXTENSION_HEIGHT + TILE)
		ceiling.shape = ceiling_box
		ceiling.position = Vector2(TILE * 0.5, (TILE - CEILING_EXTENSION_HEIGHT) * 0.5)
		add_child(ceiling)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_time += delta
	_flash_time = maxf(_flash_time - delta, 0.0)
	_recoil_time = maxf(_recoil_time - delta, 0.0)
	_cooldown -= delta
	while _cooldown <= 0.0:
		_fire()
		_cooldown += FIRE_INTERVAL
	queue_redraw()


func _fire() -> void:
	var ball: Area2D = FIREBALL_SCRIPT.new()
	ball.blackout = blackout
	ball.configure(direction, totem_index)
	ball.position = Vector2(
		position.x + TILE * 0.5 + float(direction) * SPAWN_OFFSET,
		position.y + TILE * 0.5
	)
	if get_parent() != null:
		get_parent().add_child(ball)
	_flash_time = FLASH_DURATION
	_recoil_time = RECOIL_DURATION
	GameState.play_sfx("craft")


func _cut_for_y(y: int) -> int:
	# Muesca escalonada en el lado al que mira el tótem: 24, 20, 16, 20, 24 px
	# de ancho (como el ejemplo 5-4-3-4-5 del bloque normal frente al tótem).
	if y >= 10 and y < 14:
		return 8
	if y >= 6 and y < 18:
		return 4
	return 0


func _draw_band(origin: Vector2, y0: int, y1: int, color: Color) -> void:
	var cut := _cut_for_y(y0)
	var x0 := float(cut) if direction < 0 else 0.0
	var x1 := TILE if direction < 0 else TILE - float(cut)
	draw_rect(Rect2(origin + Vector2(x0, float(y0)), Vector2(x1 - x0, float(y1 - y0))), color)


func _draw() -> void:
	# Retroceso visual de 2 px en sentido contrario al disparo (la colisión no
	# se mueve; sólo es animación).
	var kick := 0.0
	if _recoil_time > 0.0:
		kick = roundf(-float(direction) * 2.0 * (_recoil_time / RECOIL_DURATION))
	draw_set_transform(Vector2(kick, 0.0), 0.0, Vector2.ONE)
	var origin := Vector2.ZERO

	if blackout:
		for band in [[0, 6], [6, 10], [10, 14], [14, 18], [18, 24]]:
			_draw_band(origin, int(band[0]), int(band[1]), Blackout.BLACK)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var variant := (grid_col * 7 + grid_row * 13) % 3
	var base := Color("#3a4054") if variant == 0 else (Color("#343a4c") if variant == 1 else Color("#3f465c"))
	# Mismo bloque que `#`, recortado por bandas para dejar la muesca al aire.
	for band in [[0, 6], [6, 10], [10, 14], [14, 18], [18, 24]]:
		_draw_band(origin, int(band[0]), int(band[1]), base)
	_draw_band(origin, 0, 3, Color("#5b6480"))
	_draw_band(origin, 21, 24, Color("#222736"))
	_draw_band(origin, 11, 13, Color("#2a2f3f"))
	draw_rect(Rect2(origin + Vector2(8.0, 0.0), Vector2(2.0, 11.0)), Color("#2a2f3f"))
	draw_rect(Rect2(origin + Vector2(16.0, 14.0), Vector2(2.0, 10.0)), Color("#2a2f3f"))

	# Canto interior oscuro de la muesca para dar sensación de profundidad.
	for band in [[6, 10, 4], [10, 14, 8], [14, 18, 4]]:
		var cut: int = int(band[2])
		var edge_x := float(cut) if direction < 0 else TILE - float(cut) - 2.0
		draw_rect(Rect2(origin + Vector2(edge_x, float(band[0])), Vector2(2.0, float(int(band[1]) - int(band[0])))), Color("#232838"))

	# Brasa en el fondo de la boca: se aviva justo antes de disparar.
	var ember_x := 8.0 if direction < 0 else 14.0
	var charged := _cooldown <= 0.75
	if charged and int(_time * 18.0) % 2 == 0:
		draw_rect(Rect2(origin + Vector2(ember_x, 11.0), Vector2(2.0, 2.0)), Color("#ffe066"))
	else:
		draw_rect(Rect2(origin + Vector2(ember_x, 11.0), Vector2(2.0, 2.0)), Color("#f27a2a"))
	draw_rect(Rect2(origin + Vector2(ember_x, 11.0), Vector2(1.0, 1.0)), Color("#fff6b8"))

	# Fogonazo en la boca al disparar.
	if _flash_time > 0.0:
		var p := clampf(_flash_time / FLASH_DURATION, 0.0, 1.0)
		var mouth_x := TILE if direction > 0 else 0.0
		var outer_len := 3.0 + roundf(5.0 * p)
		var outer_x := mouth_x if direction > 0 else mouth_x - outer_len
		draw_rect(Rect2(outer_x, 9.0, outer_len, 6.0), Color("#f27a2a"))
		var inner_len := 2.0 + roundf(3.0 * p)
		var inner_x := mouth_x if direction > 0 else mouth_x - inner_len
		draw_rect(Rect2(inner_x, 11.0, inner_len, 2.0), Color("#ffe066"))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
