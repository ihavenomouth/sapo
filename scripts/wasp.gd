extends Area2D
## Avispa `V`: permanece fija en la pantalla con el aguijón apuntando al
## sapo. Si el sapo se acerca a menos de un tercio del ancho de pantalla,
## fija esa dirección y sale disparada en línea recta hasta desaparecer.
## Mata al tocarla y puede eliminarse con el hacha. En reposo tiene una
## animación idle de aleteo y balanceo.

const ScreenShake := preload("res://scripts/screen_shake.gd")
const Blackout := preload("res://scripts/blackout_style.gd")

const TILE := 24.0
const SCREEN_WIDTH := 384.0
const SCREEN_HEIGHT := 216.0
## Un tercio de la pantalla: 128 px.
const TRIGGER_DISTANCE := SCREEN_WIDTH / 3.0
const DASH_SPEED := 260.0

const BODY_COLOR := Color("#e8b23a")
const BODY_LIGHT := Color("#ffe07a")
const STRIPE_COLOR := Color("#2a2233")
const WING_COLOR := Color(0.78, 0.9, 1.0, 0.72)
const STINGER_COLOR := Color("#c93a3a")
const EYE_WHITE := Color.WHITE
const PUPIL_COLOR := Color("#1a1420")

const WING_FLAP_SPEED_IDLE := 24.0
const WING_FLAP_SPEED_DASH := 44.0
const BODY_BOB_SPEED := 4.5

const DEATH_DURATION := 0.35
const DEATH_SPIN := PI * 1.5
const DEATH_SHRINK := 0.7

## En mapas "_dark" sólo se conserva el ojo; el resto es silueta negra.
var blackout: bool = false

var _aim_angle: float = 0.0
var _dashing: bool = false
var _dash_direction := Vector2.RIGHT
var _anim_time: float = 0.0
var _dying: bool = false
var _death_time: float = 0.0
var _death_direction: float = 0.0


func _ready() -> void:
	add_to_group("wasps")
	collision_layer = 8
	collision_mask = 4
	monitoring = true
	monitorable = true
	if get_node_or_null("CollisionShape2D") == null:
		var collision := CollisionShape2D.new()
		collision.name = "CollisionShape2D"
		var box := RectangleShape2D.new()
		box.size = Vector2(20.0, 16.0)
		collision.shape = box
		collision.position = Vector2(TILE * 0.5, TILE * 0.5)
		add_child(collision)
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _center() -> Vector2:
	return global_position + Vector2(TILE * 0.5, TILE * 0.5)


func is_dashing() -> bool:
	return _dashing


func aim_direction() -> Vector2:
	return Vector2.from_angle(_aim_angle)


## Aleteo en pasos enteros de 1 px; más rápido cuando se lanza.
func wing_flap_offset() -> int:
	var speed := WING_FLAP_SPEED_DASH if _dashing else WING_FLAP_SPEED_IDLE
	return int(round(sin(_anim_time * speed)))


## Balanceo vertical suave mientras flota en reposo.
func body_bob_offset() -> int:
	if _dashing:
		return 0
	return int(round(sin(_anim_time * BODY_BOB_SPEED)))


func _physics_process(delta: float) -> void:
	if _dying:
		_update_death(delta)
		queue_redraw()
		return

	_anim_time += delta
	if _dashing:
		position += _dash_direction * DASH_SPEED * delta
		queue_redraw()
		# Desaparece cuando el sprite completo ha salido de la pantalla.
		if position.x <= -TILE or position.x >= SCREEN_WIDTH or position.y <= -TILE or position.y >= SCREEN_HEIGHT:
			queue_free()
		return

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		var to_player := player.global_position + Vector2(TILE * 0.5, TILE * 0.5) - _center()
		if to_player.length_squared() > 0.0001:
			_aim_angle = to_player.angle()
		if to_player.length() < TRIGGER_DISTANCE:
			_dashing = true
			_dash_direction = to_player.normalized() if to_player.length_squared() > 0.0001 else Vector2.RIGHT
			_aim_angle = _dash_direction.angle()
	queue_redraw()


func hit_axe(direction: int) -> void:
	if _dying:
		return
	_dying = true
	_death_time = 0.0
	_death_direction = -float(direction)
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
	position.x += _death_direction * 140.0 * (1.0 - progress) * delta
	if _death_time >= DEATH_DURATION:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _dying:
		return
	if body.is_in_group("player") and body.has_method("die"):
		body.die()


func _draw() -> void:
	_draw_art(self, Vector2.ZERO)


## Dibuja la avispa apuntando su aguijón hacia +X local y luego gira todo
## alrededor de su centro según `_aim_angle` (o el ángulo de muerte).
func _draw_art(canvas: CanvasItem, origin: Vector2) -> void:
	var angle := _aim_angle
	var scale_value := 1.0
	if _dying:
		var progress := clampf(_death_time / DEATH_DURATION, 0.0, 1.0)
		angle += _death_direction * DEATH_SPIN * progress
		scale_value = 1.0 - DEATH_SHRINK * progress
	var bob := float(body_bob_offset())
	canvas.draw_set_transform(origin + Vector2(TILE * 0.5, TILE * 0.5 + bob), angle, Vector2.ONE * scale_value)

	var body := BODY_COLOR
	var light := BODY_LIGHT
	var stripe := STRIPE_COLOR
	var wing := WING_COLOR
	var stinger := STINGER_COLOR
	if blackout:
		body = Blackout.BLACK
		light = Blackout.BLACK
		stripe = Blackout.BLACK
		wing = Blackout.BLACK
		stinger = Blackout.BLACK

	var flap := float(wing_flap_offset())
	# Alas sencillas que suben y bajan 1 px en reposo.
	canvas.draw_rect(Rect2(-5.0, -9.0 + flap, 6.0, 5.0), wing)
	canvas.draw_rect(Rect2(-2.0, -8.0 + flap, 3.0, 4.0), wing)
	canvas.draw_rect(Rect2(-5.0, 4.0 - flap, 6.0, 5.0), wing)
	canvas.draw_rect(Rect2(-2.0, 4.0 - flap, 3.0, 4.0), wing)
	# Cuerpo rayado con brillo superior.
	canvas.draw_rect(Rect2(-8.0, -4.0, 12.0, 8.0), body)
	canvas.draw_rect(Rect2(-8.0, -4.0, 12.0, 2.0), light)
	canvas.draw_rect(Rect2(-5.0, -4.0, 2.0, 8.0), stripe)
	canvas.draw_rect(Rect2(-1.0, -4.0, 2.0, 8.0), stripe)
	# Cabeza, ojo y aguijón puntiagudo.
	canvas.draw_rect(Rect2(4.0, -3.0, 4.0, 6.0), stripe)
	canvas.draw_rect(Rect2(7.0, -1.0, 5.0, 2.0), stinger)
	canvas.draw_rect(Rect2(10.0, -1.0, 2.0, 1.0), stinger)
	canvas.draw_rect(Rect2(5.0, -2.0, 2.0, 2.0), EYE_WHITE)
	canvas.draw_rect(Rect2(6.0, -2.0, 1.0, 1.0), PUPIL_COLOR)
	# Patas cortas.
	canvas.draw_rect(Rect2(-6.0, 4.0, 2.0, 3.0), stripe)
	canvas.draw_rect(Rect2(1.0, 4.0, 2.0, 3.0), stripe)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Silueta azul oscuro para cuando la avispa queda detrás de una cascada `a`.
func draw_waterfall_silhouette(canvas: CanvasItem, origin: Vector2) -> void:
	_draw_art(canvas, origin)
