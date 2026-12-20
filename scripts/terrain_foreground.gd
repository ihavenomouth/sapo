extends Node2D
## Copia en primer plano de parte de los tiles estáticos del mapa. En las
## salas con cascada `a` se coloca por encima de la capa de agua para que muros
## `#`, plataformas `=` y velas `i` tapen la cascada al cruzarse con ella.
## Los pinchos `^`/`v`, las puertas `H`, las rocas y las burbujas NO se copian
## aquí: los pinchos y las rocas quedan detrás del agua, las puertas detrás
## del sapo (para no taparlo al entrar/salir) y las burbujas ya se suben a
## z=30 como objetos del mapa.

const TileArt := preload("res://scripts/tile_art.gd")
const FOREGROUND_Z := 30

var _rows: Array = []


func setup(rows: Array) -> void:
	_rows = rows.duplicate()
	z_index = FOREGROUND_Z
	position = Vector2.ZERO
	queue_redraw()


## Símbolos que se redibujan por delante de la cascada: muros, plataformas
## estáticas y velas. Los pinchos, puertas, helechos, rocas y burbujas no.
static func is_foreground_symbol(cell: String) -> bool:
	return cell in ["#", "=", "i"]


func _draw() -> void:
	for r in range(_rows.size()):
		var row: String = _rows[r]
		for c in range(row.length()):
			var cell: String = row[c]
			if not is_foreground_symbol(cell):
				continue
			match cell:
				"#":
					TileArt.draw_block(self, c, r)
				"=":
					TileArt.draw_platform(self, c, r)
				"i":
					TileArt.draw_candle(self, c, r)
