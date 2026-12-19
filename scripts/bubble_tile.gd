extends Area2D
## Burbuja `O`: tile traspasable que hace saltar al sapo automáticamente.
## Si cae sobre ella desde arriba, rebota con la potencia de un salto normal;
## si llega desde abajo, el impulso es mayor. Sólo visual y física para el
## sapo: no bloquea ni afecta a enemigos. Permanece fija en su tile (Area2D
## sin gravedad); su animación es sólo visual.

const TILE := 24.0
const BOUNCE_FROM_ABOVE := 400.0
const BOUNCE_FROM_BELOW := 560.0

# Animación idle: ligero vaivén de giro y respiración de escala alrededor
# del centro del tile, sin desplazar la burbuja.
const IDLE_ROTATION_AMPLITUDE := 0.12
const IDLE_ROTATION_SPEED := 1.8
const IDLE_SCALE_AMPLITUDE := 0.04
const IDLE_SCALE_SPEED := 2.6

# Reacción al rebote: se encoge, se expande con rebote y vuelve a su tamaño.
const BOUNCE_DURATION := 0.36
const BOUNCE_SHRINK_TIME := 0.09
const BOUNCE_EXPAND_TIME := 0.16
const BOUNCE_SHRINK_SCALE := 0.72
const BOUNCE_EXPAND_SCALE := 1.28

var _time := 0.0
var _bounce_time := -1.0


func _ready() -> void:
	add_to_group("bubbles")
	collision_layer = 0
	collision_mask = 4
	monitoring = true
	monitorable = false
	z_index = 2
	var collision := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(20.0, 20.0)
	collision.shape = box
	collision.position = Vector2(TILE * 0.5, TILE * 0.5)
	add_child(collision)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	if _bounce_time >= 0.0:
		_bounce_time += delta
		if _bounce_time >= BOUNCE_DURATION:
			_bounce_time = -1.0
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body == null or not body.is_in_group("player"):
		return
	var character := body as CharacterBody2D
	if character == null:
		return
	# Rebote visual de la burbuja al ser pisada/tocada.
	_bounce_time = 0.0
	var rising: bool = character.velocity.y < -1.0
	character.bounce_from_bubble(rising)


## Giro actual de la burbuja (radianes): vaivén suave alrededor de 0.
func visual_rotation() -> float:
	return sin(_time * IDLE_ROTATION_SPEED) * IDLE_ROTATION_AMPLITUDE


## Multiplicador de escala de la reacción al rebote (1.0 cuando está en reposo).
func bounce_scale() -> float:
	if _bounce_time < 0.0:
		return 1.0
	if _bounce_time < BOUNCE_SHRINK_TIME:
		var shrink_t := smoothstep(0.0, 1.0, _bounce_time / BOUNCE_SHRINK_TIME)
		return lerpf(1.0, BOUNCE_SHRINK_SCALE, shrink_t)
	if _bounce_time < BOUNCE_SHRINK_TIME + BOUNCE_EXPAND_TIME:
		var expand_t := smoothstep(0.0, 1.0, (_bounce_time - BOUNCE_SHRINK_TIME) / BOUNCE_EXPAND_TIME)
		return lerpf(BOUNCE_SHRINK_SCALE, BOUNCE_EXPAND_SCALE, expand_t)
	var settle_time := BOUNCE_DURATION - BOUNCE_SHRINK_TIME - BOUNCE_EXPAND_TIME
	var settle_t := smoothstep(0.0, 1.0, (_bounce_time - BOUNCE_SHRINK_TIME - BOUNCE_EXPAND_TIME) / settle_time)
	return lerpf(BOUNCE_EXPAND_SCALE, 1.0, settle_t)


## Escala visual completa: respiración idle multiplicada por el rebote.
func visual_scale() -> float:
	var idle := 1.0 + sin(_time * IDLE_SCALE_SPEED) * IDLE_SCALE_AMPLITUDE
	return idle * bounce_scale()


func _draw() -> void:
	var center := Vector2(TILE * 0.5, TILE * 0.5)
	const RADIUS := 9.0
	# La burbuja no se mueve de su tile; giro y escala son sólo del dibujo.
	draw_set_transform(center, visual_rotation(), Vector2.ONE * visual_scale())
	# Interior translúcido y borde blancoazulado: se ve el resto del nivel a través.
	draw_circle(Vector2.ZERO, RADIUS, Color(0.48, 0.82, 1.0, 0.16))
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 24, Color(0.90, 0.97, 1.0, 0.88), 2.0)
	# Brillos interiores para dar sensación de pompa.
	draw_arc(Vector2.ZERO, RADIUS - 2.5, -2.5, -1.35, 8, Color(1.0, 1.0, 1.0, 0.72), 1.5)
	draw_circle(Vector2(-3.5, -3.5), 1.5, Color(1.0, 1.0, 1.0, 0.72))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
