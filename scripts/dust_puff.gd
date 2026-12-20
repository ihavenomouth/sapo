extends Node2D
## Pequeña nube de polvo, sólo visual, al arrancar a correr, frenar en seco,
## saltar o aterrizar. Se autodestruye al terminar de desvanecerse.

const LIFETIME := 0.42
const GRAVITY := 24.0
const DRAG := 1.2

## Sesgo horizontal de la nube: las partículas salen en ese sentido.
var bias_x: float = 0.0
## Las caídas fuertes sueltan una nube algo más grande.
var heavy: bool = false

## En mapas "_dark" el polvo también es negro.
var blackout: bool = false

var _particles: Array = []
var _age := 0.0


func _ready() -> void:
	add_to_group("dust_puffs")
	z_index = 9
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var palette := [Color("#b9b2a3"), Color("#d4cdbd"), Color("#ece7da")]
	var count := 7 if heavy else 4
	for i in range(count):
		var side := rng.randf_range(-1.0, 1.0)
		# Si hay sesgo (correr/frenar), la mayoría sale hacia ese lado; si no
		# (salto/aterrizaje), se reparte a ambos lados de los pies.
		var drift := bias_x * rng.randf_range(12.0, 34.0) + side * rng.randf_range(6.0, 18.0)
		var life := rng.randf_range(LIFETIME - 0.12, LIFETIME + 0.06)
		var max_up := 34.0 if heavy else 24.0
		_particles.append({
			"pos": Vector2(rng.randf_range(-5.0, 5.0), rng.randf_range(-2.0, 1.0)),
			"vel": Vector2(drift, -rng.randf_range(8.0, max_up)),
			"age": 0.0,
			"life": life,
			"color": palette[rng.randi() % palette.size()],
			"size": float(rng.randi_range(2, 3 if not heavy else 4)),
			"phase": rng.randf_range(0.0, TAU),
		})


func _process(delta: float) -> void:
	_age += delta
	var any_alive := false
	for p in _particles:
		var age: float = p["age"]
		var life: float = p["life"]
		if age >= life:
			continue
		any_alive = true
		age += delta
		p["age"] = age
		var vel: Vector2 = p["vel"]
		vel.y += GRAVITY * delta
		vel.x -= vel.x * DRAG * delta
		p["vel"] = vel
		var pos: Vector2 = p["pos"]
		pos += vel * delta
		p["pos"] = pos
	if not any_alive:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for p in _particles:
		var age: float = p["age"]
		var life: float = p["life"]
		if age >= life:
			continue
		var t := age / life
		var color: Color = p["color"]
		if blackout:
			color = Color(0.0, 0.0, 0.0, 1.0)
		color.a = clampf(1.0 - t * t, 0.0, 1.0)
		var size: float = p["size"]
		var wobble := sin(_age * 10.0 + float(p["phase"])) * 1.0
		# Bloque principal y brillo superior: una pequeña voluta de polvo.
		var pos := Vector2(p["pos"]) + Vector2(wobble, 0.0)
		draw_rect(Rect2(pos - Vector2(size, size * 0.5), Vector2(size * 2.0, size)), color)
		draw_rect(Rect2(pos - Vector2(size * 0.5, size * 0.75), Vector2(size, size * 0.75)), color)
		if not blackout:
			var light := Color("#fffaf0")
			light.a = color.a * 0.45
			draw_rect(Rect2(pos - Vector2(size * 0.5, size * 0.5), Vector2(size, maxf(1.0, size * 0.35))), light)
