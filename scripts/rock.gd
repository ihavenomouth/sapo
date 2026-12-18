extends AnimatableBody2D
## Roca de 1 tile: se empuja en pasos de 6 px y cae cuando pierde el apoyo.

const STEP := 6.0
const PUSH_COOLDOWN := 0.0375

var _push_cooldown: float = 0.0
var _shape := RectangleShape2D.new()


func _ready() -> void:
	add_to_group("rocks")
	# Caja de sondeo algo encogida (22x22): así el roce con el suelo
	# o con un muro no cuenta como choque al dar un paso de 6 px.
	_shape.size = Vector2(22.0, 22.0)


func try_push(direction: int) -> void:
	if _push_cooldown > 0.0:
		return
	# Toda la pila conectada (rocas encima o debajo que se apoyan entre sí)
	# se empuja a la vez: comprobamos que todas puedan moverse y luego las
	# desplazamos juntas. Así la pila nunca se descoloca ni cae sobre el sapo.
	var stack := _connected_stack()
	var offset := Vector2(STEP * direction, 0.0)
	for rock in stack:
		if not rock._can_move(offset):
			return
	for rock in stack:
		rock.position.x += STEP * direction
		rock._push_cooldown = PUSH_COOLDOWN


func _connected_stack() -> Array:
	# Rocas en contacto vertical (apoyadas una sobre otra, aunque estén algo
	# desplazadas en horizontal) conectadas con esta, arriba y abajo.
	var stack: Array = [self]
	var i := 0
	while i < stack.size():
		var current: Node2D = stack[i]
		i += 1
		for other in get_tree().get_nodes_in_group("rocks"):
			if other in stack or not is_instance_valid(other):
				continue
			var dx := absf(other.position.x - current.position.x)
			var dy := absf(other.position.y - current.position.y)
			if absf(dy - 24.0) < 1.0 and dx < 23.5:
				stack.append(other)
	return stack


func _physics_process(delta: float) -> void:
	_push_cooldown = maxf(_push_cooldown - delta, 0.0)

	if _has_support():
		return

	if _can_move(Vector2(0.0, STEP)):
		position.y += STEP
	if position.y > 216.0:
		queue_free()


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
	_draw_band(0, 24, Color("#6a6f80"))
	_draw_band(0, 6, Color("#9299ad"))
	_draw_band(19, 24, Color("#444958"))
	draw_rect(Rect2(7.0, 10.0, 3.0, 6.0), Color("#4f5464"))
	draw_rect(Rect2(14.0, 13.0, 4.0, 3.0), Color("#4f5464"))


func _draw_band(y_from: int, y_to: int, color: Color) -> void:
	for y in range(y_from, y_to):
		match y:
			0, 23:
				draw_rect(Rect2(3.0, float(y), 18.0, 1.0), color)
			1, 22:
				draw_rect(Rect2(1.0, float(y), 22.0, 1.0), color)
			_:
				draw_rect(Rect2(0.0, float(y), 24.0, 1.0), color)
