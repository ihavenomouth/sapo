extends StaticBody2D
## Helecho sólido de un tile. Necesita dos hachazos: el primero lo debilita
## (menos frondas) y el segundo lo elimina.

const ScreenShake := preload("res://scripts/screen_shake.gd")
const LeafParticles := preload("res://scripts/leaf_particles.gd")
const Blackout := preload("res://scripts/blackout_style.gd")

const TILE := 24.0
const MAX_HITS := 2
const DARK := Color("#173f22")
const MID := Color("#2f8a3c")
const LIGHT := Color("#54b95a")
const HIGHLIGHT := Color("#8fe07f")

var height_px: float = TILE
var health: int = MAX_HITS
## En mapas "_dark" el helecho es una silueta negra.
var blackout: bool = false

var _variant: int = 0

@onready var _collision: CollisionShape2D = $CollisionShape2D


func configure(new_height: float, variant: int = 0) -> void:
	height_px = new_height
	_variant = variant
	health = MAX_HITS
	var box := RectangleShape2D.new()
	box.size = Vector2(TILE, height_px)
	_collision.shape = box
	_collision.position = Vector2(TILE * 0.5, height_px * 0.5)
	queue_redraw()


func cut() -> void:
	GameState.play_sfx("hit")
	GameState.shake(ScreenShake.FERN_HIT_STRENGTH)
	_spawn_leaf_particles()
	health -= 1
	if health <= 0:
		queue_free()
	else:
		queue_redraw()


func _spawn_leaf_particles() -> void:
	# Las partículas cuelgan del nivel (no del helecho) para que sigan
	# cayendo aunque el segundo hachazo elimine el helecho.
	var burst: Node2D = LeafParticles.new()
	burst.blackout = blackout
	burst.position = position + Vector2(TILE * 0.5, TILE * 0.5)
	get_parent().add_child(burst)


func _draw() -> void:
	var tiles := maxi(1, int(round(height_px / TILE)))
	for i in range(tiles):
		_draw_tile(Vector2(0.0, height_px - float(i + 1) * TILE), (_variant + i) % 2, health <= 1)


func _draw_tile(origin: Vector2, index: int, weakened: bool) -> void:
	# En mapas "_dark" se omite la base verde más oscura (DARK) y las frondas
	# y el tallo se pintan en negro: queda una silueta de helecho de verdad,
	# con huecos entre frondas, en vez de un bloque macizo.
	var base_color := Blackout.BLACK if blackout else DARK
	var mid_color := Blackout.BLACK if blackout else MID
	var light_color := Blackout.BLACK if blackout else LIGHT
	var highlight_color := Blackout.BLACK if blackout else HIGHLIGHT
	if weakened:
		# Aspecto debilitado: silueta más estrecha, frondas cortas y rama rota.
		if not blackout:
			draw_rect(Rect2(origin + Vector2(4.0, 1.0), Vector2(16.0, 23.0)), base_color)
			draw_rect(Rect2(origin + Vector2(2.0, 6.0), Vector2(20.0, 12.0)), base_color)
		_draw_frond(origin, -1.0, Vector2(12.0, 22.0), 3, [mid_color, mid_color, light_color])
		_draw_frond(origin, 1.0, Vector2(12.0, 22.0), 3, [mid_color, light_color, light_color])
		if index % 2 == 0:
			_draw_frond(origin, -1.0, Vector2(12.0, 12.0), 2, [mid_color, light_color])
		else:
			_draw_frond(origin, 1.0, Vector2(12.0, 12.0), 2, [mid_color, light_color])
		# Tallo partido: muñón arriba y tramo inferior.
		draw_rect(Rect2(origin + Vector2(11.0, 0.0), Vector2(2.0, 3.0)), mid_color)
		draw_rect(Rect2(origin + Vector2(11.0, 7.0), Vector2(2.0, 17.0)), mid_color)
		draw_rect(Rect2(origin + Vector2(11.0, 7.0), Vector2(1.0, 17.0)), light_color)
		return

	if not blackout:
		# Silueta de follaje con los bordes festoneados (píxeles gordos).
		draw_rect(Rect2(origin + Vector2(3.0, 0.0), Vector2(18.0, 24.0)), base_color)
		draw_rect(Rect2(origin + Vector2(1.0, 4.0), Vector2(22.0, 16.0)), base_color)

	# Frondas inferiores y superiores, en bloques de 3x3 px.
	_draw_frond(origin, -1.0, Vector2(12.0, 23.0), 5, [mid_color, mid_color, light_color, light_color, highlight_color])
	_draw_frond(origin, 1.0, Vector2(12.0, 23.0), 5, [mid_color, mid_color, light_color, light_color, highlight_color])
	var upper_shift := 0.0 if index % 2 == 0 else 1.0
	_draw_frond(origin, -1.0, Vector2(12.0, 12.0 - upper_shift), 3, [mid_color, light_color, highlight_color])
	_draw_frond(origin, 1.0, Vector2(12.0, 12.0 - upper_shift), 3, [mid_color, light_color, highlight_color])

	# Tallo central con nervio claro.
	draw_rect(Rect2(origin + Vector2(11.0, 0.0), Vector2(2.0, 24.0)), mid_color)
	draw_rect(Rect2(origin + Vector2(11.0, 0.0), Vector2(1.0, 24.0)), light_color)


func _draw_frond(origin: Vector2, dir: float, base: Vector2, steps: int, palette: Array) -> void:
	for i in range(steps):
		var x := base.x + float(i) * 2.0 * dir
		if dir < 0.0:
			x -= 3.0
		var y := base.y - 3.0 - float(i) * 3.0
		draw_rect(Rect2(origin + Vector2(x, y), Vector2(3.0, 3.0)), palette[i])
