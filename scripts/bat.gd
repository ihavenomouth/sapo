extends Area2D
## Murciélago placeholder. Ignora plataformas y mata al tocarlo.

const ScreenShake := preload("res://scripts/screen_shake.gd")
const Blackout := preload("res://scripts/blackout_style.gd")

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
# Los b pares (2.º, 4.º...) son una variante más distintiva: cambian poco a
# poco su altura para igualar la del sapo (más lento), se balancean algo más
# rápido y con más recorrido horizontal, y tienen un diseño propio.
const PURPLE_TRACK_SPEED := 32.0
const PURPLE_EVEN_TRACK_SPEED := 25.6  # 80 % de la velocidad de seguimiento normal
const PURPLE_EVEN_SWAY_SPEED := 2.64   # 110 % de PURPLE_SWAY_SPEED
const PURPLE_EVEN_SWAY_AMPLITUDE := 60.0  # 36 px + 24 px extra
const SCREEN_HEIGHT := 216.0

# Paleta del b par: morado más profundo y menos malva que el b impar.
const PURPLE_EVEN_BODY := Color("#5a2aa8")
const PURPLE_EVEN_DARK := Color("#2f175f")
const PURPLE_EVEN_WING_TIP := Color("#8a5ce6")

# Aleteo sutil de las alas (desplazamiento vertical en píxeles enteros).
const WING_FLAP_SPEED := 11.0
const WING_FLAP_AMPLITUDE := 2.0

# Muerte con animación: sin caja de impacto, giro, encogimiento y retroceso
# en sentido contrario al hachazo.
const DEATH_DURATION := 0.45
const DEATH_SPIN := PI * 1.5
const DEATH_SHRINK := 0.75
const DEATH_KNOCKBACK_SPEED := 150.0

var variant: int = 0
## En mapas "_dark" sólo se conservan los ojos y los colmillos.
var blackout: bool = false
## Orden de aparición entre los murciélagos morados `b` de la sala (1, 2...).
var b_index: int = 1

var _base_position := Vector2.ZERO
var _chase_x := 0.0
var _time := 0.0
var _wing_phase := 0.0
var _active := false
var _hover_y := 0.0
var _dying := false
var _death_time := 0.0
var _death_direction := 0.0


func _ready() -> void:
	add_to_group("bats")
	collision_layer = 8
	collision_mask = 4
	body_entered.connect(_on_body_entered)


func _tracks_frog_height() -> bool:
	return variant == 1 and b_index % 2 == 0


func _sway_speed() -> float:
	return PURPLE_EVEN_SWAY_SPEED if _tracks_frog_height() else PURPLE_SWAY_SPEED


func _sway_amplitude() -> float:
	return PURPLE_EVEN_SWAY_AMPLITUDE if _tracks_frog_height() else PURPLE_SWAY_AMPLITUDE


func _track_speed() -> float:
	return PURPLE_EVEN_TRACK_SPEED


func _physics_process(delta: float) -> void:
	if _dying:
		_update_death(delta)
		queue_redraw()
		return

	# Las alas se mueven siempre, también antes de activarse el murciélago.
	_wing_phase += delta
	queue_redraw()
	if not _active:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player != null and absf(player.global_position.x - global_position.x) < ACTIVATION_RANGE:
			_active = true
			_base_position = position
			_chase_x = position.x
			_hover_y = position.y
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
		# Morado: oscila en horizontal. Los impares bajan hasta su altura de
		# siempre; los pares buscan poco a poco la altura del sapo, con un
		# balanceo algo más rápido y amplio.
		position.x = _base_position.x + sin(_time * _sway_speed()) * _sway_amplitude()
		if _tracks_frog_height():
			var target_y := _hover_y
			if player != null:
				target_y = clampf(player.global_position.y, 0.0, SCREEN_HEIGHT - TILE_SIZE)
			_hover_y = move_toward(_hover_y, target_y, _track_speed() * delta)
			position.y = _hover_y
		else:
			position.y = minf(_base_position.y + _time * PURPLE_DESCENT_SPEED, PURPLE_HOVER_Y)


func hit_axe(direction: int) -> void:
	if _dying:
		return
	_dying = true
	_death_time = 0.0
	_death_direction = -float(direction)
	# Se desactiva la caja de impacto desde ya: no puede volver a matar al
	# sapo mientras sale despedido, gira y se encoge.
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	GameState.play_sfx("hit")
	GameState.shake(ScreenShake.ENEMY_DEATH_STRENGTH)
	queue_redraw()


func _update_death(delta: float) -> void:
	_death_time += delta
	var p := _death_progress()
	# Retroceso en sentido contrario al hachazo, frenando poco a poco.
	position.x += _death_direction * DEATH_KNOCKBACK_SPEED * (1.0 - p) * delta
	if _death_time >= DEATH_DURATION:
		queue_free()


func _death_progress() -> float:
	return clampf(_death_time / DEATH_DURATION, 0.0, 1.0)


func _death_visual_scale() -> float:
	return 1.0 - DEATH_SHRINK * _death_progress()


func _death_rotation() -> float:
	return _death_direction * DEATH_SPIN * _death_progress()


func _on_body_entered(body: Node2D) -> void:
	if _dying:
		return
	if body.is_in_group("player") and body.has_method("die"):
		body.die()


func _bat_rect(canvas: CanvasItem, origin: Vector2, x: float, y: float, w: float, h: float, color: Color) -> void:
	canvas.draw_rect(Rect2(origin + Vector2(x, y), Vector2(w, h)), color)


func _draw() -> void:
	_draw_art(self, Vector2.ZERO)


## Dibuja el murciélago (con su aleteo, y giro/encogimiento si muere) en
## coordenadas desplazadas por `origin`. Lo comparte la silueta azul oscuro
## que se pinta cuando el enemigo queda detrás de una cascada `a`.
func _draw_art(canvas: CanvasItem, origin: Vector2) -> void:
	var even_purple := _tracks_frog_height()
	var body_color := Color("#b23a48")
	var dark := Color("#5e1f2a")
	var wing_tip := Color("#e0606f")
	if variant == 1:
		if even_purple:
			body_color = PURPLE_EVEN_BODY
			dark = PURPLE_EVEN_DARK
			wing_tip = PURPLE_EVEN_WING_TIP
		else:
			body_color = Color("#7b4bb2")
			dark = Color("#43276b")
			wing_tip = Color("#a678d8")
	if blackout:
		# Cuerpo, alas y orejas en negro; ojos y colmillos conservan su color.
		body_color = Blackout.BLACK
		dark = Blackout.BLACK
		wing_tip = Blackout.BLACK
	# Aleteo en pasos de 1 px para conservar el pixel art gordo.
	var flap := int(round(sin(_wing_phase * WING_FLAP_SPEED) * WING_FLAP_AMPLITUDE))
	var local_origin := origin
	if _dying:
		# Gira y se encoge alrededor del centro del murciélago.
		canvas.draw_set_transform(origin + Vector2(12.0, 12.0), _death_rotation(), Vector2.ONE * _death_visual_scale())
		local_origin = Vector2(-12.0, -12.0)

	# Alas: bloque exterior que sube y baja, hombro fijo y punta inferior.
	_bat_rect(canvas, local_origin, 1.0, 6.0 + float(flap), 6.0, 4.0, dark)
	_bat_rect(canvas, local_origin, 17.0, 6.0 + float(flap), 6.0, 4.0, dark)
	_bat_rect(canvas, local_origin, 1.0, 7.0 + float(flap), 2.0, 2.0, wing_tip)
	_bat_rect(canvas, local_origin, 21.0, 7.0 + float(flap), 2.0, 2.0, wing_tip)
	_bat_rect(canvas, local_origin, 5.0, 8.0, 4.0, 5.0, dark)
	_bat_rect(canvas, local_origin, 15.0, 8.0, 4.0, 5.0, dark)
	_bat_rect(canvas, local_origin, 2.0, 11.0 + float(flap), 5.0, 3.0, body_color)
	_bat_rect(canvas, local_origin, 17.0, 11.0 + float(flap), 5.0, 3.0, body_color)

	# Cuerpo, orejas, ojos y colmillos.
	_bat_rect(canvas, local_origin, 7.0, 8.0, 10.0, 9.0, body_color)
	if even_purple:
		# El b par tiene orejas más largas, ojos más juntos y colmillos que
		# sobresalen por debajo del cuerpo.
		_bat_rect(canvas, local_origin, 9.0, 4.0, 2.0, 4.0, body_color)
		_bat_rect(canvas, local_origin, 13.0, 4.0, 2.0, 4.0, body_color)
		_bat_rect(canvas, local_origin, 10.0, 10.0, 2.0, 2.0, Color("#f2c94c"))
		_bat_rect(canvas, local_origin, 12.0, 10.0, 2.0, 2.0, Color("#f2c94c"))
		_bat_rect(canvas, local_origin, 10.0, 15.0, 1.0, 4.0, Color.WHITE)
		_bat_rect(canvas, local_origin, 13.0, 15.0, 1.0, 4.0, Color.WHITE)
	else:
		_bat_rect(canvas, local_origin, 9.0, 6.0, 2.0, 2.0, body_color)
		_bat_rect(canvas, local_origin, 13.0, 6.0, 2.0, 2.0, body_color)
		_bat_rect(canvas, local_origin, 9.0, 10.0, 2.0, 2.0, Color("#f2c94c"))
		_bat_rect(canvas, local_origin, 13.0, 10.0, 2.0, 2.0, Color("#f2c94c"))
		_bat_rect(canvas, local_origin, 10.0, 15.0, 1.0, 2.0, Color.WHITE)
		_bat_rect(canvas, local_origin, 13.0, 15.0, 1.0, 2.0, Color.WHITE)
	if _dying:
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Lo llama WaterfallLayer para pintar la silueta del murciélago cuando está
## detrás de una columna de agua.
func draw_waterfall_silhouette(canvas: CanvasItem, origin: Vector2) -> void:
	_draw_art(canvas, origin)
