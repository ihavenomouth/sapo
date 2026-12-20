extends Area2D
## Burbuja `O`: tile traspasable que hace saltar al sapo automáticamente.
## Si cae sobre ella desde arriba, rebota con la potencia de un salto normal;
## si llega desde abajo, el impulso es mayor. Las rocas también rebotan al
## caer encima (lo gestiona scripts/rock.gd). No bloquea ni afecta a enemigos.
## Permanece fija en su tile (Area2D sin gravedad); su animación es visual.

const TILE := 24.0
const BOUNCE_FROM_ABOVE := 400.0
const BOUNCE_FROM_BELOW := 560.0
const GlowHalo := preload("res://scripts/glow_halo.gd")
const Blackout := preload("res://scripts/blackout_style.gd")
const GLOW_RADIUS := 17.0
const GLOW_COLOR := Color("#9fdcff")
const GLOW_PULSE_SPEED := 2.4
const GLOW_PULSE_AMOUNT := 0.16
## El halo acompaña al rebote de la burbuja con menos amplitud que el dibujo.
const GLOW_BOUNCE_INFLUENCE := 0.65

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

## En mapas "_dark" la burbuja es una silueta negra sin halo de color.
var blackout: bool = false
## En salas oscuras normales el halo se dibuja por encima del velo (z=55),
## igual que el de la bola de fuego, para que no quede apagado.
var dark_room: bool = false
var _time := 0.0
var _bounce_time := -1.0
var _glow: Node2D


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
	if not blackout:
		_add_glow()


func _add_glow() -> void:
	_glow = GlowHalo.new()
	_glow.call("configure", GLOW_RADIUS, GLOW_COLOR, GLOW_PULSE_SPEED, GLOW_PULSE_AMOUNT, 0.0, 1.0, dark_room)
	_glow.position = Vector2(TILE * 0.5, TILE * 0.5)
	add_child(_glow)


func _process(delta: float) -> void:
	_time += delta
	if _bounce_time >= 0.0:
		_bounce_time += delta
		if _bounce_time >= BOUNCE_DURATION:
			_bounce_time = -1.0
	if _glow != null:
		_glow.set("base_scale", lerpf(1.0, visual_scale(), GLOW_BOUNCE_INFLUENCE))
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body == null or not body.is_in_group("player"):
		return
	var character := body as CharacterBody2D
	if character == null:
		return
	# Rebote visual de la burbuja al ser pisada/tocada.
	play_bounce()
	var rising: bool = character.velocity.y < -1.0
	character.bounce_from_bubble(rising)


## Dispara la animación de encogerse/expandirse (también al rebotar rocas).
func play_bounce() -> void:
	_bounce_time = 0.0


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
	if blackout:
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 24, Blackout.BLACK, 2.0)
		draw_arc(Vector2.ZERO, RADIUS - 2.5, -2.5, -1.35, 8, Blackout.BLACK, 1.5)
		draw_circle(Vector2(-3.5, -3.5), 1.5, Blackout.BLACK)
	else:
		# Interior translúcido y borde blancoazulado: se ve el resto del nivel a través.
		draw_circle(Vector2.ZERO, RADIUS, Color(0.48, 0.82, 1.0, 0.16))
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 24, Color(0.90, 0.97, 1.0, 0.88), 2.0)
		# Brillos interiores para dar sensación de pompa.
		draw_arc(Vector2.ZERO, RADIUS - 2.5, -2.5, -1.35, 8, Color(1.0, 1.0, 1.0, 0.72), 1.5)
		draw_circle(Vector2(-3.5, -3.5), 1.5, Color(1.0, 1.0, 1.0, 0.72))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
