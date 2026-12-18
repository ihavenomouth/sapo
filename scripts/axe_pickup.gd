extends Area2D
## Hacha recogible. Desaparece si ya está en el inventario persistente.

const Icons := preload("res://scripts/icons.gd")

func _ready() -> void:
	if GameState.has_axe:
		queue_free()
		return
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		GameState.collect_axe()
		queue_free()


func _draw() -> void:
	Icons.draw_axe(self, Vector2.ZERO)
