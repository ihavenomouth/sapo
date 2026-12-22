extends Area2D
## Pez `p` al estilo Mario Bros 2: permanece oculto por debajo del mapa y
## salta hacia arriba en su columna con gravedad, frenándose hasta quedar un
## instante suspendido en el punto más alto y cayendo después. La columna del
## `p` marca su carril; por orden en la sala, los peces pares llegan a la
## tercera fila desde abajo y los impares a la cuarta.
## Se puede usar como plataforma one-way encima de su cabeza plana; tocar el
## cuerpo por el lateral (o desde abajo) hace daño al sapo. Se puede matar con
## el hacha; al morir reaparece oculto en su columna y retoma su ciclo. El
## primer pez de la sala salta cada 3 s, el segundo cada 4 s, el tercero cada
## 5 s y a partir de ahí se repite 3, 4, 5...

const Blackout := preload("res://scripts/blackout_style.gd")
const ScreenShake := preload("res://scripts/screen_shake.gd")

const TILE := 24.0
const SCREEN_HEIGHT := 216.0
const REST_Y := SCREEN_HEIGHT
const GRAVITY := 520.0
## Pequeña pausa en el vértice para el efecto "Looney Tunes".
const APEX_HOLD_TIME := 0.18
const JUMP_PERIODS := [3.0, 4.0, 5.0]
## Caja de daño pequeña sobre la franja azul oscuro de la cola, lejos de la
## cabeza plana: sólo se hiere al sapo si entra por un lateral.
const HITBOX_SIZE := Vector2(6.0, 4.0)
const HITBOX_POSITION := Vector2(TILE * 0.5, TILE * 0.5 + 7.0)
## Altura máxima: fila 3 desde abajo (y=144) para pares y fila 4 (y=120) para
## impares, contando la fila inferior de la pantalla como primera.
const EVEN_APEX_ROW_FROM_BOTTOM := 3
const ODD_APEX_ROW_FROM_BOTTOM := 4

const BODY_COLOR := Color("#3f8fd8")
const BODY_LIGHT := Color("#8fd0f5")
const BODY_DARK := Color("#23558f")
const FIN_COLOR := Color("#e8a23a")
const FIN_DARK := Color("#b56d20")
const EYE_WHITE := Color.WHITE
const PUPIL_COLOR := Color("#13213a")

const DEATH_DURATION := 0.35
const DEATH_SPIN := PI * 1.5
const DEATH_SHRINK := 0.7
const DEATH_KNOCKBACK_SPEED := 150.0

enum State { WAITING, RISING, APEX, FALLING }

var blackout: bool = false
## Orden del pez en la sala (1, 2, 3...), empieza en 1.
var fish_index: int = 1

var _configured: bool = false
var _home_x: float = 0.0
var _apex_y: float = 0.0
var _period: float = 3.0
var _cooldown: float = 3.0
var _state: int = State.WAITING
var _velocity_y: float = 0.0
var _apex_timer: float = 0.0
var _anim_time: float = 0.0
var _stander: AnimatableBody2D
var _dying: bool = false
var _death_time: float = 0.0
var _death_direction: float = 0.0


## Periodo entre saltos según el orden del pez en la sala: 3, 4, 5, 3...
static func jump_period_for_index(index: int) -> float:
	var safe_index := maxi(1, index) - 1
	return float(JUMP_PERIODS[safe_index % JUMP_PERIODS.size()])


## Altura máxima del salto: los impares llegan a la cuarta fila desde abajo y
## los pares a la tercera.
static func apex_y_for_index(index: int) -> float:
	var rows_from_bottom := ODD_APEX_ROW_FROM_BOTTOM if maxi(1, index) % 2 == 1 else EVEN_APEX_ROW_FROM_BOTTOM
	return SCREEN_HEIGHT - float(rows_from_bottom) * TILE


func configure(col: int, row: int, order: int = 1) -> void:
	fish_index = maxi(1, order)
	_period = jump_period_for_index(fish_index)
	_cooldown = _period
	_apex_y = apex_y_for_index(fish_index)
	_home_x = float(col) * TILE
	position = Vector2(_home_x, REST_Y)
	_state = State.WAITING
	_velocity_y = 0.0
	_apex_timer = 0.0
	_anim_time = 0.0
	_dying = false
	_death_time = 0.0
	_configured = true
	if _stander != null:
		_stander.collision_layer = 0
		sync_stand_platform()


func _ready() -> void:
	add_to_group("fish")
	collision_layer = 8
	collision_mask = 4
	monitoring = true
	monitorable = true
	if not _configured:
		_apex_y = apex_y_for_index(fish_index)
		_period = jump_period_for_index(fish_index)
		_cooldown = _period
		_home_x = position.x
		position = Vector2(_home_x, REST_Y)
		_configured = true
	if get_node_or_null("CollisionShape2D") == null:
		# Caja de daño pequeña sobre la franja azul oscuro de la cola: deja
		# libre la cabeza plana para montarse encima como plataforma móvil.
		var collision := CollisionShape2D.new()
		collision.name = "CollisionShape2D"
		var box := RectangleShape2D.new()
		box.size = HITBOX_SIZE
		collision.shape = box
		collision.position = HITBOX_POSITION
		add_child(collision)
	_stander = get_node_or_null("StandPlatform") as AnimatableBody2D
	if _stander == null:
		_stander = AnimatableBody2D.new()
		_stander.name = "StandPlatform"
		_stander.sync_to_physics = true
		_stander.collision_mask = 0
		var stand_shape := CollisionShape2D.new()
		stand_shape.name = "CollisionShape2D"
		var stand_box := RectangleShape2D.new()
		# Superficie de apoyo: coincide con la cabeza plana (y local 4..10).
		stand_box.size = Vector2(20.0, 6.0)
		stand_shape.shape = stand_box
		stand_shape.position = Vector2(TILE * 0.5, 7.0)
		stand_shape.one_way_collision = true
		_stander.add_child(stand_shape)
		# La plataforma no puede ser hija del Area2D en movimiento: con
		# `sync_to_physics` su transformación local se desincroniza del padre y
		# acaba en otro sitio. Como hermana del pez sigue su misma posición y sí
		# colisiona como plataforma one-way.
		var host := get_parent()
		if host != null:
			host.add_child(_stander)
		else:
			add_child(_stander)
	sync_stand_platform()
	_stander.collision_layer = 0 if _state == State.WAITING else 2
	queue_redraw()


## Mantiene la plataforma one-way exactamente bajo la cabeza del pez. Es
## hermana del pez para que `sync_to_physics` no se desincronice.
func sync_stand_platform() -> void:
	if _stander != null:
		_stander.position = position


func _exit_tree() -> void:
	if _stander != null and is_instance_valid(_stander) and _stander.get_parent() != self:
		_stander.queue_free()


func _set_stand_active(active: bool) -> void:
	if _stander != null:
		_stander.collision_layer = 2 if active else 0


func is_waiting() -> bool:
	return _state == State.WAITING


func is_jumping() -> bool:
	return _state != State.WAITING


func jump_interval() -> float:
	return _period


func _launch() -> void:
	var height := maxf(1.0, REST_Y - _apex_y)
	_state = State.RISING
	_velocity_y = -sqrt(2.0 * GRAVITY * height)
	_cooldown = _period
	position.y = REST_Y
	_set_stand_active(true)


func _physics_process(delta: float) -> void:
	if _dying:
		_update_death(delta)
		queue_redraw()
		return

	_anim_time += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	match _state:
		State.WAITING:
			position.y = REST_Y
			if _cooldown <= 0.0:
				_launch()
		State.RISING:
			_velocity_y += GRAVITY * delta
			position.y += _velocity_y * delta
			if _velocity_y >= 0.0 or position.y <= _apex_y:
				position.y = _apex_y
				_velocity_y = 0.0
				_state = State.APEX
				_apex_timer = APEX_HOLD_TIME
		State.APEX:
			position.y = _apex_y
			_apex_timer -= delta
			if _apex_timer <= 0.0:
				_state = State.FALLING
				_velocity_y = 0.0
		State.FALLING:
			_velocity_y += GRAVITY * delta
			position.y += _velocity_y * delta
			if position.y >= REST_Y:
				position.y = REST_Y
				_velocity_y = 0.0
				_state = State.WAITING
				_set_stand_active(false)
	sync_stand_platform()
	_check_player_contact()
	queue_redraw()


func _check_player_contact() -> void:
	for body in get_overlapping_bodies():
		if body != null and body.is_in_group("player") and body.has_method("die") and _is_lateral_hit(body):
			body.die()
			return


## Sólo cuenta como golpe si el sapo entra por un lateral. Si está centrado
## encima (montado) o justo debajo, aunque roce la caja, no recibe daño.
func _is_lateral_hit(body: Node2D) -> bool:
	var fish_rect := Rect2(global_position + HITBOX_POSITION - HITBOX_SIZE * 0.5, HITBOX_SIZE)
	var shape_node := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null or not (shape_node.shape is RectangleShape2D):
		return true
	var body_size: Vector2 = (shape_node.shape as RectangleShape2D).size
	var body_rect := Rect2(shape_node.global_position - body_size * 0.5, body_size)
	var overlap := fish_rect.intersection(body_rect)
	if overlap.size.x <= 0.0 or overlap.size.y <= 0.0:
		return false
	# Si el sapo cubre toda la anchura de la caja está alineado en vertical
	# (encima o debajo), no es un impacto lateral.
	return overlap.size.x < HITBOX_SIZE.x - 0.5


func hit_axe(direction: int) -> void:
	if _dying:
		return
	_dying = true
	_death_time = 0.0
	_death_direction = -float(direction)
	_set_stand_active(false)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	GameState.play_sfx("hit")
	GameState.shake(ScreenShake.ENEMY_DEATH_STRENGTH)
	queue_redraw()


func _update_death(delta: float) -> void:
	_death_time += delta
	var progress := clampf(_death_time / DEATH_DURATION, 0.0, 1.0)
	position.x += _death_direction * DEATH_KNOCKBACK_SPEED * (1.0 - progress) * delta
	if _death_time >= DEATH_DURATION:
		_respawn()


## Tras la animación de muerte vuelve a quedar oculto en su columna, con las
## colisiones restauradas y su mismo orden y periodo de salto.
func _respawn() -> void:
	_dying = false
	_death_time = 0.0
	_death_direction = 0.0
	_state = State.WAITING
	_velocity_y = 0.0
	_apex_timer = 0.0
	_anim_time = 0.0
	_cooldown = _period
	position = Vector2(_home_x, REST_Y)
	collision_layer = 8
	collision_mask = 4
	monitoring = true
	monitorable = true
	_set_stand_active(false)
	sync_stand_platform()
	queue_redraw()


func _draw() -> void:
	_draw_art(self, Vector2.ZERO)


## Balanceo de la cola en píxeles enteros; se acelera un poco en el vértice.
func tail_wag_offset() -> float:
	var speed := 15.0 if _state == State.APEX else 9.0
	var amount := 3.0 if _state == State.APEX else 2.0
	return roundf(sin(_anim_time * speed) * amount)


func _draw_art(canvas: CanvasItem, origin: Vector2) -> void:
	var angle := 0.0
	var scale_value := 1.0
	if _dying:
		var progress := clampf(_death_time / DEATH_DURATION, 0.0, 1.0)
		angle = _death_direction * DEATH_SPIN * progress
		scale_value = 1.0 - DEATH_SHRINK * progress
	canvas.draw_set_transform(origin + Vector2(TILE * 0.5, TILE * 0.5), angle, Vector2.ONE * scale_value)

	var body := BODY_COLOR
	var light := BODY_LIGHT
	var dark := BODY_DARK
	var fin := FIN_COLOR
	var fin_dark := FIN_DARK
	if blackout:
		body = Blackout.BLACK
		light = Blackout.BLACK
		dark = Blackout.BLACK
		fin = Blackout.BLACK
		fin_dark = Blackout.BLACK

	var wag := int(tail_wag_offset())
	var flap := 1 if int(floor(_anim_time * 8.0)) % 2 == 0 else 0

	# Cola bifurcada en la parte inferior, con vaivén horizontal.
	canvas.draw_rect(Rect2(-7.0 + float(wag), 8.0, 5.0, 4.0), fin)
	canvas.draw_rect(Rect2(2.0 + float(wag), 8.0, 5.0, 4.0), fin_dark)
	canvas.draw_rect(Rect2(-3.0, 5.0, 6.0, 4.0), dark)
	# Cuerpo estrechándose hacia la cola.
	canvas.draw_rect(Rect2(-6.0, -1.0, 12.0, 7.0), body)
	canvas.draw_rect(Rect2(-4.0, -1.0, 8.0, 6.0), light)
	# Aletas laterales en diagonal hacia abajo, aleteando 1 px.
	canvas.draw_rect(Rect2(-7.0, 0.0 + float(flap), 3.0, 2.0), fin)
	canvas.draw_rect(Rect2(-9.0, 1.0 + float(flap), 3.0, 2.0), fin)
	canvas.draw_rect(Rect2(-11.0, 2.0 + float(flap), 3.0, 2.0), fin_dark)
	canvas.draw_rect(Rect2(4.0, 0.0 - float(flap), 3.0, 2.0), fin)
	canvas.draw_rect(Rect2(6.0, 1.0 - float(flap), 3.0, 2.0), fin)
	canvas.draw_rect(Rect2(8.0, 2.0 - float(flap), 3.0, 2.0), fin_dark)
	# Cabeza ancha y plana arriba (superficie de apoyo) con brillo superior.
	canvas.draw_rect(Rect2(-10.0, -8.0, 20.0, 8.0), body)
	canvas.draw_rect(Rect2(-9.0, -8.0, 18.0, 2.0), light)
	canvas.draw_rect(Rect2(-10.0, -1.0, 20.0, 2.0), dark)
	# Dos ojos grandes mirando hacia arriba.
	canvas.draw_rect(Rect2(-8.0, -6.0, 5.0, 4.0), EYE_WHITE)
	canvas.draw_rect(Rect2(3.0, -6.0, 5.0, 4.0), EYE_WHITE)
	canvas.draw_rect(Rect2(-6.0, -6.0, 2.0, 2.0), PUPIL_COLOR)
	canvas.draw_rect(Rect2(4.0, -6.0, 2.0, 2.0), PUPIL_COLOR)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_waterfall_silhouette(canvas: CanvasItem, origin: Vector2) -> void:
	_draw_art(canvas, origin)
