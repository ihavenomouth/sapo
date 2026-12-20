extends Area2D
## Hacha recogible. Desaparece si ya está en el inventario persistente.

const Icons := preload("res://scripts/icons.gd")
const GlowHalo := preload("res://scripts/glow_halo.gd")
const Blackout := preload("res://scripts/blackout_style.gd")

const GLOW_RADIUS := 18.0
const GLOW_COLOR := Color("#ffd166")
const GLOW_PULSE_SPEED := 3.2
const GLOW_PULSE_AMOUNT := 0.14

## En mapas "_dark" sólo la hoja del hacha conserva su color.
var blackout: bool = false


func _ready() -> void:
	if GameState.has_axe:
		queue_free()
		return
	body_entered.connect(_on_body_entered)
	if not blackout:
		_add_glow()


func _add_glow() -> void:
	var glow: Node2D = GlowHalo.new()
	glow.call("configure", GLOW_RADIUS, GLOW_COLOR, GLOW_PULSE_SPEED, GLOW_PULSE_AMOUNT)
	glow.position = Vector2(8.0, 8.0)
	add_child(glow)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		GameState.collect_axe()
		queue_free()


func _draw() -> void:
	Icons.draw_axe(self, Vector2.ZERO, blackout)
