extends Area2D
## Caracol final `I`/`C`: ocupa 6 tiles en un bloque de 3x2 (la columna `I`
## de 2 tiles es la cabeza y el bloque 2x2 de `C` es el caparazón, 4 tiles).
## Permanece estático y mira hacia el lado donde estén las `I`: a la
## izquierda si están a la izquierda de las `C`, o a la derecha al revés.
## El carapazón no hace daño por contacto y el hachazo en él suena `craft`;
## la cabeza `I` sí mata al tocarla y es el punto débil, con 5 vidas.
##
## Al recibir un golpe en la cabeza se oculta en el caparazón (que destella en
## blanco), pierde una vida y se vuelve ligeramente más rojizo. Permanece
## oculto 3 s; después salen pinchos del caparazón, reaparece la cabeza
## (con un frame intermedio al entrar y al salir) y dispara un abanico de 3
## bolas (recta y ±15°) y, tras una pausa, una bola dirigida a la posición del
## sapo. Con dos vidas o menos lanza una andanada 3-1-3-1 más rápida. Todos
## sus disparos atraviesan los muros. Al morir suelta una llave para la cancela
## de salida.

const Blackout := preload("res://scripts/blackout_style.gd")
const ScreenShake := preload("res://scripts/screen_shake.gd")
const FIREBALL_SCRIPT := preload("res://scripts/fireball.gd")
const KEY_SCENE := preload("res://scenes/key_pickup.tscn")

const TILE := 24.0
const WIDTH := 72.0
const HEIGHT := 48.0
const HEAD_WIDTH := 24.0
const SHELL_WIDTH := 48.0
const MAX_LIVES := 5
const HIDDEN_DURATION := 3.0
const HIT_FLASH_DURATION := 0.32
const HIT_SHAKE_DURATION := 0.16
## Último tramo de la espera oculta en el que el caparazón vibra en horizontal
## antes de que salgan los pinchos y reaparezca la cabeza.
const SHIVER_DURATION := 0.65
const SHIVER_SPEED := 62.0
const SHIVER_AMPLITUDE := 2.0
const INITIAL_ATTACK_DELAY := 1.0
const ATTACK_INTERVAL := 4.0
## Pausa normal entre el abanico de 3 y la bola dirigida.
const AIMED_DELAY := 1.1
## Con dos vidas o menos: andanada 3-1-3-1 con la pausa rápida original.
const ENRAGED_SHOT_DELAY := 0.55
## La cabeza se dibuja ligeramente solapada con el caparazón para que no se
## vea una rendija entre ambos al estar expuesta.
const HEAD_DRAW_X := SHELL_WIDTH - 6.0
## Frame intermedio de la cabeza al entrar y al salir del caparazón.
const TUCK_DURATION := 0.14
const EMERGE_DURATION := 0.14
const HEAD_TUCK_OFFSET := 6.0
const FAN_SPREAD_DEGREES := 15.0
const FIREBALL_SPEED := 96.0
const MOUTH_OPEN_TIME := 0.24
const DEATH_DURATION := 0.45
const RED_FILTER_STEP := 0.14
const RED_FILTER_COLOR := Color("#e04a3c")
const SPIKE_COLOR := Color("#ffe9bd")
const SPIKE_SHADE := Color("#c99b62")

enum State { EXPOSED, HIDDEN, EMERGING, DEAD }

## Caparazón de 24x24 píxeles lógicos (se dibuja al doble: 48x48 px).
## `#` contorno, `w` espiral clara, `S` brillo cálido, `s` concha base, `d`
## sombra. El dibujo base mira a la derecha (caparazón a la izquierda).
const SHELL_SPRITE := [
	"........................",
	".......##########.......",
	"......##SSdddddd##......",
	"....##SSdddddddddd##....",
	"...##SSdddddddddddd##...",
	"...#SSddddSSSssssddd#...",
	"..#SSdddSSSwwwwsssddd#..",
	".##SSddSSwwwwwwwwssdd##.",
	".#wSdddSSwwwssswwwssdd#.",
	".#wSdddSwwwssssswwwsdd#.",
	".#SSddSSwwsddddsswwddd#.",
	".#wSdddswwwdddddswwwdd#.",
	".#wSdddswwwwwwddsdwwdd#.",
	".#wSSddsswwwwsddddwwdd#.",
	".#wSsdddsssssdddddwwdd#.",
	".#wwssddddssdddddwwwdd#.",
	".##wsssddddddddddwwdd##.",
	"..#wwsssddddddddwwwdd#..",
	"...#wwwssssddddwwwdd#...",
	"...##wwwwwddwwwwwdd##...",
	"....##wwwwwwwwwwdd##....",
	"......##wwwwwddd##......",
	".......##########.......",
	"........................",
]

## Cuello/body que une la parte baja del caparazón con la cabeza (8x5
## bloques lógicos de 2 px, dibujado a partir de x=16, y=19 en la orientación
## base). Evita la rendija que deja la curva inferior de la concha.
const NECK_SPRITE := [
	"....bbbb",
	"...bbbbb",
	"..bbbbbb",
	".bbbbbbb",
	".#######",
]

## Cabeza de 12x24 píxeles lógicos (24x48 px) con los dos pedúnculos y ojos.
const HEAD_SPRITE := [
	"..##....##..",
	".#wk#..#wk#.",
	".#ww#..#ww#.",
	".#ww#..#ww#.",
	"..##....##..",
	"..##....##..",
	"..##....##..",
	"..########..",
	".#BBbbbbbb#.",
	".#BBbbbbbb#.",
	".#Bbbbbbbb#.",
	".#bbbbbbbb#.",
	".#bbbbbbbb#.",
	".#bbbbbbbb#.",
	".#bbbbbbbb#.",
	".#bbbbbbbb#.",
	".#bbbbbbbb#.",
	"..#bbbbbb#..",
	"..#bbbbbb#..",
	"..#Bbbbbb#..",
	"..#Bbbbbb#..",
	"..##bbbb##..",
	"..##dddd##..",
	"...######...",
]

## En mapas "_dark" el caracol se dibuja en silueta negra (ojos blancos).
var blackout: bool = false
## En salas oscuras normales la llave que suelta conserva su halo visible.
var dark_room: bool = false
## +1 mira a la derecha (cabeza en la columna derecha), -1 a la izquierda.
var facing: int = -1
var grid_col: int = 0
var grid_row: int = 0
## Pantalla a la que pertenece, para registrar la llave que suelta.
var level_id: String = ""
var lives: int = MAX_LIVES
var hits_taken: int = 0

var _state: int = State.EXPOSED
var _hide_timer: float = 0.0
var _tuck_timer: float = 0.0
var _emerge_timer: float = 0.0
var _white_flash_timer: float = 0.0
var _shake_timer: float = 0.0
var _dead: bool = false
var _death_timer: float = 0.0
var _spikes_out: bool = false
var _fan_cooldown: float = INITIAL_ATTACK_DELAY
## Disparos pendientes de la andanada actual: [{"kind": "aimed"|"fan", "delay": s}].
var _pending_shots: Array = []
var _pending_timer: float = 0.0
var _mouth_open: float = 0.0
var _anim_time: float = 0.0
var _head_hazard: Area2D
var _spike_hazard: Area2D
var _collision_shape: CollisionShape2D


func configure(col: int, row: int, facing_dir: int = -1, source_level_id: String = "") -> void:
	grid_col = col
	grid_row = row
	facing = -1 if facing_dir < 0 else 1
	level_id = source_level_id
	position = Vector2(float(col) * TILE, float(row) * TILE)
	_reset_state()
	_update_hazard_geometry()
	_update_hitboxes()


func _reset_state() -> void:
	lives = MAX_LIVES
	hits_taken = 0
	_state = State.EXPOSED
	_hide_timer = 0.0
	_tuck_timer = 0.0
	_emerge_timer = 0.0
	_white_flash_timer = 0.0
	_shake_timer = 0.0
	_dead = false
	_death_timer = 0.0
	_spikes_out = false
	_fan_cooldown = INITIAL_ATTACK_DELAY
	_pending_shots.clear()
	_pending_timer = 0.0
	_mouth_open = 0.0
	_anim_time = 0.0


func _ready() -> void:
	add_to_group("snails")
	z_index = 4
	collision_layer = 8
	collision_mask = 0
	monitoring = false
	monitorable = true
	_collision_shape = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if _collision_shape == null:
		_collision_shape = CollisionShape2D.new()
		_collision_shape.name = "CollisionShape2D"
		var box := RectangleShape2D.new()
		box.size = Vector2(WIDTH, HEIGHT)
		_collision_shape.shape = box
		add_child(_collision_shape)
	_build_hazards()
	_update_hazard_geometry()
	_update_hitboxes()
	queue_redraw()


## Zona de contacto letal de la cabeza `I` (activa sólo con la cabeza fuera) y
## zona de los pinchos del caparazón (activa sólo cuando han salido).
func _build_hazards() -> void:
	_head_hazard = Area2D.new()
	_head_hazard.name = "HeadHazard"
	_head_hazard.collision_layer = 0
	_head_hazard.collision_mask = 4
	_head_hazard.monitoring = true
	_head_hazard.monitorable = false
	var head_shape := CollisionShape2D.new()
	head_shape.name = "CollisionShape2D"
	var head_box := RectangleShape2D.new()
	head_box.size = Vector2(HEAD_WIDTH, HEIGHT)
	head_shape.shape = head_box
	_head_hazard.add_child(head_shape)
	add_child(_head_hazard)

	_spike_hazard = Area2D.new()
	_spike_hazard.name = "SpikesHazard"
	_spike_hazard.collision_layer = 0
	_spike_hazard.collision_mask = 4
	_spike_hazard.monitoring = true
	_spike_hazard.monitorable = false
	var spike_shape := CollisionShape2D.new()
	spike_shape.name = "CollisionShape2D"
	var spike_box := RectangleShape2D.new()
	spike_box.size = Vector2(SHELL_WIDTH, HEIGHT)
	spike_shape.shape = spike_box
	_spike_hazard.add_child(spike_shape)
	add_child(_spike_hazard)


func _update_hazard_geometry() -> void:
	if _head_hazard != null:
		_head_hazard.position = head_rect().get_center()
	if _spike_hazard != null:
		_spike_hazard.position = shell_rect().get_center()


## La caja de impacto de la cabeza `I` sólo existe cuando la cabeza está fuera
## del caparazón. Oculta (o en el frame intermedio) el caracol sólo puede
## recibir hachazos en el caparazón: el hueco de la cabeza no tiene hitbox.
func is_head_hitbox_active() -> bool:
	return not _dead and _state == State.EXPOSED


func hitbox_rect() -> Rect2:
	if is_head_hitbox_active():
		return Rect2(0.0, 0.0, WIDTH, HEIGHT)
	return shell_rect()


func _update_hitboxes() -> void:
	var rect := hitbox_rect()
	if _collision_shape != null:
		var box := _collision_shape.shape as RectangleShape2D
		if box == null:
			box = RectangleShape2D.new()
			_collision_shape.shape = box
		box.size = rect.size
		_collision_shape.position = rect.get_center()
	if _head_hazard != null:
		_head_hazard.monitoring = is_head_hitbox_active()
		var head_shape := _head_hazard.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if head_shape != null:
			head_shape.set_deferred("disabled", not is_head_hitbox_active())
	if _spike_hazard != null:
		_spike_hazard.monitoring = are_spikes_out()
		var spike_shape := _spike_hazard.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if spike_shape != null:
			spike_shape.set_deferred("disabled", not are_spikes_out())


## Rectángulo local (relativo al origen del caracol) de la columna de cabeza.
func head_rect() -> Rect2:
	var x := 0.0 if facing < 0 else SHELL_WIDTH
	return Rect2(x, 0.0, HEAD_WIDTH, HEIGHT)


## Rectángulo local del bloque 2x2 del caparazón.
func shell_rect() -> Rect2:
	var x := HEAD_WIDTH if facing < 0 else 0.0
	return Rect2(x, 0.0, SHELL_WIDTH, HEIGHT)


func is_head_exposed() -> bool:
	return not _dead and _state == State.EXPOSED


func is_hidden() -> bool:
	return not _dead and _state == State.HIDDEN


## True mientras se dibuja el frame intermedio de la cabeza medio metida en la
## concha (al esconderse o al empezar a reaparecer).
func is_head_peeking() -> bool:
	if _dead:
		return false
	return _state == State.EMERGING or (_state == State.HIDDEN and _tuck_timer > 0.0)


func are_spikes_out() -> bool:
	return _spikes_out and not _dead


func is_dead() -> bool:
	return _dead


func is_shell_white() -> bool:
	return _white_flash_timer > 0.0 or _dead


func hidden_time_left() -> float:
	return _hide_timer if _state == State.HIDDEN else 0.0


## Progreso (0..1) de la vibración previa a reaparecer; 0 si no toca vibrar.
func shiver_progress() -> float:
	if _dead or _state != State.HIDDEN or _hide_timer > SHIVER_DURATION:
		return 0.0
	return clampf(1.0 - _hide_timer / SHIVER_DURATION, 0.0, 1.0)


## Desplazamiento horizontal en píxeles del caparazón mientras vibra.
func shell_shiver_offset() -> float:
	var progress := shiver_progress()
	if progress <= 0.0:
		return 0.0
	var amplitude := SHIVER_AMPLITUDE * (0.4 + 0.6 * progress)
	return roundf(sin(_anim_time * SHIVER_SPEED) * amplitude)


## Cantidad de filtro rojizo acumulado (0 antes de recibir golpes, hasta 1).
func tint_amount() -> float:
	return minf(1.0, float(hits_taken) * RED_FILTER_STEP)


## Centro de la boca en coordenadas locales del nivel (el padre del caracol).
func mouth_position() -> Vector2:
	var mouth_x := HEAD_DRAW_X + 21.0
	if facing < 0:
		mouth_x = WIDTH - mouth_x
	return position + Vector2(mouth_x, 26.0)


## Casilla donde nace la llave que suelta al morir (bajo el caparazón).
func key_drop_cell() -> Vector2i:
	var shell_left := grid_col + (1 if facing < 0 else 0)
	return Vector2i(shell_left, grid_row)


func _hits_head(direction: int) -> bool:
	# El sapo ataca en su dirección `direction`: si viene del lado de la cabeza
	# (el contrario al que mira el caracol) el golpe entra en la `I`; si viene
	# por el lado del caparazón, lo golpeado es la concha.
	if direction == 0:
		return true
	return direction == -facing


func hit_axe(direction: int) -> void:
	if _dead:
		return
	if not is_head_hitbox_active() or not _hits_head(direction):
		# Caparazón: blindado, sólo suena craft y apenas se estremece.
		GameState.play_sfx("craft")
		_shake_timer = HIT_SHAKE_DURATION
		queue_redraw()
		return
	_take_hit()


func _take_hit() -> void:
	hits_taken += 1
	lives = maxi(0, MAX_LIVES - hits_taken)
	_white_flash_timer = HIT_FLASH_DURATION
	_shake_timer = HIT_SHAKE_DURATION
	_pending_shots.clear()
	_pending_timer = 0.0
	GameState.play_sfx("hit")
	GameState.shake(ScreenShake.ENEMY_DEATH_STRENGTH)
	if lives <= 0:
		_die()
	else:
		_state = State.HIDDEN
		_hide_timer = HIDDEN_DURATION
		_tuck_timer = TUCK_DURATION
		_emerge_timer = 0.0
		_spikes_out = false
		_fan_cooldown = 0.0
	_update_hitboxes()
	queue_redraw()


func _die() -> void:
	_dead = true
	_state = State.DEAD
	_spikes_out = false
	_hide_timer = 0.0
	_tuck_timer = 0.0
	_emerge_timer = 0.0
	_pending_shots.clear()
	_pending_timer = 0.0
	_death_timer = DEATH_DURATION
	_white_flash_timer = HIT_FLASH_DURATION
	collision_layer = 0
	set_deferred("monitorable", false)
	_update_hitboxes()
	_drop_key()
	queue_redraw()


func _drop_key() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var cell := key_drop_cell()
	var safe_level := level_id if level_id != "" else "snail"
	if GameState.has_key or GameState.is_key_collected(safe_level, cell):
		return
	var key: Area2D = KEY_SCENE.instantiate()
	key.blackout = blackout
	key.dark_room = dark_room
	key.key_id = GameState.lock_key(safe_level, cell)
	key.collision_layer = 0
	key.collision_mask = 4
	key.position = Vector2(float(cell.x) * TILE, float(cell.y) * TILE)
	parent.add_child(key)


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_white_flash_timer = maxf(0.0, _white_flash_timer - delta)
	_shake_timer = maxf(0.0, _shake_timer - delta)
	_mouth_open = maxf(0.0, _mouth_open - delta)
	if _dead:
		_death_timer = maxf(0.0, _death_timer - delta)
		queue_redraw()
		if _death_timer <= 0.0:
			queue_free()
		return

	if _state == State.HIDDEN:
		_tuck_timer = maxf(0.0, _tuck_timer - delta)
		_hide_timer = maxf(0.0, _hide_timer - delta)
		if _hide_timer <= 0.0:
			_start_emerge()
	elif _state == State.EMERGING:
		_emerge_timer = maxf(0.0, _emerge_timer - delta)
		if _emerge_timer <= 0.0:
			_finish_emerge()
	else:
		_update_attack(delta)
	if _state != State.HIDDEN:
		_check_hazards()
	queue_redraw()


func _start_emerge() -> void:
	# Empieza el frame intermedio: salen los pinchos y la cabeza asoma antes
	# de quedar del todo fuera y disparar.
	_state = State.EMERGING
	_spikes_out = true
	_hide_timer = 0.0
	_tuck_timer = 0.0
	_emerge_timer = EMERGE_DURATION
	_update_hitboxes()


func _finish_emerge() -> void:
	_state = State.EXPOSED
	_emerge_timer = 0.0
	_update_hitboxes()
	_begin_attack_cycle()


func _begin_attack_cycle() -> void:
	_fan_cooldown = ATTACK_INTERVAL
	_pending_shots.clear()
	_pending_timer = 0.0
	_fire_fan()
	if lives > 0 and lives <= 2:
		# Andanada 3-1-3-1 con la cadencia rápida original entre disparos.
		_queue_shot("aimed", ENRAGED_SHOT_DELAY)
		_queue_shot("fan", ENRAGED_SHOT_DELAY)
		_queue_shot("aimed", ENRAGED_SHOT_DELAY)
	else:
		_queue_shot("aimed", AIMED_DELAY)


func _queue_shot(kind: String, delay: float) -> void:
	_pending_shots.append({"kind": kind, "delay": delay})
	if _pending_shots.size() == 1:
		_pending_timer = delay


func _update_attack(delta: float) -> void:
	if _fan_cooldown > 0.0:
		_fan_cooldown = maxf(0.0, _fan_cooldown - delta)
		if _fan_cooldown <= 0.0:
			_begin_attack_cycle()
			return
	if not _pending_shots.is_empty():
		_pending_timer -= delta
		if _pending_timer <= 0.0:
			var shot: Dictionary = _pending_shots.pop_front()
			if String(shot.get("kind", "aimed")) == "fan":
				_fire_fan()
			else:
				_fire_aimed()
			if _pending_shots.is_empty():
				_pending_timer = 0.0
			else:
				var next_shot: Dictionary = _pending_shots[0]
				_pending_timer = float(next_shot.get("delay", AIMED_DELAY))


func _fire_fan() -> void:
	var base_angle := PI if facing < 0 else 0.0
	for offset_value in [-FAN_SPREAD_DEGREES, 0.0, FAN_SPREAD_DEGREES]:
		var angle := base_angle + deg_to_rad(float(offset_value))
		_spawn_fireball(Vector2.from_angle(angle))
	GameState.play_sfx("shoot")
	_mouth_open = MOUTH_OPEN_TIME


func _fire_aimed() -> void:
	var target := mouth_position() + Vector2(float(facing) * 96.0, 0.0)
	var frog := get_tree().get_first_node_in_group("player") as Node2D
	if frog != null and frog.is_inside_tree():
		var parent := get_parent()
		var target_global := frog.global_position + Vector2(TILE * 0.5, TILE * 0.5)
		target = parent.to_local(target_global) if parent != null else target_global
	var aim := target - mouth_position()
	if aim.length_squared() < 0.0001:
		aim = Vector2(float(facing), 0.0)
	_spawn_fireball(aim.normalized())
	GameState.play_sfx("shoot")
	_mouth_open = MOUTH_OPEN_TIME


func _spawn_fireball(direction_vector: Vector2) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var dir := direction_vector.normalized()
	if dir.length_squared() < 0.0001:
		dir = Vector2(float(facing), 0.0)
	var ball: Area2D = FIREBALL_SCRIPT.new()
	ball.blackout = blackout
	ball.configure_velocity(dir * FIREBALL_SPEED, true, 0)
	ball.position = mouth_position() + dir * 8.0
	parent.add_child(ball)


func _check_hazards() -> void:
	if _dead:
		return
	if _state == State.EXPOSED and _head_hazard != null:
		if _kill_in_rect(head_rect()):
			return
	if _spikes_out and _spike_hazard != null:
		_kill_in_rect(shell_rect())


## Comprueba el rectángulo local `rect` contra la caja real del sapo. Se hace
## geométricamente (como el pez) para que el daño sea inmediato y no dependa
## del retardo de actualización de las áreas de solape.
func _kill_in_rect(rect: Rect2) -> bool:
	var hazard_rect := Rect2(global_position + rect.position, rect.size)
	for body in get_tree().get_nodes_in_group("player"):
		if body == null or not (body is Node2D) or not body.has_method("die"):
			continue
		if body.get("active") == false or body.get("alive") == false:
			continue
		var body2d := body as Node2D
		var shape_node := body2d.get_node_or_null("CollisionShape2D") as CollisionShape2D
		var body_rect := Rect2(body2d.global_position, Vector2(16.0, 24.0))
		if shape_node != null and shape_node.shape is RectangleShape2D:
			var size: Vector2 = (shape_node.shape as RectangleShape2D).size
			body_rect = Rect2(shape_node.global_position - size * 0.5, size)
		if hazard_rect.intersects(body_rect):
			body.die()
			return true
	return false


func _tint(color: Color) -> Color:
	if blackout:
		return Blackout.BLACK
	if hits_taken <= 0:
		return color
	return color.lerp(RED_FILTER_COLOR, tint_amount())


func _shell_color(cell: String) -> Color:
	if cell == ".":
		return Color(0, 0, 0, 0)
	if is_shell_white():
		return Color.WHITE
	if blackout:
		return Blackout.BLACK
	match cell:
		"#":
			return _tint(Color("#3a2230"))
		"w":
			return _tint(Color("#f6dfb0"))
		"S":
			return _tint(Color("#f2b45c"))
		"s":
			return _tint(Color("#c9793a"))
		_:
			return _tint(Color("#8a4a2c"))


func _head_color(cell: String) -> Color:
	if cell == ".":
		return Color(0, 0, 0, 0)
	if blackout:
		return Color.WHITE if cell in ["w", "y"] else Blackout.BLACK
	match cell:
		"#":
			return _tint(Color("#3b735a"))
		"B":
			return _tint(Color("#8fd0a0"))
		"b":
			return _tint(Color("#5c9b72"))
		"d":
			return _tint(Color("#4e8e6d"))
		"w":
			return _tint(Color("#fff6dc"))
		"y":
			return _tint(Color("#f2c94c"))
		"k":
			return _tint(Color("#1a1420"))
		_:
			return _tint(Color("#5c9b72"))


func _draw() -> void:
	_draw_art(self, Vector2.ZERO)


func _draw_sprite(canvas: CanvasItem, rows: Array, origin: Vector2, color_for: Callable) -> void:
	for y in range(rows.size()):
		var row: String = rows[y]
		for x in range(row.length()):
			var cell := row[x]
			if cell == ".":
				continue
			canvas.draw_rect(Rect2(origin + Vector2(float(x) * 2.0, float(y) * 2.0), Vector2(2.0, 2.0)), color_for.call(cell))


func _draw_spike_up(canvas: CanvasItem, cx: float, base_y: float) -> void:
	var color := _tint(SPIKE_COLOR) if not blackout else Blackout.BLACK
	var shade := _tint(SPIKE_SHADE) if not blackout else Blackout.BLACK
	for i in range(4):
		var width := 8.0 - float(i) * 2.0
		var y := base_y - float(i + 1) * 2.0
		canvas.draw_rect(Rect2(cx - width * 0.5, y, width, 2.0), color if i < 3 else shade)


func _draw_spike_left(canvas: CanvasItem, base_x: float, cy: float) -> void:
	var color := _tint(SPIKE_COLOR) if not blackout else Blackout.BLACK
	var shade := _tint(SPIKE_SHADE) if not blackout else Blackout.BLACK
	for i in range(4):
		var height := 8.0 - float(i) * 2.0
		var x := base_x - float(i + 1) * 2.0
		canvas.draw_rect(Rect2(x, cy - height * 0.5, 2.0, height), color if i < 3 else shade)


func _draw_spikes(canvas: CanvasItem) -> void:
	# Pinchos repartidos por la parte superior y el lado exterior del
	# caparazón (el dibujo base mira a la derecha, con la concha a la izquierda).
	for cx in [8.0, 20.0, 32.0, 42.0]:
		_draw_spike_up(canvas, float(cx), 6.0)
	for cy in [14.0, 26.0, 38.0]:
		_draw_spike_left(canvas, 8.0, float(cy))


func _draw_neck(canvas: CanvasItem, shell_x: float) -> void:
	_draw_sprite(canvas, NECK_SPRITE, Vector2(shell_x + 32.0, 38.0), _head_color)


func _draw_head(canvas: CanvasItem, origin: Vector2) -> void:
	_draw_sprite(canvas, HEAD_SPRITE, origin, _head_color)
	if blackout:
		return
	# Boca: cerrada en reposo; se abre brevemente al disparar.
	var mouth_outline := _tint(Color("#2a1b26"))
	if _mouth_open > 0.0:
		var inside := _tint(Color("#7a2430"))
		var tongue := _tint(Color("#d95b5b"))
		canvas.draw_rect(Rect2(origin + Vector2(14.0, 23.0), Vector2(10.0, 10.0)), mouth_outline)
		canvas.draw_rect(Rect2(origin + Vector2(16.0, 25.0), Vector2(8.0, 6.0)), inside)
		canvas.draw_rect(Rect2(origin + Vector2(16.0, 28.0), Vector2(5.0, 3.0)), tongue)
	else:
		canvas.draw_rect(Rect2(origin + Vector2(18.0, 27.0), Vector2(6.0, 2.0)), mouth_outline)


func _draw_art(canvas: CanvasItem, origin: Vector2) -> void:
	# Se dibuja siempre en la orientación base (caparazón a la izquierda,
	# cabeza a la derecha) y se espeja si el caracol mira a la izquierda.
	if facing < 0:
		canvas.draw_set_transform(origin + Vector2(WIDTH, 0.0), 0.0, Vector2(-1.0, 1.0))
	else:
		canvas.draw_set_transform(origin, 0.0, Vector2.ONE)

	var shake := 0.0
	if _shake_timer > 0.0:
		shake = roundf(sin(_anim_time * 75.0) * 2.0) * (_shake_timer / HIT_SHAKE_DURATION)
	var shiver := shell_shiver_offset()

	var shell_x := shake + shiver
	var half_tucked := _state == State.EMERGING or (_state == State.HIDDEN and _tuck_timer > 0.0)
	if half_tucked:
		# Frame intermedio: la cabeza asoma medio metida y el caparazón se
		# dibuja encima para tapar la parte que ya está dentro.
		_draw_neck(canvas, shell_x)
		_draw_head(canvas, Vector2(shell_x + HEAD_DRAW_X - HEAD_TUCK_OFFSET, 0.0))
		_draw_sprite(canvas, SHELL_SPRITE, Vector2(shell_x, 0.0), _shell_color)
		if _spikes_out and not _dead:
			_draw_spikes(canvas)
	else:
		if _state == State.EXPOSED and not _dead:
			_draw_neck(canvas, shell_x)
		_draw_sprite(canvas, SHELL_SPRITE, Vector2(shell_x, 0.0), _shell_color)
		if _spikes_out and not _dead:
			_draw_spikes(canvas)
		if _state == State.EXPOSED and not _dead:
			var head_bob := 0.0
			if _mouth_open > 0.0:
				head_bob = -1.0
			_draw_head(canvas, Vector2(shell_x + HEAD_DRAW_X, head_bob))

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Silueta para cuando el caracol quede detrás de una cascada `a`.
func draw_waterfall_silhouette(canvas: CanvasItem, origin: Vector2) -> void:
	_draw_art(canvas, origin)
