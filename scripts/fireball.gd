extends Area2D
## Bola de fuego disparada por un tótem `<` o `>`. Viaja en línea recta en la
## dirección del tótem, mata al sapo al tocarlo y no puede destruirse con el
## hacha (su capa de colisión es 0, así que el barrido del hacha no la ve).
## Se detiene al chocar con muros, rocas, plataformas, helechos, cancelas,
## tótems o bloques T.

const SPEED := 96.0
const RADIUS := 4.0
const LIFETIME := 8.0
const SCREEN_WIDTH := 384.0
const SCREEN_HEIGHT := 216.0
const DESPAWN_MARGIN := 20.0
const GlowHalo := preload("res://scripts/glow_halo.gd")
## Halo pequeño y cálido (12 px), naranja/amarillo, para marcar el peligro.
const GLOW_RADIUS := 12.0
const GLOW_COLOR := Color("#ffab3a")
const GLOW_PULSE_SPEED := 6.0
const GLOW_PULSE_AMOUNT := 0.16
const GLOW_INTENSITY := 1.0

## +1 viaja a la derecha (`>`), -1 a la izquierda (`<`).
var direction: int = 1
## Índice del tótem que la disparó (1, 2, 3...), útil para las pruebas.
var source_index: int = 1
## Si es true, la bola atraviesa muros, plataformas y cualquier obstáculo:
## sólo detecta al sapo (capa 4). La usan los disparos del caracol final.
var piercing: bool = false
## Se conserva para que el tótem lo asigne en mapas "_dark", pero la bola de
## fuego es una excepción: siempre mantiene su color y su halo para que el
## peligro se vea también en esas salas.
var blackout: bool = false

var _time: float = 0.0
## Velocidad libre (dirección y módulo) para disparos en diagonal o dirigidos.
var _velocity := Vector2.ZERO
var _custom_velocity: bool = false


func configure(dir: int, totem_index: int = 1) -> void:
	direction = 1 if dir >= 0 else -1
	source_index = totem_index
	_velocity = Vector2.ZERO
	_custom_velocity = false
	piercing = false


## Configura una bola que viaja en cualquier dirección `vel` (px/s). Con
## `pierce` a true atraviesa todo salvo al sapo.
func configure_velocity(vel: Vector2, pierce: bool = true, totem_index: int = 0) -> void:
	_velocity = vel
	_custom_velocity = vel.length_squared() > 0.0001
	direction = 1 if vel.x >= 0.0 else -1
	source_index = totem_index
	piercing = pierce
	if is_inside_tree():
		collision_mask = 4 if piercing else (1 | 2 | 4)


func velocity_vector() -> Vector2:
	if _custom_velocity:
		return _velocity
	return Vector2(float(direction) * SPEED, 0.0)


func is_piercing() -> bool:
	return piercing


func _ready() -> void:
	add_to_group("fireballs")
	collision_layer = 0
	# 1 = sólidos, 2 = plataformas, 4 = sapo. No incluye la capa 8 de enemigos.
	collision_mask = 4 if piercing else (1 | 2 | 4)
	monitoring = true
	monitorable = false
	z_index = 3
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	collision.shape = circle
	add_child(collision)
	body_entered.connect(_on_body_entered)
	_add_glow()
	queue_redraw()


func _add_glow() -> void:
	var glow: Node2D = GlowHalo.new()
	glow.call("configure", GLOW_RADIUS, GLOW_COLOR, GLOW_PULSE_SPEED, GLOW_PULSE_AMOUNT, 0.0, GLOW_INTENSITY, true)
	add_child(glow)


func _physics_process(delta: float) -> void:
	_time += delta
	if _custom_velocity:
		position += _velocity * delta
	else:
		position.x += float(direction) * SPEED * delta
	var off_screen := position.x < -DESPAWN_MARGIN or position.x > SCREEN_WIDTH + DESPAWN_MARGIN
	if _custom_velocity:
		off_screen = off_screen or position.y < -DESPAWN_MARGIN or position.y > SCREEN_HEIGHT + DESPAWN_MARGIN
	if _time >= LIFETIME or off_screen:
		queue_free()
		return
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body == null:
		return
	if body.is_in_group("player"):
		if body.has_method("die") and body.get("active") != false:
			body.die()
		queue_free()
		return
	if piercing:
		return
	# Cualquier otro cuerpo (sólido, plataforma, roca, helecho, cancela,
	# tótem o bloque T) detiene la bola de fuego.
	queue_free()


func _draw() -> void:
	_draw_art(self, Vector2.ZERO)


## Dibuja la bola de fuego con su estela en coordenadas desplazadas por
## `origin`. Lo comparte la silueta azul oscuro de cuando queda detrás de una
## cascada `a`.
func _draw_art(canvas: CanvasItem, origin: Vector2) -> void:
	var draw_dir := direction
	var rotated := _custom_velocity and _velocity.length_squared() > 0.0001
	if rotated:
		# El arte base mira a la derecha: se gira para alinear la estela con
		# la velocidad real del disparo.
		canvas.draw_set_transform(origin, _velocity.angle(), Vector2.ONE)
		origin = Vector2.ZERO
		draw_dir = 1
	var back := -float(draw_dir)
	# Estela de chispas que queda atrás.
	for i in range(3):
		var phase := fmod(_time * 7.0 + float(i) * 0.37, 1.0)
		var tx := roundf(back * (5.0 + float(i) * 5.0 + phase * 5.0))
		var ty := roundf(sin(_time * 13.0 + float(i) * 2.3) * 3.0)
		var alpha := 1.0 - phase
		canvas.draw_rect(Rect2(origin + Vector2(tx - 1.0, ty - 1.0), Vector2(2.0, 2.0)), Color(1.0, 0.55, 0.18, alpha))

	# Halo exterior rojo anaranjado.
	canvas.draw_rect(Rect2(origin + Vector2(-4.0, -4.0), Vector2(8.0, 8.0)), Color("#d9432a"))
	canvas.draw_rect(Rect2(origin + Vector2(-5.0, -2.0), Vector2(10.0, 4.0)), Color("#d9432a"))
	canvas.draw_rect(Rect2(origin + Vector2(-2.0, -5.0), Vector2(4.0, 10.0)), Color("#d9432a"))
	# Cuerpo naranja.
	canvas.draw_rect(Rect2(origin + Vector2(-3.0, -3.0), Vector2(6.0, 6.0)), Color("#f27a2a"))
	canvas.draw_rect(Rect2(origin + Vector2(-4.0, -1.0), Vector2(8.0, 2.0)), Color("#f27a2a"))
	canvas.draw_rect(Rect2(origin + Vector2(-1.0, -4.0), Vector2(2.0, 8.0)), Color("#f27a2a"))
	# Núcleo amarillo parpadeante.
	canvas.draw_rect(Rect2(origin + Vector2(-2.0, -2.0), Vector2(4.0, 4.0)), Color("#ffd84a"))
	if sin(_time * 22.0) > 0.0:
		canvas.draw_rect(Rect2(origin + Vector2(-1.0, -3.0), Vector2(2.0, 2.0)), Color("#ffd84a"))
	canvas.draw_rect(Rect2(origin + Vector2(-1.0, -1.0), Vector2(2.0, 2.0)), Color("#fff6b8"))
	if rotated:
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Lo llama WaterfallLayer para pintar la silueta de la bola de fuego cuando
## está detrás de una columna de agua. `origin` es el centro de la bola.
func draw_waterfall_silhouette(canvas: CanvasItem, origin: Vector2) -> void:
	_draw_art(canvas, origin)
