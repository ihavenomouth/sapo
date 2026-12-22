extends StaticBody2D
## Bloque frágil `T`: al principio es sólido como un `#`. Cuando el sapo lo
## pisa vibra 1-2 px a los lados durante 0,25 s y después empieza a caer. Ya
## cayendo no tiene colisiones con ningún bloque (ni con el sapo): atraviesa
## todo hasta desaparecer por debajo de la pantalla.

const Blackout := preload("res://scripts/blackout_style.gd")
const TileArt := preload("res://scripts/tile_art.gd")
const TILE := 24.0
const SHAKE_DURATION := 0.25
const SHAKE_SPEED := 52.0
const SHAKE_AMPLITUDE := 2.0
const FALL_GRAVITY := 1100.0
const SCREEN_HEIGHT := 216.0
const OFFSCREEN_MARGIN := 32.0

var grid_col: int = 0
var grid_row: int = 0
## En mapas "_dark" el bloque es una silueta negra.
var blackout: bool = false
## Misma paleta de piedra que los muros `#` de la pantalla (ciclo cada 10).
var block_theme: int = TileArt.BLOCK_THEME_ORIGINAL

var _triggered := false
var _falling := false
var _shake_elapsed := 0.0
var _fall_speed := 0.0
var _detector: Area2D


func configure(col: int, row: int) -> void:
	grid_col = col
	grid_row = row
	position = Vector2(float(col) * TILE, float(row) * TILE)


func _ready() -> void:
	add_to_group("falling_blocks")
	collision_layer = 1
	collision_mask = 0
	var collision := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(TILE, TILE)
	collision.shape = box
	collision.position = Vector2(TILE * 0.5, TILE * 0.5)
	add_child(collision)

	# Sonda fina sobre la cara superior: sólo detecta al sapo que se sube encima.
	_detector = Area2D.new()
	_detector.name = "StepDetector"
	_detector.collision_layer = 0
	_detector.collision_mask = 4
	_detector.monitoring = true
	_detector.monitorable = false
	var detector_shape := CollisionShape2D.new()
	var detector_box := RectangleShape2D.new()
	detector_box.size = Vector2(20.0, 8.0)
	detector_shape.shape = detector_box
	detector_shape.position = Vector2(TILE * 0.5, 1.0)
	_detector.add_child(detector_shape)
	add_child(_detector)
	_detector.body_entered.connect(_on_detector_body_entered)
	queue_redraw()


func _on_detector_body_entered(body: Node2D) -> void:
	if _triggered or body == null:
		return
	if body.is_in_group("player"):
		_trigger()


func _trigger() -> void:
	_triggered = true
	_shake_elapsed = 0.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not _triggered:
		return
	if not _falling:
		_shake_elapsed += delta
		if _shake_elapsed >= SHAKE_DURATION:
			_start_falling()
		queue_redraw()
		return
	_fall_speed += FALL_GRAVITY * delta
	position.y += _fall_speed * delta
	if position.y > SCREEN_HEIGHT + OFFSCREEN_MARGIN:
		queue_free()


func _start_falling() -> void:
	_falling = true
	_fall_speed = 0.0
	# Sin colisiones con otros bloques (ni con el sapo): cae atravesando todo.
	collision_layer = 0
	collision_mask = 0
	if _detector != null:
		_detector.set_deferred("monitoring", false)
		_detector.set_deferred("collision_mask", 0)
	queue_redraw()


func is_triggered() -> bool:
	return _triggered


func is_falling() -> bool:
	return _falling


## Desplazamiento horizontal (px enteros, de -2 a 2) durante la vibración.
func shake_offset() -> float:
	if not _triggered or _falling:
		return 0.0
	return roundf(sin(_shake_elapsed * SHAKE_SPEED) * SHAKE_AMPLITUDE)


func _draw() -> void:
	var origin := Vector2(shake_offset() if not _falling else 0.0, 0.0)
	if blackout:
		draw_rect(Rect2(origin, Vector2(TILE, TILE)), Blackout.BLACK)
		return
	var variant := (grid_col * 7 + grid_row * 13) % 3
	var colors: Array = TileArt.block_colors(block_theme, variant)
	draw_rect(Rect2(origin, Vector2(TILE, TILE)), colors[0])
	draw_rect(Rect2(origin, Vector2(TILE, 3.0)), colors[1])
	draw_rect(Rect2(origin + Vector2(0.0, TILE - 3.0), Vector2(TILE, 3.0)), colors[2])
	draw_rect(Rect2(origin + Vector2(0.0, 11.0), Vector2(TILE, 2.0)), colors[3])
	draw_rect(Rect2(origin + Vector2(8.0, 0.0), Vector2(2.0, 11.0)), colors[3])
	draw_rect(Rect2(origin + Vector2(16.0, 13.0), Vector2(2.0, 11.0)), colors[3])
	# Grietas: lo distinguen del bloque normal y avisan de que es frágil.
	var crack := Color("#1c2030")
	draw_rect(Rect2(origin + Vector2(11.0, 3.0), Vector2(2.0, 4.0)), crack)
	draw_rect(Rect2(origin + Vector2(13.0, 7.0), Vector2(2.0, 4.0)), crack)
	draw_rect(Rect2(origin + Vector2(11.0, 11.0), Vector2(2.0, 4.0)), crack)
	draw_rect(Rect2(origin + Vector2(9.0, 15.0), Vector2(2.0, 5.0)), crack)
	draw_rect(Rect2(origin + Vector2(15.0, 9.0), Vector2(3.0, 2.0)), crack)
	draw_rect(Rect2(origin + Vector2(18.0, 11.0), Vector2(2.0, 3.0)), crack)
	draw_rect(Rect2(origin + Vector2(4.0, 18.0), Vector2(3.0, 2.0)), crack)
	draw_rect(Rect2(origin + Vector2(12.0, 4.0), Vector2(1.0, 2.0)), Color("#8f7a55"))
