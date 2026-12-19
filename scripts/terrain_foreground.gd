extends Node2D
## Copia en primer plano de los tiles estáticos del mapa. En las salas con
## cascada `a` se coloca por encima de la capa de agua para que muros `#`,
## plataformas `=`, pinchos y puertas `H` tapen la cascada al cruzarse con ella.

const TileArt := preload("res://scripts/tile_art.gd")
const FOREGROUND_Z := 30

var _rows: Array = []


func setup(rows: Array) -> void:
	_rows = rows.duplicate()
	z_index = FOREGROUND_Z
	position = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	for r in range(_rows.size()):
		var row: String = _rows[r]
		for c in range(row.length()):
			TileArt.draw_tile(self, row[c], c, r)
