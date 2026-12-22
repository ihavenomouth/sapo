extends CharacterBody2D
## Sapo de 24x24 px. El origen del nodo es la esquina superior izquierda
## de su caja de colisión, para alinear los saltos con la rejilla de tiles.

signal died

const Icons := preload("res://scripts/icons.gd")
const FrogArt := preload("res://scripts/frog_art.gd")
const ScreenShake := preload("res://scripts/screen_shake.gd")
const DustPuff := preload("res://scripts/dust_puff.gd")
const Blackout := preload("res://scripts/blackout_style.gd")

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
const IDLE_BOB_INTERVAL := 2.0
const IDLE_BOB_DURATION := 0.35
const IDLE_BLINK_INTERVAL := 10.0
const IDLE_BLINK_DURATION := 0.18
const IDLE_PUFF_INTERVAL := 4.0
const IDLE_PUFF_DURATION := 0.9
# Feedback visual de salto/aterrizaje y hachazo (sólo dibujo; la caja de
# colisión 16x18 no cambia).
const JUMP_STRETCH_TIME := 0.16
const JUMP_STRETCH := Vector2(0.8, 1.25)
const LAND_SQUASH_TIME := 0.14
const LAND_SQUASH := Vector2(1.25, 0.75)
const HEAVY_LAND_MIN_SPEED := 500.0
const HEAVY_LAND_SQUASH_TIME := 0.18
const HEAVY_LAND_SQUASH := Vector2(1.2, 0.8)
const HEAVY_LAND_FREEZE_TIME := 0.08
const AXE_SMEAR_TIME := 0.05
const AXE_SMEAR_STRETCH := 0.45
const RECOIL_SPEED := 140.0
const RECOIL_TIME := 0.10
# Burbuja `O`: rebote automático al caer encima o al llegar desde abajo.
const BUBBLE_BOUNCE_ABOVE := 400.0
const BUBBLE_BOUNCE_BELOW := 560.0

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
var _idle_puff_clock: float = 0.0
var _jump_stretch_timer: float = 0.0
var _land_squash_timer: float = 0.0
var _land_squash_total: float = 0.0
var _land_squash_scale := Vector2.ONE
var _freeze_timer: float = 0.0
var _max_fall_speed: float = 0.0
var _recoil_timer: float = 0.0
var _recoil_direction: int = 0
## Impulso vertical de la primera burbuja tocada en el frame de física; las
## demás burbujas del mismo frame no lo suman. Se aplica en el siguiente
## _physics_process.
var _bubble_impulse_pending: float = 0.0
## Última dirección de movimiento pedida por el jugador (-1, 0, 1), para
## detectar arranques, frenazos y cambios bruscos de dirección y soltar polvo.
var _last_input_dir: int = 0
var _death_velocity_y: float = 0.0
var _death_time: float = 0.0
var _death_emitted: bool = false
## En mapas "_dark" el sapo es negro salvo los ojos.
var blackout: bool = false
## En salas oscuras normales usa una paleta más clara; el velo oscuro además
## abre un hueco de luz suave a su alrededor para que se vea y aclare el fondo.
var _dark_room: bool = false


func _ready() -> void:
	add_to_group("player")
	z_index = 10
	# Capa 1: sólidos. Capa 2: plataformas atravesables.
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)
	# El salto es siempre fijo (400 px/s): al saltar desde una roca que rebota
	# o una plataforma móvil no se hereda su velocidad vertical, que disparaba
	# el salto a casi el doble cuando la roca subía.
	platform_on_leave = CharacterBody2D.PLATFORM_ON_LEAVE_DO_NOTHING


## Activa la paleta clara del sapo en salas oscuras normales. En salas
## iluminadas y en mapas "_dark" no cambia nada (en estos últimos manda el
## estilo de silueta negra).
func set_dark_room(dark: bool) -> void:
	_dark_room = dark and not blackout
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not alive:
		_update_death(delta)
		return

	_apply_pending_bubble_impulse()
	_idle_bob_clock = fmod(_idle_bob_clock + delta, IDLE_BOB_INTERVAL)
	_idle_blink_clock = fmod(_idle_blink_clock + delta, IDLE_BLINK_INTERVAL)
	_idle_puff_clock = fmod(_idle_puff_clock + delta, IDLE_PUFF_INTERVAL)
	_attack_timer = maxf(_attack_timer - delta, 0.0)
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	_jump_stretch_timer = maxf(_jump_stretch_timer - delta, 0.0)
	_land_squash_timer = maxf(_land_squash_timer - delta, 0.0)
	_recoil_timer = maxf(_recoil_timer - delta, 0.0)

	# Congelado unos frames tras un aterrizaje fuerte: no acepta controles.
	if _freeze_timer > 0.0:
		_freeze_timer = maxf(_freeze_timer - delta, 0.0)
		velocity = Vector2.ZERO
		move_and_slide()
		queue_redraw()
		return

	var was_on_floor := is_on_floor()
	var previous_dir := _last_input_dir
	var left_floor_now := false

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
			left_floor_now = true
		else:
			velocity.y = JUMP_VELOCITY
			_jump_buffer = 0.0
			_coyote = 0.0
			_jump_stretch_timer = JUMP_STRETCH_TIME
			left_floor_now = true
			GameState.play_sfx("jump")
			_spawn_dust(0.0, false)

	# Polvo al arrancar a correr, frenar en seco o cambiar de dirección de
	# golpe sobre el suelo. Salir de él (saltar o dejarse caer) no lo dispara.
	var move_dir := int(signf(direction))
	if was_on_floor and not left_floor_now:
		if previous_dir == 0 and move_dir != 0:
			_spawn_dust(-float(move_dir), false)
		elif previous_dir != 0 and move_dir == 0:
			_spawn_dust(float(previous_dir), false)
		elif previous_dir != 0 and move_dir != 0 and previous_dir != move_dir:
			_spawn_dust(float(previous_dir), false)
	_last_input_dir = move_dir

	if not is_on_floor():
		velocity.y += GRAVITY * delta

	if _recoil_timer > 0.0:
		velocity.x += float(_recoil_direction) * RECOIL_SPEED * (_recoil_timer / RECOIL_TIME)

	if Input.is_action_just_pressed("attack") and _attack_cooldown <= 0.0:
		_attack()

	if not is_on_floor() and velocity.y > 0.0:
		_max_fall_speed = maxf(_max_fall_speed, velocity.y)

	move_and_slide()

	# Aterrizaje: aplastamiento breve o, si la caída ha sido desde bastante
	# altura, aplastamiento mayor + congelación de unos frames + sacudida.
	if not was_on_floor and is_on_floor():
		_on_landed()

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


func _on_landed() -> void:
	var heavy := _max_fall_speed >= HEAVY_LAND_MIN_SPEED
	_max_fall_speed = 0.0
	_jump_stretch_timer = 0.0
	_spawn_dust(0.0, heavy)
	if heavy:
		_land_squash_scale = HEAVY_LAND_SQUASH
		_land_squash_total = HEAVY_LAND_SQUASH_TIME
		_land_squash_timer = _land_squash_total
		_freeze_timer = HEAVY_LAND_FREEZE_TIME
		velocity = Vector2.ZERO
		GameState.shake(ScreenShake.HEAVY_LAND_STRENGTH)
	else:
		_land_squash_scale = LAND_SQUASH
		_land_squash_total = LAND_SQUASH_TIME
		_land_squash_timer = _land_squash_total


func _spawn_dust(bias_x: float, heavy: bool = false) -> void:
	if get_parent() == null:
		return
	var dust: Node2D = DustPuff.new()
	dust.bias_x = bias_x
	dust.heavy = heavy
	dust.blackout = blackout
	dust.position = position + Vector2(12.0, 23.0)
	get_parent().add_child(dust)


func bounce_from_bubble(from_below: bool) -> void:
	if not alive or not active:
		return
	# Desde arriba impulsa como un salto normal; desde abajo, con más fuerza.
	# Si en el mismo frame se tocan varias burbujas, sólo cuenta una (la de
	# mayor impulso): no se acumulan. Así caer sobre dos burbujas contiguas
	# salta igual que caer sobre una.
	var impulse := BUBBLE_BOUNCE_BELOW if from_below else BUBBLE_BOUNCE_ABOVE
	_bubble_impulse_pending = maxf(_bubble_impulse_pending, impulse)


func _apply_pending_bubble_impulse() -> void:
	if is_zero_approx(_bubble_impulse_pending):
		return
	var total := _bubble_impulse_pending
	_bubble_impulse_pending = 0.0
	velocity.y = -total
	_jump_stretch_timer = JUMP_STRETCH_TIME
	_jump_buffer = 0.0
	_coyote = 0.0
	_max_fall_speed = 0.0
	_spawn_dust(0.0, false)
	GameState.play_sfx("jump")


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

	var hit_connected := false
	var struck: Array = []
	var hits := get_world_2d().direct_space_state.intersect_shape(query, 8)
	for hit in hits:
		var collider: Object = hit.get("collider")
		if collider == null:
			continue
		if collider.has_method("cut"):
			collider.cut()
			struck.append(collider)
			hit_connected = true
		elif collider.has_method("hit_axe"):
			collider.hit_axe(facing)
			struck.append(collider)
			hit_connected = true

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
		if enemy != null and enemy.has_method("hit_axe") and not struck.has(enemy):
			enemy.hit_axe(facing)
			hit_connected = true

	if hit_connected:
		# Retroceso del sapo en sentido contrario al golpe (unos pocos px).
		_recoil_timer = RECOIL_TIME
		_recoil_direction = -facing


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
	_bubble_impulse_pending = 0.0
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


func _idle_puff() -> int:
	if not _is_idle():
		return 0
	var phase_from_start := _idle_puff_clock - (IDLE_PUFF_INTERVAL - IDLE_PUFF_DURATION)
	if phase_from_start < 0.0:
		return 0
	var t := phase_from_start / IDLE_PUFF_DURATION
	if t < 0.25:
		return 1
	if t < 0.7:
		return 2
	if t < 0.9:
		return 1
	return 0


func _visual_scale() -> Vector2:
	if not alive:
		return Vector2.ONE
	if _land_squash_timer > 0.0 and _land_squash_total > 0.0:
		var t := clampf(_land_squash_timer / _land_squash_total, 0.0, 1.0)
		return Vector2.ONE.lerp(_land_squash_scale, t)
	if _jump_stretch_timer > 0.0:
		var t := clampf(_jump_stretch_timer / JUMP_STRETCH_TIME, 0.0, 1.0)
		return Vector2.ONE.lerp(JUMP_STRETCH, t)
	return Vector2.ONE


func _axe_smear_scale() -> float:
	if _attack_timer <= 0.0:
		return 1.0
	var elapsed := ATTACK_VISUAL_TIME - _attack_timer
	if elapsed < 0.0 or elapsed >= AXE_SMEAR_TIME:
		return 1.0
	return 1.0 + AXE_SMEAR_STRETCH * (1.0 - elapsed / AXE_SMEAR_TIME)


func _walk_bob() -> float:
	if is_on_floor() and absf(velocity.x) > 1.0 and alive:
		return absf(sin(_walk_cycle * WALK_BOB_SPEED)) * WALK_BOB_HEIGHT
	return 0.0


func _draw() -> void:
	# Placeholder pixel art del sapo (24x24), sin assets externos.
	# Sombra fija en el suelo; el cuerpo sube y baja con los saltitos.
	if is_on_floor() and alive:
		draw_rect(Rect2(6.0, 23.0, 12.0, 2.0), Color(0.0, 0.0, 0.0, 0.25))
	_draw_art(self, Vector2.ZERO)


## Dibuja el cuerpo y el hacha en coordenadas locales desplazadas por `origin`.
## Se comparte con la silueta azul oscuro que se ve cuando el sapo queda
## detrás de una cascada `a` (allí un shader tiñe todo de azul muy oscuro).
func _draw_art(canvas: CanvasItem, origin: Vector2) -> void:
	var bob := _walk_bob()
	# El estiramiento/aplastamiento se ancla en el centro de los pies (12,24)
	# para que el sapo no flote ni se hunda visualmente al cambiar de escala.
	var body_scale := _visual_scale()
	var body_origin := origin + Vector2(12.0 * (1.0 - body_scale.x), 24.0 * (1.0 - body_scale.y) - bob)
	canvas.draw_set_transform(body_origin, 0.0, body_scale)
	FrogArt.draw_frog(canvas, facing, not alive, _idle_head_drop(), _idle_eyes_closed(), _idle_puff(), blackout, _dark_room)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _attack_timer > 0.0:
		# El mismo hacha del mapa/inventario, girada 45° y blandida delante.
		var swing := _attack_timer / ATTACK_VISUAL_TIME
		var grip := origin + Vector2(30.0 if facing > 0 else -6.0, 13.0 - swing * 3.0 - bob)
		# El filo del icono mira a la izquierda: se espeja para el lado derecho.
		var flip_x := -1.0 if facing > 0 else 1.0
		# Smear frame: los primeros fotogramas el arma se estira unos px.
		var smear := _axe_smear_scale()
		canvas.draw_set_transform(grip, PI * 0.25 * float(facing), Vector2(flip_x * smear, 1.0))
		Icons.draw_axe(canvas, Vector2(-8.0, -10.0), blackout)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Lo llama WaterfallLayer para pintar la silueta del sapo (incluida el hacha
## si está blandida) cuando está detrás de una columna de agua.
func draw_waterfall_silhouette(canvas: CanvasItem, origin: Vector2) -> void:
	_draw_art(canvas, origin)
