extends CharacterBody2D
## Sapo de 24x24 px. El origen del nodo es la esquina superior izquierda
## de su caja de colisión, para alinear los saltos con la rejilla de tiles.

signal died

const Icons := preload("res://scripts/icons.gd")
const FrogArt := preload("res://scripts/frog_art.gd")
const ScreenShake := preload("res://scripts/screen_shake.gd")

const SPEED := 160.0
const JUMP_VELOCITY := -400.0
const GRAVITY := 1333.0
const COYOTE_TIME := 0.08
const JUMP_BUFFER_TIME := 0.10
const DROP_TIME := 0.22
const ATTACK_COOLDOWN := 0.25
const ATTACK_VISUAL_TIME := 0.12
const WALK_BOB_SPEED := 14.0
const WALK_BOB_HEIGHT := 5.0
# Caja de colisión del sapo: 16x18 pegada a los pies, con margen para huecos de 1 tile.
const BODY_HALF_WIDTH := 8.0
const BODY_CENTER_Y := 15.0
const ATTACK_SIZE := Vector2(20.0, 18.0)
# Caja algo más generosa sólo para enemigos (28x20 frente a 20x18): algo más
# de alcance y margen vertical para acertar a los murciélagos en vuelo.
const ENEMY_ATTACK_SIZE := Vector2(28.0, 20.0)
# Muerte estilo Mario Bros 2: cara de sorpresa, salto vertical y caída.
const DEATH_JUMP_VELOCITY := -320.0
const DEATH_GRAVITY := 900.0
const DEATH_FALL_LIMIT := 264.0
const DEATH_MAX_TIME := 2.5
# Reposo: la cabeza baja 1 px cada pocos segundos y los ojos se cierran
# brevemente cada 10 s (animación idle, sin afectar a la colisión).
const IDLE_BOB_INTERVAL := 4.0
const IDLE_BOB_DURATION := 0.35
const IDLE_BLINK_INTERVAL := 10.0
const IDLE_BLINK_DURATION := 0.18

var facing: int = 1
var alive: bool = true
var active: bool = true

var _coyote: float = 0.0
var _jump_buffer: float = 0.0
var _drop_timer: float = 0.0
var _attack_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _walk_cycle: float = 0.0
var _idle_bob_clock: float = 0.0
var _idle_blink_clock: float = 0.0
var _death_velocity_y: float = 0.0
var _death_time: float = 0.0
var _death_emitted: bool = false


func _ready() -> void:
	add_to_group("player")
	z_index = 10
	# Capa 1: sólidos. Capa 2: plataformas atravesables.
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)


func _physics_process(delta: float) -> void:
	if not alive:
		_update_death(delta)
		return

	_idle_bob_clock = fmod(_idle_bob_clock + delta, IDLE_BOB_INTERVAL)
	_idle_blink_clock = fmod(_idle_blink_clock + delta, IDLE_BLINK_INTERVAL)
	_attack_timer = maxf(_attack_timer - delta, 0.0)
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)

	if is_on_floor():
		_coyote = COYOTE_TIME
	else:
		_coyote = maxf(_coyote - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer = JUMP_BUFFER_TIME
	else:
		_jump_buffer = maxf(_jump_buffer - delta, 0.0)

	var direction := Input.get_axis("move_left", "move_right")
	if not is_zero_approx(direction):
		facing = 1 if direction > 0.0 else -1
	velocity.x = direction * SPEED

	if _drop_timer > 0.0:
		_drop_timer -= delta
		if _drop_timer <= 0.0:
			set_collision_mask_value(2, true)

	# Salto fijo: no se corta al soltar el botón.
	if _jump_buffer > 0.0 and _coyote > 0.0:
		if Input.is_action_pressed("crouch"):
			_start_drop()
		else:
			velocity.y = JUMP_VELOCITY
			_jump_buffer = 0.0
			_coyote = 0.0
			GameState.play_sfx("jump")

	if not is_on_floor():
		velocity.y += GRAVITY * delta

	if Input.is_action_just_pressed("attack") and _attack_cooldown <= 0.0:
		_attack()

	move_and_slide()

	# Pequeños saltitos al correr por el suelo.
	if is_on_floor() and absf(velocity.x) > 1.0:
		_walk_cycle += delta
	else:
		_walk_cycle = 0.0

	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		var collider: Object = collision.get_collider()
		if collider != null and collider.has_method("try_push"):
			var normal := collision.get_normal()
			if absf(normal.x) > 0.5:
				collider.try_push(-1 if normal.x > 0.0 else 1)

	# Seguridad: si cae fuera de la pantalla, muere.
	if position.y > 216.0 + 48.0:
		die()

	queue_redraw()


func _start_drop() -> void:
	# Abajo + salto: se desactiva temporalmente la capa de plataformas `=`.
	set_collision_mask_value(2, false)
	_drop_timer = DROP_TIME
	position.y += 1.0
	velocity.y = 40.0
	_jump_buffer = 0.0
	_coyote = 0.0


func _attack() -> void:
	if not GameState.has_axe:
		return

	_attack_cooldown = ATTACK_COOLDOWN
	_attack_timer = ATTACK_VISUAL_TIME

	var shape := RectangleShape2D.new()
	shape.size = ATTACK_SIZE

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	# Caja de 1 tile pegada al borde del sapo (sin invadir la columna vecina).
	var attack_x := 12.0 + float(facing) * (BODY_HALF_WIDTH + ATTACK_SIZE.x * 0.5)
	query.transform = Transform2D(0.0, global_position + Vector2(attack_x, BODY_CENTER_Y))
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.collision_mask = 9
	query.exclude = [get_rid()]

	var hits := get_world_2d().direct_space_state.intersect_shape(query, 8)
	for hit in hits:
		var collider: Object = hit.get("collider")
		if collider == null:
			continue
		if collider.has_method("cut"):
			collider.cut()
		elif collider.has_method("hit_axe"):
			collider.hit_axe(facing)

	# Segundo barrido sólo contra enemigos (capa 8): más generoso que el de
	# helechos para que no sea tan difícil acertar a los murciélagos en vuelo.
	var enemy_shape := RectangleShape2D.new()
	enemy_shape.size = ENEMY_ATTACK_SIZE
	var enemy_query := PhysicsShapeQueryParameters2D.new()
	enemy_query.shape = enemy_shape
	var enemy_x := 12.0 + float(facing) * (BODY_HALF_WIDTH + ENEMY_ATTACK_SIZE.x * 0.5)
	enemy_query.transform = Transform2D(0.0, global_position + Vector2(enemy_x, BODY_CENTER_Y))
	enemy_query.collide_with_areas = true
	enemy_query.collide_with_bodies = false
	enemy_query.collision_mask = 8
	enemy_query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(enemy_query, 8):
		var enemy: Object = hit.get("collider")
		if enemy != null and enemy.has_method("hit_axe"):
			enemy.hit_axe(facing)


func set_active(value: bool) -> void:
	active = value
	if not active:
		velocity = Vector2.ZERO


func die() -> void:
	if not alive or not active:
		return
	alive = false
	velocity = Vector2.ZERO
	GameState.play_sfx("death")
	GameState.shake(ScreenShake.PLAYER_DEATH_STRENGTH)
	_death_velocity_y = DEATH_JUMP_VELOCITY
	_death_time = 0.0
	_death_emitted = false
	# Fuera del grupo y sin colisión: ya no activa salidas ni peligros.
	remove_from_group("player")
	collision_layer = 0
	collision_mask = 0
	queue_redraw()


func _update_death(delta: float) -> void:
	_death_time += delta
	_death_velocity_y += DEATH_GRAVITY * delta
	position.y += _death_velocity_y * delta
	queue_redraw()
	if _death_emitted:
		return
	var fell_out := _death_velocity_y > 0.0 and position.y > DEATH_FALL_LIMIT
	if fell_out or _death_time >= DEATH_MAX_TIME:
		_death_emitted = true
		died.emit()


func _is_idle() -> bool:
	return alive and is_on_floor() and absf(velocity.x) < 1.0 and _attack_timer <= 0.0


func _idle_head_drop() -> float:
	if not _is_idle():
		return 0.0
	return 1.0 if _idle_bob_clock >= IDLE_BOB_INTERVAL - IDLE_BOB_DURATION else 0.0


func _idle_eyes_closed() -> bool:
	return alive and _idle_blink_clock >= IDLE_BLINK_INTERVAL - IDLE_BLINK_DURATION


func _draw() -> void:
	# Placeholder pixel art del sapo (24x24), sin assets externos.
	var bob := 0.0
	if is_on_floor() and absf(velocity.x) > 1.0 and alive:
		bob = absf(sin(_walk_cycle * WALK_BOB_SPEED)) * WALK_BOB_HEIGHT

	# Sombra fija en el suelo; el cuerpo sube y baja con los saltitos.
	if is_on_floor() and alive:
		draw_rect(Rect2(6.0, 23.0, 12.0, 2.0), Color(0.0, 0.0, 0.0, 0.25))

	draw_set_transform(Vector2(0.0, -bob), 0.0, Vector2.ONE)
	FrogArt.draw_frog(self, facing, not alive, _idle_head_drop(), _idle_eyes_closed())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _attack_timer > 0.0:
		# El mismo hacha del mapa/inventario, girada 45° y blandida delante.
		var swing := _attack_timer / ATTACK_VISUAL_TIME
		var grip := Vector2(30.0 if facing > 0 else -6.0, 13.0 - swing * 3.0 - bob)
		# El filo del icono mira a la izquierda: se espeja para el lado derecho.
		var flip_x := -1.0 if facing > 0 else 1.0
		draw_set_transform(grip, PI * 0.25 * float(facing), Vector2(flip_x, 1.0))
		Icons.draw_axe(self, Vector2(-8.0, -10.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
