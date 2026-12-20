extends Node2D
## Luciérnaga `l`: tile traspasable y sin colisión. Si el sapo se acerca a
## menos de FLEE_DISTANCE (2,3 tiles) huye en dirección contraria; si se aleja
## lo suficiente de su hogar (RETURN_DISTANCE), vuelve suavemente a su celda
## original. Ilumina en un radio de medio tile (12 px) con luz blanquecina:
## esa luz la dibuja `LightingLayer` (z=60) a partir de la posición del nodo.

const Blackout := preload("res://scripts/blackout_style.gd")
const TILE := 24.0
const SCREEN_WIDTH := 384.0
const SCREEN_HEIGHT := 216.0
const FIREFLY_Z := 25
const FLEE_DISTANCE := 56.0
const RETURN_DISTANCE := 80.0
const FLEE_SPEED := 64.0
const RETURN_SPEED := 48.0

const BODY_COLOR := Color("#f4fbff")
const BODY_WARM := Color("#e8ffd6")
const WING_COLOR := Color(0.78, 0.92, 1.0, 0.80)
const WING_EDGE := Color(0.94, 0.99, 1.0, 0.92)

## Celda (esquina superior izquierda) a la que vuelve cuando no tiene miedo.
var home_position := Vector2.ZERO
## True mientras huye o espera alejado porque el sapo sigue cerca de su hogar.
var is_fleeing: bool = false
## Fase estable por celda para que cada luciérnaga aletee a su ritmo.
var phase: float = 0.0
## En mapas "_dark" la luciérnaga es una silueta negra y no aporta luz.
var blackout: bool = false

var _time := 0.0
var _configured := false


func configure(col: int, row: int) -> void:
	home_position = Vector2(float(col) * TILE, float(row) * TILE)
	position = home_position
	phase = float(col) * 1.73 + float(row) * 2.41
	_configured = true


func _ready() -> void:
	add_to_group("fireflies")
	z_index = FIREFLY_Z
	if not _configured:
		home_position = position


func _physics_process(delta: float) -> void:
	_time += delta
	var tome := Vector2(TILE * 0.5, TILE * 0.5)
	# Sólo reacciona al sapo de su misma pantalla (durante el deslizamiento
	# entre salas conviven dos niveles y dos sapos).
	var frog: Node2D = null
	var parent := get_parent()
	for node in get_tree().get_nodes_in_group("player"):
		var candidate := node as Node2D
		if candidate == null:
			continue
		if parent == null or parent.is_ancestor_of(candidate):
			frog = candidate
			break
	var frog_center := Vector2.INF
	var frog_near_firefly := false
	var frog_near_home := false
	if frog != null and frog.get("alive") != false and frog.get("active") != false:
		frog_center = frog.global_position + tome
		var own_center := global_position + tome
		frog_near_firefly = own_center.distance_to(frog_center) <= FLEE_DISTANCE
		# El hogar está en coordenadas locales del nivel: hay que pasarlo a
		# globales para compararlo con el sapo (el nivel puede estar desplazado).
		var parent_2d := parent as Node2D
		var home_global := parent_2d.to_global(home_position) if parent_2d != null else home_position
		var home_center := home_global + tome
		frog_near_home = home_center.distance_to(frog_center) < RETURN_DISTANCE
	if frog_near_firefly:
		is_fleeing = true
	# Sólo deja de tener miedo cuando el sapo se ha alejado de su hogar; así
	# no oscila yendo y viniendo mientras el sapo sigue plantado al lado.
	if is_fleeing and not frog_near_home:
		is_fleeing = false

	if is_fleeing:
		if frog_near_firefly and frog_center != Vector2.INF:
			var own_center := global_position + tome
			var away := own_center - frog_center
			if away.length_squared() < 0.0001:
				away = Vector2.RIGHT
			away = away.normalized()
			position += away * FLEE_SPEED * delta
			# No se sale de la pantalla (deja margen para que se vea entera).
			position.x = clampf(position.x, 0.0, SCREEN_WIDTH - TILE)
			position.y = clampf(position.y, 0.0, SCREEN_HEIGHT - TILE)
	else:
		position = position.move_toward(home_position, RETURN_SPEED * delta)
		if position.distance_to(home_position) < 0.01:
			position = home_position
	queue_redraw()


func distance_from_home() -> float:
	return position.distance_to(home_position)


func _draw() -> void:
	var flap := sin(_time * 26.0 + phase) * 1.6
	var bob := Vector2(sin(_time * 2.3 + phase) * 1.2, sin(_time * 3.4 + phase) * 1.6)
	var center := Vector2(TILE * 0.5, TILE * 0.5) + bob
	# Alas translúcidas que aletean arriba/abajo (2 px por ala).
	var left_wing := Rect2(roundf(center.x - 5.0), roundf(center.y - 2.0 + flap), 3.0, 2.0)
	var right_wing := Rect2(roundf(center.x + 2.0), roundf(center.y - 2.0 - flap * 0.7), 3.0, 2.0)
	if blackout:
		draw_rect(left_wing, Blackout.BLACK)
		draw_rect(right_wing, Blackout.BLACK)
		draw_rect(Rect2(roundf(center.x - 1.0), roundf(center.y - 3.0), 2.0, 6.0), Blackout.BLACK)
		return
	draw_rect(left_wing, WING_COLOR)
	draw_rect(right_wing, WING_COLOR)
	draw_rect(Rect2(left_wing.position + Vector2(0.0, 0.0), Vector2(3.0, 1.0)), WING_EDGE)
	draw_rect(Rect2(right_wing.position, Vector2(3.0, 1.0)), WING_EDGE)
	# Cuerpo blanquecino con una chispa verdosa en la cola.
	draw_rect(Rect2(roundf(center.x - 1.0), roundf(center.y - 2.0), 2.0, 4.0), BODY_COLOR)
	draw_rect(Rect2(roundf(center.x - 1.0), roundf(center.y + 2.0), 2.0, 1.0), BODY_WARM)
	draw_rect(Rect2(roundf(center.x - 1.0), roundf(center.y - 3.0), 2.0, 1.0), Color(0.74, 0.84, 0.95, 0.85))
