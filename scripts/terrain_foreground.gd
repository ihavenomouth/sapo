extends Node2D
## Copia en primer plano de los muros `#` del mapa. En las salas con cascada
## `a` se coloca por encima de la capa de agua para que los muros tapen la
## cascada al cruzarse con ella.
## Las plataformas `=` NO se copian aquí: se quedan en la capa base (z=0),
## detrás de la cascada (z=20) y del sapo (z=10), igual que el resto de
## elementos. Así una plataforma nunca cambia de delante a detrás del agua
## cuando el sapo la alcanza, y tampoco le tapa medio cuerpo en p29.
## Los pinchos `^`/`v`, las puertas `H`, las rocas, las velas `i` y las
## burbujas tampoco se copian: los pinchos, las rocas y las velas quedan
## detrás del agua (la vela es decoración de fondo), las puertas detrás del
## sapo (para no taparlo al entrar/salir) y las burbujas ya se suben a z=30
## como objetos del mapa.

const TileArt := preload("res://scripts/tile_art.gd")
const FOREGROUND_Z := 30

var _rows: Array = []
var _blackout: bool = false
var _block_theme: int = TileArt.BLOCK_THEME_ORIGINAL


func setup(rows: Array, blackout: bool = false, block_theme: int = TileArt.BLOCK_THEME_ORIGINAL) -> void:
	_rows = rows.duplicate()
	_blackout = blackout
	_block_theme = block_theme
	z_index = FOREGROUND_Z
	position = Vector2.ZERO
	queue_redraw()


## Símbolos que se redibujan por delante de la cascada: sólo los muros `#`.
## Plataformas, pinchos, puertas, helechos, rocas, velas y burbujas no.
static func is_foreground_symbol(cell: String) -> bool:
	return cell == "#"


func _draw() -> void:
	for r in range(_rows.size()):
		var row: String = _rows[r]
		for c in range(row.length()):
			var cell: String = row[c]
			if not is_foreground_symbol(cell):
				continue
			match cell:
				"#":
					TileArt.draw_block(self, c, r, _blackout, _block_theme)
