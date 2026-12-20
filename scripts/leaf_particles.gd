extends Node2D
## Hojas pixeladas que saltan al golpear un helecho con el hacha.
## Se autodestruye cuando todas han caído y su vida llega a cero.

const COUNT := 8
const GRAVITY := 460.0
const DRAG := 1.4

## En mapas "_dark" las hojas también son negras.
var blackout: bool = false

var _particles: Array = []
var _age := 0.0


func _ready() -> void:
	add_to_group("leaf_particles")
	z_index = 11
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var palette := [Color("#2f8a3c"), Color("#54b95a"), Color("#8fe07f"), Color("#173f22")]
	for i in range(COUNT):
		var angle := rng.randf_range(-PI * 0.85, -PI * 0.15)
		var speed := rng.randf_range(45.0, 115.0)
		_particles.append({
			"pos": Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-4.0, 4.0)),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"age": 0.0,
			"life": rng.randf_range(0.45, 0.8),
			"color": palette[rng.randi() % palette.size()],
			"size": 3.0 if rng.randf() < 0.65 else 2.0,
			"phase": rng.randf_range(0.0, TAU),
		})


func _process(delta: float) -> void:
	_age += delta
	var any_alive := false
	for p in _particles:
		var age: float = p["age"]
		if age >= p["life"]:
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
		var wobble := sin(_age * 12.0 + float(p["phase"])) * 1.5
		draw_rect(Rect2(Vector2(p["pos"]) + Vector2(wobble, 0.0), Vector2(size, size)), color)
