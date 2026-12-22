extends AnimatableBody2D
## Roca de 1 tile: se empuja en pasos de 6 px y cae cuando pierde el apoyo.

const STEP := 6.0
const PUSH_COOLDOWN := 0.0375
## Al golpearla con el hacha, la roca se desplaza 8 px en el sentido del golpe.
const AXE_HIT_MOVE := 8.0
## Tolerancia para considerar que dos rocas están fusionadas en la misma columna.
const ALIGN_TOLERANCE := 0.5
## Rebote de la roca al caer sobre una burbuja `O`: mismo arco gravitatorio
## que el sapo, pero algo más potente para que pueda alcanzar repisas de 3 tiles.
const BUBBLE_BOUNCE_SPEED := 480.0
const BOUNCE_GRAVITY := 1333.0

## Variante visual: 0 = impar (paleta original), 1 = par (piedra algo más
## cálida y con una grieta diagonal). Sólo cambia el dibujo, no la colisión.
var variant: int = 0
## En mapas "_dark" la roca se dibuja como silueta negra.
var blackout: bool = false

const Blackout := preload("res://scripts/blackout_style.gd")
const BASE_COLOR := Color("#6a6f80")
const TOP_COLOR := Color("#9299ad")
const SHADOW_COLOR := Color("#444958")
const MARK_COLOR := Color("#4f5464")
const EVEN_BASE_COLOR := Color("#74717f")
const EVEN_TOP_COLOR := Color("#a29dac")
const EVEN_SHADOW_COLOR := Color("#4b4756")
const EVEN_MARK_COLOR := Color("#57515f")
const EVEN_CRACK_COLOR := Color("#3c3846")

var _push_cooldown: float = 0.0
var _shape := RectangleShape2D.new()
## Plataforma móvil que arrastra la roca (directamente o bajo una pila) y su
## última posición conocida.
var _carried_platform: Node2D
var _carry_anchor := Vector2.ZERO
## Estado del rebote en burbuja: velocidad vertical (px/s), resto de paso
## acumulado para avanzar en tramos de 6 px y si está rebotando.
var _bouncing: bool = false
var _bounce_velocity_y: float = 0.0
var _bounce_step_debt: float = 0.0


func _ready() -> void:
	add_to_group("rocks")
	# Caja de sondeo algo encogida (22x22): así el roce con el suelo
	# o con un muro no cuenta como choque al dar un paso de 6 px.
	_shape.size = Vector2(22.0, 22.0)


func try_push(direction: int) -> void:
	if _push_cooldown > 0.0:
		return
	# Se reúne la pila conectada: las rocas que se apoyan encima (aunque estén
	# algo desplazadas) y las fusionadas de la misma columna. Se comprueba que
	# todas puedan moverse y luego se desplazan juntas, para que la pila no se
	# descoloque ni caiga sobre el sapo.
	var stack := _connected_stack()
	var offset := Vector2(STEP * direction, 0.0)
	for rock in stack:
		if not rock._can_move(offset):
			return
	for rock in stack:
		rock.position.x += STEP * direction
		rock._push_cooldown = PUSH_COOLDOWN


func hit_axe(direction: int) -> void:
	# El hachazo mueve 8 px sólo a esta roca, aunque tenga otras encima o
	# debajo: así se pueden romper columnas y abrir huecos en una pila.
	if direction == 0:
		return
	var offset := Vector2(AXE_HIT_MOVE * signf(float(direction)), 0.0)
	if _can_move(offset):
		position.x += offset.x
	GameState.play_sfx("hit")


func _connected_stack() -> Array:
	# Rocas que se mueven con esta al empujarla:
	# - Las que se apoyan encima, aunque estén algo desplazadas: si esta roca
	#   se aparta, caerían; se llevan con ella.
	# - Las de debajo sólo si están fusionadas, es decir, en la misma columna.
	#   Si la de arriba está desplazada respecto a la de abajo, al empujar la
	#   de arriba sólo se mueve ella (y lo que tenga encima), nunca la de abajo.
	var stack: Array = [self]
	var i := 0
	while i < stack.size():
		var current: Node2D = stack[i]
		i += 1
		for other_node in get_tree().get_nodes_in_group("rocks"):
			var other := other_node as Node2D
			if other == null or other in stack or not is_instance_valid(other):
				continue
			var dx: float = other.position.x - current.position.x
			var dy: float = other.position.y - current.position.y
			var resting_above := absf(dy + 24.0) < 1.0 and absf(dx) < 23.5
			var fused_below := absf(dy - 24.0) < 1.0 and absf(dx) < ALIGN_TOLERANCE
			if resting_above or fused_below:
				stack.append(other)
	return stack


func _physics_process(delta: float) -> void:
	_push_cooldown = maxf(_push_cooldown - delta, 0.0)
	_follow_moving_platform()

	if _bouncing:
		_update_bounce(delta)
		return

	if _has_support():
		return

	# Si el siguiente paso de caída entra en una burbuja, rebota antes de
	# atravesarla. Sólo si hay hueco encima; si está encajonada, se deja caer.
	var below_bubble := _bubble_for_step(Vector2(0.0, STEP))
	if below_bubble != null and _can_move(Vector2(0.0, -STEP)):
		_start_bubble_bounce(below_bubble)
		return

	if _can_move(Vector2(0.0, STEP)):
		position.y += STEP
	if position.y > 216.0:
		queue_free()


## Si apoya sobre una plataforma móvil (o sobre otra roca que a su vez apoya
## en ella) se mueve con la plataforma en cada frame, en vez de quedarse atrás.
func _follow_moving_platform() -> void:
	var platform := carrying_platform()
	if platform == null:
		_carried_platform = null
		return
	if platform != _carried_platform:
		_carried_platform = platform
		_carry_anchor = platform.global_position
		return
	if is_instance_valid(_carried_platform):
		position += platform.global_position - _carry_anchor
		_carry_anchor = platform.global_position


## Plataforma móvil bajo esta roca siguiendo la pila de rocas si hace falta.
func carrying_platform() -> Node2D:
	var support := _support_body()
	if support == null:
		return null
	if support.is_in_group("moving_platforms"):
		return support as Node2D
	if support.is_in_group("rocks") and support.has_method("carrying_platform"):
		return support.call("carrying_platform") as Node2D
	return null


func _support_body() -> Node2D:
	var query := PhysicsShapeQueryParameters2D.new()
	var support := RectangleShape2D.new()
	support.size = Vector2(22.0, 1.0)
	query.shape = support
	query.transform = Transform2D(0.0, global_position + Vector2(12.0, 25.0))
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.collision_mask = 3
	query.exclude = [get_rid()]
	var hits := get_world_2d().direct_space_state.intersect_shape(query, 4)
	for hit in hits:
		var body := hit.get("collider") as Node2D
		if body != null:
			return body
	return null


## True si la roca está en pleno rebote sobre una burbuja.
func is_bouncing() -> bool:
	return _bouncing


func _start_bubble_bounce(bubble: Node2D) -> void:
	_bouncing = true
	_bounce_velocity_y = -BUBBLE_BOUNCE_SPEED
	_bounce_step_debt = 0.0
	if bubble != null and bubble.has_method("play_bounce"):
		bubble.call("play_bounce")


func _update_bounce(delta: float) -> void:
	_bounce_velocity_y += BOUNCE_GRAVITY * delta
	_bounce_step_debt += _bounce_velocity_y * delta
	# Se avanza en tramos de 6 px (igual que la caída normal) para conservar
	# la alineación de la rejilla y de las pilas de rocas.
	var guard := 0
	while absf(_bounce_step_debt) >= STEP and guard < 8:
		guard += 1
		var dir := 1.0 if _bounce_step_debt > 0.0 else -1.0
		var offset := Vector2(0.0, STEP * dir)
		if dir > 0.0:
			var bubble := _bubble_for_step(offset)
			if bubble != null:
				_start_bubble_bounce(bubble)
				return
			if not _can_move(offset):
				# Ya apoyada en sólido, plataforma u otra roca: termina el rebote.
				_bouncing = false
				_bounce_velocity_y = 0.0
				_bounce_step_debt = 0.0
				return
			position.y += STEP
			_bounce_step_debt -= STEP
		else:
			if not _can_move(offset):
				# Techo u obstáculo por encima: se corta el ascenso y empieza a caer.
				_bouncing = false
				_bounce_velocity_y = 0.0
				_bounce_step_debt = 0.0
				return
			position.y -= STEP
			_bounce_step_debt += STEP
	if position.y > 216.0:
		queue_free()


## Burbuja cuyo tile ocuparía la roca tras dar el paso indicado (sin contar
## el roce exacto de bordes), o null si no hay ninguna.
func _bubble_for_step(offset: Vector2) -> Node2D:
	var next_pos := position + offset
	var left := next_pos.x
	var right := next_pos.x + 24.0
	var top := next_pos.y
	var bottom := next_pos.y + 24.0
	for bubble_node in get_tree().get_nodes_in_group("bubbles"):
		var bubble := bubble_node as Node2D
		if bubble == null or not is_instance_valid(bubble):
			continue
		# Sólo burbujas de esta misma pantalla.
		if bubble.get_parent() != get_parent():
			continue
		var bx := bubble.position.x
		var by := bubble.position.y
		if left < bx + 24.0 and right > bx and top < by + 24.0 and bottom > by:
			return bubble
	return null


func _has_support() -> bool:
	# Sonda fina justo por debajo del borde inferior de la roca: así apoya en
	# sólidos, plataformas y otras rocas, pero no se queda pegada al revés
	# contra la cara inferior de una plataforma.
	var query := PhysicsShapeQueryParameters2D.new()
	var support := RectangleShape2D.new()
	support.size = Vector2(22.0, 1.0)
	query.shape = support
	query.transform = Transform2D(0.0, global_position + Vector2(12.0, 25.0))
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.collision_mask = 3
	query.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _can_move(offset: Vector2) -> bool:
	if position.x + offset.x < 0.0 or position.x + offset.x > 360.0:
		return false
	if position.y + offset.y < 0.0:
		return false
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _shape
	query.transform = Transform2D(0.0, global_position + offset + Vector2(12.0, 12.0))
	query.collide_with_bodies = true
	query.collide_with_areas = false
	# Sólidos (capa 1) y plataformas (capa 2): una roca no debe atravesar el
	# lateral de una plataforma ni su techo; solo se apoya encima.
	query.collision_mask = 3
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _draw() -> void:
	# Roca minimalista de 24x24 que llena todo el tile (sin margen inferior),
	# con esquinas redondeadas en chaflán de 3 px para que al apoyarse o
	# apilarse no quede hueco negro entre rocas ni contra el suelo.
	var even := variant == 1
	if blackout:
		_draw_band(0, 24, Blackout.BLACK)
		return
	_draw_band(0, 24, EVEN_BASE_COLOR if even else BASE_COLOR)
	_draw_band(0, 6, EVEN_TOP_COLOR if even else TOP_COLOR)
	_draw_band(19, 24, EVEN_SHADOW_COLOR if even else SHADOW_COLOR)
	var mark := EVEN_MARK_COLOR if even else MARK_COLOR
	draw_rect(Rect2(7.0, 10.0, 3.0, 6.0), mark)
	draw_rect(Rect2(14.0, 13.0, 4.0, 3.0), mark)
	if even:
		# Grieta diagonal y pequeña muesca: sólo un detalle para distinguir
		# las rocas pares de las impares sin cambiar su silueta.
		draw_rect(Rect2(4.0, 7.0, 2.0, 2.0), EVEN_CRACK_COLOR)
		draw_rect(Rect2(6.0, 9.0, 2.0, 2.0), EVEN_CRACK_COLOR)
		draw_rect(Rect2(8.0, 11.0, 2.0, 2.0), EVEN_CRACK_COLOR)
		draw_rect(Rect2(10.0, 13.0, 2.0, 2.0), EVEN_CRACK_COLOR)
		draw_rect(Rect2(18.0, 5.0, 2.0, 2.0), EVEN_TOP_COLOR)


## Color de la banda superior de la roca según su variante (para pruebas).
static func top_color_for_variant(rock_variant: int) -> Color:
	return EVEN_TOP_COLOR if rock_variant == 1 else TOP_COLOR


func _draw_band(y_from: int, y_to: int, color: Color) -> void:
	for y in range(y_from, y_to):
		match y:
			0, 23:
				draw_rect(Rect2(3.0, float(y), 18.0, 1.0), color)
			1, 22:
				draw_rect(Rect2(1.0, float(y), 22.0, 1.0), color)
			_:
				draw_rect(Rect2(0.0, float(y), 24.0, 1.0), color)
