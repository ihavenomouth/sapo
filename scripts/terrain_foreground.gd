extends Node2D
## Copia en primer plano de parte de los tiles estáticos del mapa. En las
## salas con cascada `a` se coloca por encima de la capa de agua para que los
## muros `#` y las plataformas `=` tapen la cascada al cruzarse con ella.
## Los pinchos `^`/`v`, las puertas `H`, las rocas, las velas `i` y las
## burbujas NO se copian aquí: los pinchos, las rocas y las velas quedan
## detrás del agua (la vela es decoración de fondo), las puertas detrás del
## sapo (para no taparlo al entrar/salir) y las burbujas ya se suben a z=30
## como objetos del mapa.

const TileArt := preload("res://scripts/tile_art.gd")
const FOREGROUND_Z := 30

var _rows: Array = []
var _blackout: bool = false


func setup(rows: Array, blackout: bool = false) -> void:
	_rows = rows.duplicate()
	_blackout = blackout
	z_index = FOREGROUND_Z
	position = Vector2.ZERO
	queue_redraw()


## Símbolos que se redibujan por delante de la cascada: muros y plataformas
## estáticas. Pinchos, puertas, helechos, rocas, velas y burbujas no.
static func is_foreground_symbol(cell: String) -> bool:
	return cell in ["#", "="]


func _draw() -> void:
	for r in range(_rows.size()):
		var row: String = _rows[r]
		for c in range(row.length()):
			var cell: String = row[c]
			if not is_foreground_symbol(cell):
				continue
			match cell:
				"#":
					TileArt.draw_block(self, c, r, _blackout)
				"=":
					TileArt.draw_platform(self, c, r, _blackout)
