extends Area2D
## Llave recogible. Persiste en el inventario global. Cae por gravedad en
## pasos de 6 px, como las rocas, hasta apoyarse en un sólido o plataforma.

const Icons := preload("res://scripts/icons.gd")
const GlowHalo := preload("res://scripts/glow_halo.gd")

const TILE := 24.0
const STEP := 6.0
const SCREEN_HEIGHT := 216.0
const FALL_SHAPE := Vector2(20.0, 20.0)
const SUPPORT_WIDTH := 16.0
const GLOW_RADIUS := 19.0
const GLOW_COLOR := Color("#ffe08a")
const GLOW_PULSE_SPEED := 2.8
const GLOW_PULSE_AMOUNT := 0.13

## En mapas "_dark" la llave conserva su color (es una de las excepciones).
var blackout: bool = false
## En salas oscuras normales el halo se dibuja por encima del velo (z=55),
## igual que en la burbuja, para que la llave siga brillando.
var dark_room: bool = false
## Identificador "nivel:col,fila" de la celda que originó esta llave, para
## recordar que ya se recogió aunque luego se gaste en una cancela.
var key_id: String = ""
var _shape := RectangleShape2D.new()
## Plataforma móvil que la lleva encima y su última posición conocida.
var _carried_platform: Node2D
var _carry_anchor := Vector2.ZERO


func _ready() -> void:
	add_to_group("keys")
	if GameState.has_key:
		queue_free()
		return
	body_entered.connect(_on_body_entered)
	_shape.size = FALL_SHAPE
	if not blackout:
		_add_glow()


func _add_glow() -> void:
	var glow: Node2D = GlowHalo.new()
	glow.call("configure", GLOW_RADIUS, GLOW_COLOR, GLOW_PULSE_SPEED, GLOW_PULSE_AMOUNT, 0.0, 1.0, dark_room)
	glow.position = Vector2(12.0, 12.0)
	add_child(glow)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		GameState.collect_key(key_id)
		queue_free()


func _physics_process(_delta: float) -> void:
	_follow_moving_platform()
	if _has_support():
		return
	_carried_platform = null
	if _can_fall():
		position.y += STEP
	if position.y > SCREEN_HEIGHT:
		queue_free()


## Si descansa sobre una plataforma móvil, se desplaza con ella en horizontal
## y vertical, igual que el sapo. Se guarda la última posición de la plataforma
## para aplicar sólo su delta y no teletransportar la llave al subirse.
func _follow_moving_platform() -> void:
	var platform := _support_platform()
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


func _support_platform() -> Node2D:
	var query := PhysicsShapeQueryParameters2D.new()
	var support := RectangleShape2D.new()
	support.size = Vector2(SUPPORT_WIDTH, 2.0)
	query.shape = support
	query.transform = Transform2D(0.0, global_position + Vector2(12.0, 25.0))
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.collision_mask = 3
	query.exclude = [get_rid()]
	var hits := get_world_2d().direct_space_state.intersect_shape(query, 4)
	for hit in hits:
		var platform := _moving_platform_of(hit.get("collider"))
		if platform != null:
			return platform
	return null


func _moving_platform_of(candidate: Variant) -> Node2D:
	var node := candidate as Node
	while node != null:
		if node.is_in_group("moving_platforms"):
			return node as Node2D
		node = node.get_parent()
	return null


func _has_support() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var support := RectangleShape2D.new()
	support.size = Vector2(SUPPORT_WIDTH, 2.0)
	query.shape = support
	query.transform = Transform2D(0.0, global_position + Vector2(12.0, 25.0))
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.collision_mask = 3
	query.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _can_fall() -> bool:
	if position.y + STEP < 0.0:
		return false
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _shape
	query.transform = Transform2D(0.0, global_position + Vector2(0.0, STEP) + Vector2(12.0, 12.0))
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.collision_mask = 1
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _draw() -> void:
	Icons.draw_key(self, Vector2(4.0, 4.0))
