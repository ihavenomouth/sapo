extends RefCounted
## Estilo de las salas cuyo identificador termina en "_dark" (Lote 11).
## Todos los elementos del mapa se dibujan en negro puro; sólo conservan su
## color los ojos del sapo, la hoja del hacha, las llaves, las cancelas y los
## ojos y colmillos de los murciélagos.

const BLACK := Color(0.0, 0.0, 0.0, 1.0)


## True si el mapa debe usar el estilo de silueta negra.
static func is_blackout_level(level_id: String) -> bool:
	return level_id.ends_with("_dark")


## Devuelve el color original o su versión negra conservando el alfa.
static func color(value: Color, blackout: bool) -> Color:
	if not blackout:
		return value
	return Color(0.0, 0.0, 0.0, value.a)
