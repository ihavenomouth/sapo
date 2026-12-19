extends Area2D
## Murciélago placeholder. Ignora plataformas y mata al tocarlo.

const ScreenShake := preload("res://scripts/screen_shake.gd")

const SCREEN_WIDTH := 384.0
const TILE_SIZE := 24.0
const ACTIVATION_RANGE := 180.0

# Murciélago rojo (B): persigue la x del sapo y oscila al revolotear.
const RED_CHASE_SPEED := 34.0
const RED_CHASE_WOBBLE_SPEED := 2.0
const RED_CHASE_WOBBLE_AMPLITUDE := 6.0
const RED_DESCENT_SPEED := 34.0
const RED_HOVER_Y := 138.0
const RED_BOB_SPEED := 3.2
const RED_BOB_AMPLITUDE := 30.0

# Murciélago morado (b): baja y se balancea alrededor de su columna.
const PURPLE_DESCENT_SPEED := 48.0
const PURPLE_HOVER_Y := 120.0
const PURPLE_SWAY_SPEED := 2.4
const PURPLE_SWAY_AMPLITUDE := 36.0

# Aleteo sutil de las alas (desplazamiento vertical en píxeles enteros).
const WING_FLAP_SPEED := 11.0
const WING_FLAP_AMPLITUDE := 2.0

var variant: int = 0

var _base_position := Vector2.ZERO
var _chase_x := 0.0
var _time := 0.0
var _wing_phase := 0.0
var _active := false


func _ready() -> void:
	add_to_group("bats")
	collision_layer = 8
	collision_mask = 4
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	# Las alas se mueven siempre, también antes de activarse el murciélago.
	_wing_phase += delta
	queue_redraw()
	if not _active:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player != null and absf(player.global_position.x - global_position.x) < ACTIVATION_RANGE:
			_active = true
			_base_position = position
			_chase_x = position.x
		return

	_time += delta
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if variant == 0:
		# Rojizo: persigue lentamente la x del sapo mientras desciende.
		if player != null:
			_chase_x = clampf(
				move_toward(_chase_x, player.global_position.x, RED_CHASE_SPEED * delta),
				0.0,
				SCREEN_WIDTH - TILE_SIZE
			)
		position.x = _chase_x + sin(_time * RED_CHASE_WOBBLE_SPEED) * RED_CHASE_WOBBLE_AMPLITUDE
		var red_hover_y := minf(_base_position.y + _time * RED_DESCENT_SPEED, RED_HOVER_Y)
		position.y = red_hover_y + sin(_time * RED_BOB_SPEED) * RED_BOB_AMPLITUDE
	else:
		# Morado: baja y oscila en horizontal.
		position.y = minf(_base_position.y + _time * PURPLE_DESCENT_SPEED, PURPLE_HOVER_Y)
		position.x = _base_position.x + sin(_time * PURPLE_SWAY_SPEED) * PURPLE_SWAY_AMPLITUDE


func hit_axe(_direction: int) -> void:
	GameState.play_sfx("hit")
	GameState.shake(ScreenShake.ENEMY_DEATH_STRENGTH)
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("die"):
		body.die()


func _draw() -> void:
	var body_color := Color("#b23a48") if variant == 0 else Color("#7b4bb2")
	var dark := Color("#5e1f2a") if variant == 0 else Color("#43276b")
	var wing_tip := Color("#e0606f") if variant == 0 else Color("#a678d8")
	# Aleteo en pasos de 1 px para conservar el pixel art gordo.
	var flap := int(round(sin(_wing_phase * WING_FLAP_SPEED) * WING_FLAP_AMPLITUDE))

	# Alas: bloque exterior que sube y baja, hombro fijo y punta inferior.
	draw_rect(Rect2(1.0, 6.0 + float(flap), 6.0, 4.0), dark)
	draw_rect(Rect2(17.0, 6.0 + float(flap), 6.0, 4.0), dark)
	draw_rect(Rect2(1.0, 7.0 + float(flap), 2.0, 2.0), wing_tip)
	draw_rect(Rect2(21.0, 7.0 + float(flap), 2.0, 2.0), wing_tip)
	draw_rect(Rect2(5.0, 8.0, 4.0, 5.0), dark)
	draw_rect(Rect2(15.0, 8.0, 4.0, 5.0), dark)
	draw_rect(Rect2(2.0, 11.0 + float(flap), 5.0, 3.0), body_color)
	draw_rect(Rect2(17.0, 11.0 + float(flap), 5.0, 3.0), body_color)

	# Cuerpo, orejas, ojos y colmillos.
	draw_rect(Rect2(7.0, 8.0, 10.0, 9.0), body_color)
	draw_rect(Rect2(9.0, 6.0, 2.0, 2.0), body_color)
	draw_rect(Rect2(13.0, 6.0, 2.0, 2.0), body_color)
	draw_rect(Rect2(9.0, 10.0, 2.0, 2.0), Color("#f2c94c"))
	draw_rect(Rect2(13.0, 10.0, 2.0, 2.0), Color("#f2c94c"))
	draw_rect(Rect2(10.0, 15.0, 1.0, 2.0), Color.WHITE)
	draw_rect(Rect2(13.0, 15.0, 1.0, 2.0), Color.WHITE)
