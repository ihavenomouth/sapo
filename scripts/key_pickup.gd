extends Area2D
## Llave recogible. Persiste en el inventario global. Cae por gravedad en
## pasos de 6 px, como las rocas, hasta apoyarse en un sólido o plataforma.

const Icons := preload("res://scripts/icons.gd")

const TILE := 24.0
const STEP := 6.0
const SCREEN_HEIGHT := 216.0
const FALL_SHAPE := Vector2(20.0, 20.0)
const SUPPORT_WIDTH := 16.0

var _shape := RectangleShape2D.new()


func _ready() -> void:
	add_to_group("keys")
	if GameState.has_key:
		queue_free()
		return
	body_entered.connect(_on_body_entered)
	_shape.size = FALL_SHAPE


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		GameState.collect_key()
		queue_free()


func _physics_process(_delta: float) -> void:
	if _has_support():
		return
	if _can_fall():
		position.y += STEP
	if position.y > SCREEN_HEIGHT:
		queue_free()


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
