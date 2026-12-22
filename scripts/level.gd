extends Node2D
## Construye una pantalla a partir de su mapa ASCII.
## Cada carácter es un tile de 24x24 px.

signal exit_reached(rows: Vector2i, side: String)
signal player_died
signal frog_spawned(frog: CharacterBody2D)

const TILE := 24
## Altura extra de colisión por encima de un muro `#` de la fila 0: actúa
## como si la columna continuara hacia arriba y no se pueda saltar ni salir
## por encima del nivel.
const CEILING_EXTENSION_HEIGHT := 480.0
## Opacidad del velo de las salas oscuras (0 = sin oscurecer, 1 = negro total).
const DARK_OVERLAY_ALPHA := 0.80
const FROG_SCENE := preload("res://scenes/frog.tscn")
const FERN_SCENE := preload("res://scenes/fern.tscn")
const AXE_SCENE := preload("res://scenes/axe_pickup.tscn")
const KEY_SCENE := preload("res://scenes/key_pickup.tscn")
const LOCK_SCENE := preload("res://scenes/lock.tscn")
const ROCK_SCENE := preload("res://scenes/rock.tscn")
const BAT_SCENE := preload("res://scenes/bat.tscn")
const WASP_SCRIPT := preload("res://scripts/wasp.gd")
const HEDGEHOG_SCRIPT := preload("res://scripts/hedgehog.gd")
const FISH_SCRIPT := preload("res://scripts/fish.gd")
const MOVING_PLATFORM_SCRIPT := preload("res://scripts/moving_platform.gd")
const BUBBLE_TILE_SCRIPT := preload("res://scripts/bubble_tile.gd")
const FIRE_TOTEM_SCRIPT := preload("res://scripts/fire_totem.gd")
const SNAIL_SCRIPT := preload("res://scripts/snail.gd")
const FALLING_BLOCK_SCRIPT := preload("res://scripts/falling_block.gd")
const LIGHTING_LAYER_SCRIPT := preload("res://scripts/lighting_layer.gd")
const FIREFLY_SCRIPT := preload("res://scripts/firefly.gd")
const PARALLAX_BACKDROP_SCRIPT := preload("res://scripts/parallax_backdrop.gd")
const AMBIENT_DECOR_SCRIPT := preload("res://scripts/ambient_decor.gd")
const EXIT_LIGHT_SCRIPT := preload("res://scripts/exit_light.gd")
const Blackout := preload("res://scripts/blackout_style.gd")
const TileArt := preload("res://scripts/tile_art.gd")

# # muro
# ~ helecho (fern)
# . nada (con espacios en blanco --> habitación oscura)
# H puerta
# A Hacha
# S posición inicial
# = plataforma
# - recorrido de plataforma móvil (cada tramo contiguo = una plataforma)
# O burbuja traspasable que hace saltar al sapo
# o roca
# ^ v pincho
# v pincho hacia abajo (desde el techo)
# K llave
# L puerta

# B murciélago rojo
# b murciélago morado
# V avispa que apunta al sapo y se lanza al acercarse
# * erizo invencible que patrulla por los bloques sin caerse
# p pez que salta desde debajo del mapa (la fila marca el punto más alto)
# < tótem escupefuego que mira/dispara a la izquierda
# > tótem escupefuego que mira/dispara a la derecha
# T bloque frágil: vibra al pisarlo y cae atravesando bloques
# I cabeza y C caparazón del caracol final (I = 2 tiles, C = 4 tiles en 2x2)
# i vela / candelabro de fondo (sin colisión): ilumina en radio de 3 tiles con luz cálida
# l luciérnaga traspasable: huye del sapo y vuelve a su celda; luz fría de 1,5 tiles

## Mapas cargados desde res://maps.txt (texto plano editable con cualquier
## editor). Cada sección [id] contiene sus 9 filas; el orden de las secciones
## define el orden de la mazmorra y los enlaces entre pantallas.
const MAPS_FILE := "res://maps.txt"
static var MAPS: Dictionary = load_maps()


## Lee los mapas de res://maps.txt. El formato es intencionadamente sencillo:
## una cabecera [id] y debajo sus filas tal cual; las líneas que empiezan por
## ";" son comentarios y las líneas vacías se ignoran. Así se pueden editar
## con cualquier editor de texto sin abrir Godot.
static func load_maps() -> Dictionary:
	if not FileAccess.file_exists(MAPS_FILE):
		push_error("No se encuentra el fichero de mapas: %s" % MAPS_FILE)
		return {}
	var file := FileAccess.open(MAPS_FILE, FileAccess.READ)
	if file == null:
		push_error("No se puede abrir el fichero de mapas: %s" % MAPS_FILE)
		return {}
	var maps := parse_maps_text(file.get_as_text())
	if maps.is_empty():
		push_error("El fichero de mapas %s no contiene ninguna pantalla válida" % MAPS_FILE)
	return maps


## Parser puro (sin acceso a disco) para poder probarlo con textos sintéticos.
static func parse_maps_text(text: String) -> Dictionary:
	var maps: Dictionary = {}
	var current_id := ""
	var current_rows: Array = []
	var normalized := text.replace("\r\n", "\n").replace("\r", "\n")
	for raw_line in normalized.split("\n"):
		var line: String = raw_line
		var trimmed := line.strip_edges()
		if trimmed.begins_with(";") or trimmed.begins_with("//"):
			continue
		if trimmed.begins_with("[") and trimmed.ends_with("]"):
			_store_map(maps, current_id, current_rows)
			current_id = trimmed.substr(1, trimmed.length() - 2).strip_edges()
			current_rows = []
			continue
		if current_id == "" or trimmed == "":
			continue
		# Las filas conservan espacios iniciales/finales: son tiles de sala
		# oscura o huecos significativos del mapa.
		current_rows.append(line)
	_store_map(maps, current_id, current_rows)
	return maps


static func _store_map(maps: Dictionary, map_id: String, rows: Array) -> void:
	if map_id == "" or rows.is_empty():
		return
	if maps.has(map_id):
		push_error("Mapa duplicado en %s: %s" % [MAPS_FILE, map_id])
	maps[map_id] = rows.duplicate()

@export var level_id: String = "p1"

# Se rellenan antes de añadir la escena al árbol cuando se entra por un borde.
var entry_side: String = ""
var entry_rows := Vector2i(-1, -1)
## Zonas de salida de esta pantalla, declaradas por game.gd a partir de sus
## enlaces (así las salidas ocultas sin H también funcionan y no hay que
## duplicar la información en el mapa).
var exit_zones: Array = []

var _frog: CharacterBody2D
var _start_position := Vector2.ZERO
## True si el mapa trae el marcador S (posición inicial explícita).
var _has_start_marker: bool = false
## Contador de murciélagos morados `b` de esta pantalla (para alternar
## comportamiento entre impares y pares).
var _purple_bat_count: int = 0
## Contador de tótems `<` / `>` de esta pantalla (los pares disparan antes).
var _totem_count: int = 0
## Contador de peces `p` de esta pantalla (fija su periodo 3/4/5 s).
var _fish_count: int = 0
## Contador de rocas `o` de esta pantalla (las pares usan otra variante).
var _rock_count: int = 0
## True si el mapa tiene velas `i` o luciérnagas `l`: añade la capa de luz.
var _has_lighting: bool = false
## Estilo de silueta negra para los mapas cuyo id termina en "_dark".
var _blackout: bool = false
## Posición de esta pantalla dentro de MAPS y tema de piedra de sus muros.
var _ordinal: int = -1
var _block_theme: int = TileArt.BLOCK_THEME_ORIGINAL
## Material del velo oscuro para actualizar la luz suave que rodea al sapo.
var _dark_overlay_material: ShaderMaterial
var _backdrop: Node2D
var _rows: Array = []
## Mapa alternativo para pruebas aisladas: si no está vacío, sustituye a
## MAPS[level_id] sin tocar los mapas del juego.
var map_override: Array = []
## Salidas activas: la del lado por el que se entra queda desarmada hasta que
## el sapo sale de su zona, para poder aparecer en el dintel sin rebotar.
const EXIT_ZONE_WIDTH := 8.0
const SCREEN_WIDTH := 384.0
# Caja de colisión del sapo respecto al origen del nodo (16 px centrados en x=12).
const FROG_AABB_LEFT := 4.0
const FROG_AABB_RIGHT := 20.0
var _exit_armed := {"left": true, "right": true}


func _ready() -> void:
	add_to_group("level")
	_exit_armed = {
		"left": entry_side != "left",
		"right": entry_side != "right",
	}
	_build()
	_add_parallax_backdrop()
	_add_ambient_decor()
	if not _blackout:
		if is_dark_map(_rows):
			_add_dark_overlay()
		if _has_lighting:
			_add_lighting_layer()
	_add_exit_light()
	queue_redraw()


func _draw() -> void:
	# El fondo opaco y el micro-parallax los pinta ParallaxBackdrop (z=-20).
	# Sólo se dibuja el color base aquí si por alguna razón faltara la capa.
	if _backdrop == null:
		draw_rect(Rect2(0.0, 0.0, 384.0, 216.0), Color("#0a0d16"))

	if _rows.is_empty():
		return

	for r in range(_rows.size()):
		var row: String = _rows[r]
		for c in range(row.length()):
			match row[c]:
				"#":
					_draw_block(c, r)
				"=":
					_draw_platform(c, r)
				"^":
					_draw_pit(c, r)
				"v":
					_draw_ceiling_pit(c, r)
				"H":
					_draw_door(c, r)
				"i":
					_draw_candle(c, r)


func _draw_block(c: int, r: int) -> void:
	TileArt.draw_block(self, c, r, _blackout, _block_theme)


func _draw_platform(c: int, r: int) -> void:
	TileArt.draw_platform(self, c, r, _blackout)


func _draw_pit(c: int, r: int) -> void:
	TileArt.draw_pit(self, c, r, _blackout)


func _draw_ceiling_pit(c: int, r: int) -> void:
	TileArt.draw_ceiling_pit(self, c, r, _blackout)


func _draw_door(c: int, r: int) -> void:
	TileArt.draw_door(self, c, r, _blackout)


func _draw_candle(c: int, r: int) -> void:
	# En mapas "_dark" el candelabro se dibuja como silueta negra.
	TileArt.draw_candle(self, c, r, _blackout)


func _build() -> void:
	var rows: Array = MAPS.get(level_id, [])
	if not map_override.is_empty():
		rows = map_override
	if rows.is_empty():
		push_error("Mapa no encontrado: %s" % level_id)
		return
	_rows = rows
	_blackout = is_blackout_level(level_id)
	_ordinal = MAPS.keys().find(level_id)
	_block_theme = TileArt.block_theme_for_ordinal(_ordinal)
	_has_lighting = LIGHTING_LAYER_SCRIPT.has_lights(rows)
	_has_start_marker = false
	_rock_count = 0
	_fish_count = 0

	var solids := StaticBody2D.new()
	solids.name = "Solids"
	solids.collision_layer = 1
	solids.collision_mask = 0
	add_child(solids)

	var one_way := StaticBody2D.new()
	one_way.name = "OneWayPlatforms"
	one_way.collision_layer = 2
	one_way.collision_mask = 0
	add_child(one_way)

	var hazards := Area2D.new()
	hazards.name = "Hazards"
	hazards.collision_layer = 0
	hazards.collision_mask = 4
	add_child(hazards)
	hazards.body_entered.connect(_on_hazard_body_entered)

	for r in range(rows.size()):
		var row: String = rows[r]
		for c in range(row.length()):
			match row[c]:
				"#":
					_add_box(solids, c, r)
					if r == 0 and extends_ceiling(rows, c):
						_add_ceiling_box(solids, c)
				"=":
					_add_box(one_way, c, r, true)
				"^":
					# Caja algo encogida: evita falsos roces con el sapo al
					# borde de un hueco mientras la pantalla se desliza.
					_add_box(hazards, c, r, false, 20.0)
				"v":
					_add_box(hazards, c, r, false, 20.0)
				"O":
					_spawn_bubble(c, r)
				"S":
					_start_position = Vector2(c * TILE, r * TILE)
					_has_start_marker = true
				"A":
					_spawn_axe(c, r)
				"K":
					_spawn_key(c, r)
				"L":
					_spawn_lock(c, r)
				"o":
					_spawn_rock(c, r)
				"B":
					_spawn_bat(c, r, 0)
				"b":
					_spawn_bat(c, r, 1)
				"V":
					_spawn_wasp(c, r)
				"*":
					_spawn_hedgehog(c, r)
				"p":
					_spawn_fish(c, r)
				"<", ">":
					_spawn_totem(c, r, row[c])
				"T":
					_spawn_falling_block(c, r)
				"I", "C":
					# El caracol se crea entero una sola vez por grupo de I/C.
					pass
				"i", "l":
					# La vela `i` es decoración de fondo sin colisión y la
					# luciérnaga `l` se crea aparte (abajo).
					pass
				"~":
					pass

	_spawn_snails(rows)
	_spawn_fireflies(rows)
	_spawn_moving_platforms(rows)
	_spawn_ferns(rows)
	_spawn_exits()
	_spawn_frog()
	_frog.set_dark_room(is_dark_map(_rows) and not _blackout)


func _add_box(body: Node2D, c: int, r: int, is_one_way: bool = false, box_size: float = float(TILE)) -> void:
	var collision := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(box_size, box_size)
	collision.shape = box
	collision.position = Vector2(c * TILE + TILE * 0.5, r * TILE + TILE * 0.5)
	collision.one_way_collision = is_one_way
	body.add_child(collision)


## Columna sólida invisible que prolonga hacia arriba un `#` de la fila 0.
## Se solapa con el tile para no dejar rendijas entre ambas cajas.
func _add_ceiling_box(body: Node2D, c: int) -> void:
	var collision := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(float(TILE), CEILING_EXTENSION_HEIGHT + float(TILE))
	collision.shape = box
	collision.position = Vector2(c * TILE + TILE * 0.5, (float(TILE) - CEILING_EXTENSION_HEIGHT) * 0.5)
	body.add_child(collision)


## True si la casilla (fila 0, columna c) es un muro `#` que debe prolongarse
## hacia arriba. Se usa también en las pruebas con mapas sintéticos.
static func extends_ceiling(rows: Array, c: int) -> bool:
	if rows.is_empty():
		return false
	var top_row: String = rows[0]
	return c >= 0 and c < top_row.length() and top_row[c] == "#"


## Agrupa las casillas `I` (cabeza) y `C` (caparazón) conectadas en un mismo
## caracol. Devuelve un diccionario por caracol con su celda origen (esquina
## superior izquierda del bloque), la orientación (`-1` si la cabeza está a la
## izquierda; `+1` si está a la derecha) y las celdas de cabeza y caparazón.
static func snail_spawns(rows: Array) -> Array:
	var visited := {}
	var spawns: Array = []
	var neighbors := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for r in range(rows.size()):
		var row: String = rows[r]
		for c in range(row.length()):
			if row[c] != "I" and row[c] != "C":
				continue
			var start := Vector2i(c, r)
			if visited.has(start):
				continue
			var stack: Array = [start]
			visited[start] = true
			var cells: Array = []
			var head_cells: Array = []
			var shell_cells: Array = []
			while not stack.is_empty():
				var current: Vector2i = stack.pop_back()
				cells.append(current)
				if rows[current.y][current.x] == "I":
					head_cells.append(current)
				else:
					shell_cells.append(current)
				for offset_value in neighbors:
					var next: Vector2i = current + offset_value
					if next.x < 0 or next.x >= 16 or next.y < 0 or next.y >= rows.size():
						continue
					var next_row: String = rows[next.y]
					if next.x >= next_row.length() or not (next_row[next.x] in ["I", "C"]):
						continue
					if visited.has(next):
						continue
					visited[next] = true
					stack.append(next)
			if head_cells.is_empty() or shell_cells.is_empty():
				continue
			var min_col := 16
			var max_col := -1
			var min_row := rows.size()
			var max_row := -1
			var head_x_sum := 0.0
			var shell_x_sum := 0.0
			for cell_value in cells:
				var cell: Vector2i = cell_value
				min_col = mini(min_col, cell.x)
				max_col = maxi(max_col, cell.x)
				min_row = mini(min_row, cell.y)
				max_row = maxi(max_row, cell.y)
				if rows[cell.y][cell.x] == "I":
					head_x_sum += float(cell.x)
				else:
					shell_x_sum += float(cell.x)
			var head_center_x := head_x_sum / float(head_cells.size())
			var shell_center_x := shell_x_sum / float(shell_cells.size())
			spawns.append({
				"origin": Vector2i(min_col, min_row),
				"facing": -1 if head_center_x < shell_center_x else 1,
				"cells": cells,
				"head_cells": head_cells,
				"shell_cells": shell_cells,
				"width": max_col - min_col + 1,
				"height": max_row - min_row + 1,
			})
	spawns.sort_custom(func(a, b):
		var oa: Vector2i = a["origin"]
		var ob: Vector2i = b["origin"]
		if oa.y != ob.y:
			return oa.y < ob.y
		return oa.x < ob.x
	)
	return spawns


func _spawn_snails(rows: Array) -> void:
	for spawn in snail_spawns(rows):
		var origin: Vector2i = spawn["origin"]
		var snail: Area2D = SNAIL_SCRIPT.new()
		snail.blackout = _blackout
		snail.dark_room = is_dark_map(_rows) and not _blackout
		snail.configure(origin.x, origin.y, int(spawn["facing"]), level_id)
		add_child(snail)


func _spawn_fireflies(rows: Array) -> void:
	for cell_value in LIGHTING_LAYER_SCRIPT.firefly_cells(rows):
		var cell: Vector2i = cell_value
		_spawn_firefly(cell.x, cell.y)


func _spawn_firefly(c: int, r: int) -> void:
	# En mapas "_dark" la luciérnaga se ve como silueta negra y sin luz.
	var firefly: Node2D = FIREFLY_SCRIPT.new()
	firefly.blackout = _blackout
	firefly.configure(c, r)
	add_child(firefly)


func _spawn_moving_platforms(rows: Array) -> void:
	for run in platform_runs(rows):
		var platform: AnimatableBody2D = MOVING_PLATFORM_SCRIPT.new()
		platform.blackout = _blackout
		platform.setup(run["start"], run["row"], run["length"])
		add_child(platform)


func _spawn_bubble(c: int, r: int) -> void:
	var bubble: Area2D = BUBBLE_TILE_SCRIPT.new()
	bubble.blackout = _blackout
	bubble.dark_room = is_dark_map(_rows) and not _blackout
	bubble.position = Vector2(c * TILE, r * TILE)
	add_child(bubble)


## Los mapas cuyo id termina en "_dark" usan el estilo de silueta negra.
static func is_blackout_level(id: String) -> bool:
	return Blackout.is_blackout_level(id)


## Una sala es oscura cuando usa espacios ` ` como casillas vacías en lugar de
## puntos `.`: debe haber espacios y ningún punto.
static func is_dark_map(rows: Array) -> bool:
	var has_space := false
	var has_dot := false
	for r in rows:
		var text: String = r
		if text.contains(" "):
			has_space = true
		if text.contains("."):
			has_dot = true
	return has_space and not has_dot


func _add_parallax_backdrop() -> void:
	# Fondo con micro-parallax y polvo flotante en z=-20, detrás de los tiles.
	_backdrop = PARALLAX_BACKDROP_SCRIPT.new()
	_backdrop.name = "ParallaxBackdrop"
	_backdrop.call("setup", _rows, is_dark_map(_rows), _blackout)
	add_child(_backdrop)


func _add_ambient_decor() -> void:
	# Adornos sin colisión (gotas, telarañas, bichillos y haces de luz). En
	# mapas "_dark" no se añaden para no romper la silueta negra.
	if _blackout or _rows.is_empty():
		return
	var decor: Node2D = AMBIENT_DECOR_SCRIPT.new()
	decor.name = "AmbientDecor"
	decor.call("setup", _rows, _ordinal, is_dark_map(_rows), _blackout)
	add_child(decor)


func _add_exit_light() -> void:
	# La última pantalla de MAPS recibe luz cálida del exterior por su salida
	# derecha (la que lleva al FIN). Se deriva del propio diccionario para que
	# añadir o mover mapas no obligue a tocar nada. En `_dark` se omite para
	# conservar la silueta negra.
	if _rows.is_empty() or _blackout:
		return
	var last_id: String = EXIT_LIGHT_SCRIPT.last_map_id(MAPS)
	if level_id != last_id:
		return
	var bands: Array = EXIT_LIGHT_SCRIPT.final_exit_bands(_rows, exit_zones, true)
	if bands.is_empty():
		return
	var light: Node2D = EXIT_LIGHT_SCRIPT.new()
	light.name = "ExitLight"
	light.call("setup", _rows, bands, is_dark_map(_rows))
	add_child(light)


func _add_lighting_layer() -> void:
	# La luz va en z=60, por encima de tiles, entidades y velo oscuro (z=50),
	# pero por debajo del HUD y los fundidos (CanvasLayer).
	var layer: Node2D = LIGHTING_LAYER_SCRIPT.new()
	layer.name = "LightingLayer"
	layer.setup(_rows)
	add_child(layer)


func _add_dark_overlay() -> void:
	# Velo oscuro semitransparente por encima de todo el nivel (pero por debajo
	# del HUD y los fundidos, que van en CanvasLayer): se intuye la sala.
	var overlay := ColorRect.new()
	overlay.name = "DarkOverlay"
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(SCREEN_WIDTH, float(TILE * 9))
	overlay.color = Color(0.01, 0.01, 0.04, DARK_OVERLAY_ALPHA)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 50
	# El velo siempre usa su shader: abre huecos en las zonas de velas y
	# luciérnagas (si las hay) y también deja un hueco suave alrededor del
	# sapo para que se vea más claro y aclare un poco el fondo que pisa.
	_dark_overlay_material = LIGHTING_LAYER_SCRIPT.make_dark_overlay_material(DARK_OVERLAY_ALPHA)
	overlay.material = _dark_overlay_material
	add_child(overlay)
	_update_dark_overlay_frog()


## Mantiene el hueco de luz del sapo centrado en él mientras se mueve y lo
## apaga durante la muerte. Sólo existe en salas oscuras normales (_dark no
## lleva velo).
func _update_dark_overlay_frog() -> void:
	if _dark_overlay_material == null:
		return
	if _frog == null or _blackout:
		_dark_overlay_material.set_shader_parameter("frog_active", 0.0)
		return
	_dark_overlay_material.set_shader_parameter("frog_pos", _frog.position + Vector2(12.0, 12.0))
	_dark_overlay_material.set_shader_parameter("frog_active", 1.0 if _frog.alive and _frog.active else 0.0)


func _spawn_ferns(rows: Array) -> void:
	# Un helecho por tile `~` (cada uno se golpea y elimina por separado).
	for r in range(rows.size()):
		var row: String = rows[r]
		for c in range(16):
			if c >= row.length() or row[c] != "~":
				continue
			var fern: StaticBody2D = FERN_SCENE.instantiate()
			fern.blackout = _blackout
			fern.collision_layer = 1
			fern.collision_mask = 0
			fern.position = Vector2(c * TILE, r * TILE)
			fern.add_to_group("ferns")
			add_child(fern)
			fern.configure(float(TILE), r % 2)


func _spawn_axe(c: int, r: int) -> void:
	if GameState.has_axe:
		return
	var axe: Area2D = AXE_SCENE.instantiate()
	axe.blackout = _blackout
	axe.collision_layer = 0
	axe.collision_mask = 4
	axe.position = Vector2(c * TILE + 4.0, r * TILE + 4.0)
	add_child(axe)


func _spawn_key(c: int, r: int) -> void:
	# Si ya llevas una llave o la de esta celda se recogió antes en la partida,
	# no vuelve a aparecer (aunque ya se haya gastado en una cancela).
	if GameState.has_key or GameState.is_key_collected(level_id, Vector2i(c, r)):
		return
	var key: Area2D = KEY_SCENE.instantiate()
	key.blackout = _blackout
	key.dark_room = is_dark_map(_rows) and not _blackout
	key.key_id = GameState.lock_key(level_id, Vector2i(c, r))
	key.collision_layer = 0
	key.collision_mask = 4
	key.position = Vector2(c * TILE, r * TILE)
	add_child(key)


func _spawn_lock(c: int, r: int) -> void:
	# Si la cancela ya se abrió antes en esta partida, no se vuelve a crear.
	if GameState.is_lock_open(level_id, Vector2i(c, r)):
		return
	var lock: Node2D = LOCK_SCENE.instantiate()
	lock.level_id = level_id
	lock.position = Vector2(c * TILE, r * TILE)
	lock.has_above = r > 0 and rows_at(r - 1, c) == "L"
	lock.has_below = rows_at(r + 1, c) == "L"
	lock.seal_top = r == 0
	add_child(lock)


## Variante de una roca según su orden de aparición en el mapa (1-based):
## las pares (2, 4, 6...) usan la variante 1 y las impares la 0.
static func rock_variant_for_order(order: int) -> int:
	return 1 if order > 0 and order % 2 == 0 else 0


func _spawn_rock(c: int, r: int) -> void:
	_rock_count += 1
	var rock: Node2D = ROCK_SCENE.instantiate()
	rock.variant = rock_variant_for_order(_rock_count)
	rock.blackout = _blackout
	rock.position = Vector2(c * TILE, r * TILE)
	add_child(rock)


func _spawn_bat(c: int, r: int, variant: int) -> void:
	var bat: Area2D = BAT_SCENE.instantiate()
	bat.blackout = _blackout
	bat.position = Vector2(c * TILE, r * TILE)
	bat.variant = variant
	if variant == 1:
		_purple_bat_count += 1
		bat.b_index = _purple_bat_count
	add_child(bat)


func _spawn_wasp(c: int, r: int) -> void:
	var wasp: Area2D = WASP_SCRIPT.new()
	wasp.blackout = _blackout
	wasp.position = Vector2(c * TILE, r * TILE)
	add_child(wasp)


func _spawn_hedgehog(c: int, r: int) -> void:
	var hedgehog: Area2D = HEDGEHOG_SCRIPT.new()
	hedgehog.blackout = _blackout
	hedgehog.configure(c, r, _rows)
	add_child(hedgehog)


func _spawn_fish(c: int, r: int) -> void:
	_fish_count += 1
	var fish: Area2D = FISH_SCRIPT.new()
	fish.blackout = _blackout
	fish.configure(c, r, _fish_count)
	add_child(fish)


func _spawn_totem(c: int, r: int, symbol: String) -> void:
	_totem_count += 1
	var totem: StaticBody2D = FIRE_TOTEM_SCRIPT.new()
	totem.blackout = _blackout
	totem.configure(c, r, 1 if symbol == ">" else -1, _totem_count)
	add_child(totem)


func _spawn_falling_block(c: int, r: int) -> void:
	var block: StaticBody2D = FALLING_BLOCK_SCRIPT.new()
	block.blackout = _blackout
	block.block_theme = _block_theme
	block.configure(c, r)
	add_child(block)


func _spawn_exits() -> void:
	for zone in exit_zones:
		var side: String = zone["side"]
		var rows_span: Vector2i = zone["rows"]
		var start: int = rows_span.x
		var run: int = rows_span.y - rows_span.x + 1
		var c := 0 if side == "left" else 15
		var area := Area2D.new()
		area.name = "Exit"
		area.collision_layer = 0
		area.collision_mask = 4
		var collision := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		# Zona estrecha pegada al borde para no activar la salida antes
		# de tiempo al aparecer en el dintel.
		box.size = Vector2(EXIT_ZONE_WIDTH, run * TILE)
		collision.shape = box
		collision.position = Vector2(EXIT_ZONE_WIDTH * 0.5 if c == 0 else SCREEN_WIDTH - EXIT_ZONE_WIDTH * 0.5, start * TILE + run * TILE * 0.5)
		area.add_child(collision)
		add_child(area)
		area.body_entered.connect(_on_exit_body_entered.bind(rows_span, side))
		area.body_exited.connect(_on_exit_body_exited.bind(side))


func _spawn_frog() -> void:
	_frog = FROG_SCENE.instantiate()
	_frog.blackout = _blackout
	if entry_side != "":
		_frog.position = _entry_position()
	elif _has_start_marker:
		_frog.position = _start_position
	else:
		# Arranque directo (START_LEVEL) en un mapa sin S: posición por defecto
		# junto a la primera puerta H.
		_frog.position = default_start_position(_rows)
	add_child(_frog)
	_frog.died.connect(_on_frog_died)
	frog_spawned.emit(_frog)


func _entry_position() -> Vector2:
	# Atajo T sin puertas visibles: a ras de suelo.
	if entry_side == "ground":
		return ground_spawn_position(_rows)
	# Aparecer en el dintel: la columna de la puerta (0 o 15) en la fila baja
	# del hueco de entrada. La salida de ese lado está desarmada hasta salir.
	var col := 0 if entry_side == "left" else 15
	for rr in [entry_rows.y, entry_rows.x]:
		if rr < 0:
			continue
		if _is_free_cell(rows_at(rr, col)) and _is_support_cell(rows_at(rr + 1, col)):
			return Vector2(float(col * TILE), float(rr * TILE))

	# Si el dintel está tapado (p. ej. la salida oculta tras helechos de P6),
	# aparecer en la primera casilla libre con suelo hacia dentro.
	for rr in [entry_rows.y, entry_rows.x]:
		if rr < 0:
			continue
		for offset in range(1, 16):
			var c := col + (offset if col == 0 else -offset)
			if c < 0 or c > 15:
				break
			if _is_free_cell(rows_at(rr, c)) and _is_support_cell(rows_at(rr + 1, c)):
				return Vector2(float(c * TILE), float(rr * TILE))

	return Vector2(float(col * TILE), float(maxi(entry_rows.y, 0) * TILE))


static func first_h_entry(rows: Array) -> Dictionary:
	# Prioridad para el atajo T:
	# 1) puerta H más arriba de la primera columna (columna 0),
	# 2) si no hay, puerta H más arriba de la última columna (columna 15),
	# 3) si ambas están ocultas (sin H), primera casilla libre a ras de suelo.
	for col in [0, 15]:
		for r in range(rows.size()):
			var row: String = rows[r]
			if col >= row.length() or row[col] != "H":
				continue
			# Banda vertical completa de H a la que pertenece esta puerta.
			var start := r
			while start > 0:
				var above: String = rows[start - 1]
				if col >= above.length() or above[col] != "H":
					break
				start -= 1
			var finish := r
			while finish + 1 < rows.size():
				var below: String = rows[finish + 1]
				if col >= below.length() or below[col] != "H":
					break
				finish += 1
			return {"side": "left" if col == 0 else "right", "rows": Vector2i(start, finish)}
	return {"side": "ground", "rows": Vector2i(-1, -1)}


## True si la casilla (c, r) es un sitio válido para aparecer: libre y con
## suelo justo debajo.
static func _spawn_cell_ok(rows: Array, c: int, r: int) -> bool:
	if r < 0 or r >= rows.size() or c < 0 or c >= 16:
		return false
	var row: String = rows[r]
	var cell: String = row[c] if c < row.length() else "#"
	if cell in ["#", "~", "o", "L", "=", "^", "-", "v", "<", ">", "T", "I", "C"]:
		return false
	if r + 1 >= rows.size():
		return false
	var below_row: String = rows[r + 1]
	var below: String = below_row[c] if c < below_row.length() else "#"
	return below in ["#", "=", "o", "<", ">", "T"]


## Posición inicial por defecto cuando el mapa no tiene marcador S (por
## ejemplo al arrancar directamente en START_LEVEL): la primera columna en
## el primer hueco H, en su fila baja (pisando el umbral). Si esa casilla
## estuviera ocupada, se usa la misma fila en la siguiente columna hacia
## dentro. Si no hay puertas H visibles, la primera casilla libre a ras de suelo.
static func default_start_position(rows: Array) -> Vector2:
	if rows.is_empty():
		return Vector2.ZERO
	var info: Dictionary = first_h_entry(rows)
	var side: String = info["side"]
	var band: Vector2i = info["rows"]
	if side == "ground":
		return ground_spawn_position(rows)
	var col := 0 if side == "left" else 15
	var step := 1 if side == "left" else -1
	# Primero la fila baja del hueco H; si no, la alta.
	for rr in [band.y, band.x]:
		for offset in range(0, 16):
			var c := col + step * offset
			if _spawn_cell_ok(rows, c, rr):
				return Vector2(float(c * TILE), float(rr * TILE))
	return ground_spawn_position(rows)


static func ground_spawn_position(rows: Array) -> Vector2:
	# Sin puertas H visibles en los bordes: primera casilla libre con suelo
	# en la fila de a ras de suelo (la inmediata encima del suelo).
	if rows.size() < 2:
		return Vector2.ZERO
	var ground_row := rows.size() - 2
	var row: String = rows[ground_row]
	var below: String = rows[ground_row + 1]
	for c in range(row.length()):
		var cell := row[c]
		if cell in ["#", "~", "o", "L", "=", "^", "-", "v", "<", ">", "T", "I", "C"]:
			continue
		if c < below.length() and below[c] in ["#", "=", "o", "<", ">", "T"]:
			return Vector2(float(c * TILE), float(ground_row * TILE))
	return Vector2(0.0, float(ground_row * TILE))


## Localiza los tramos horizontales de guiones `-` del mapa. Cada tramo
## contiguo define el recorrido de una única plataforma móvil.
static func platform_runs(rows: Array) -> Array:
	var runs: Array = []
	for r in range(rows.size()):
		var row: String = rows[r]
		var c := 0
		while c < row.length():
			if row[c] != "-":
				c += 1
				continue
			var start := c
			while c < row.length() and row[c] == "-":
				c += 1
			runs.append({"start": start, "row": r, "length": c - start})
	return runs


## Huecos (bandas contiguas de filas) en un borde del mapa. Un borde está
## abierto si la celda del extremo no es muro `#`: vale tanto una puerta `H`
## visible como una salida oculta tras helechos `~`.
static func edge_openings(rows: Array, side: String) -> Array:
	var bands: Array = []
	var col := 0 if side == "left" else 15
	var start := -1
	for r in range(rows.size()):
		var row: String = rows[r]
		var is_open := col < row.length() and row[col] != "#"
		if is_open and start < 0:
			start = r
		elif not is_open and start >= 0:
			bands.append(Vector2i(start, r - 1))
			start = -1
	if start >= 0:
		bands.append(Vector2i(start, rows.size() - 1))
	return bands


## Empareja los huecos del borde derecho de una pantalla con los del borde
## izquierdo de la siguiente. Cada pareja de bandas que se solapan en filas
## forma un enlace; la banda del enlace cubre la unión de ambas para que
## ningún hueco abierto quede sin su zona de salida.
static func match_edge_openings(a_bands: Array, b_bands: Array) -> Array:
	var raw: Array = []
	for a in a_bands:
		for b in b_bands:
			if a.y < b.x or b.y < a.x:
				continue
			raw.append(Vector2i(mini(a.x, b.x), maxi(a.y, b.y)))
	raw.sort_custom(func(p, q): return p.x < q.x)
	var merged: Array = []
	for band in raw:
		if not merged.is_empty() and band.x <= merged[merged.size() - 1].y + 1:
			var last: Vector2i = merged[merged.size() - 1]
			merged[merged.size() - 1] = Vector2i(last.x, maxi(last.y, band.y))
		else:
			merged.append(band)
	return merged


## Enlaces derivados automáticamente del orden de MAPS y de los huecos de
## los bordes. No hay que declarar conexiones a mano: al añadir un mapa con
## sus huecos de entrada/salida coincidiendo con los vecinos, queda unido.
## Cada enlace es bidireccional: a (borde a_side) <-> b (borde b_side).
## Las salidas derechas sin coincidencia con la pantalla siguiente (incluida
## la última pantalla) llevan al FIN de la demo (b == "").
static func derive_links(maps: Dictionary) -> Array:
	var links: Array = []
	var ids: Array = maps.keys()
	for i in range(ids.size()):
		var id: String = ids[i]
		var rows: Array = maps[id]
		var right_bands: Array = edge_openings(rows, "right")
		var matched: Array = []
		if i + 1 < ids.size():
			var next_id: String = ids[i + 1]
			var next_left: Array = edge_openings(maps[next_id], "left")
			matched = match_edge_openings(right_bands, next_left)
			for band in matched:
				links.append({
					"a": id,
					"a_side": "right",
					"b": next_id,
					"b_side": "left",
					"rows": band,
				})
		for band in right_bands:
			var covered := false
			for m in matched:
				if band.x >= m.x and band.y <= m.y:
					covered = true
					break
			if not covered:
				links.append({
					"a": id,
					"a_side": "right",
					"b": "",
					"b_side": "left",
					"rows": band,
				})
	return links


func rows_at(r: int, c: int) -> String:
	if r < 0 or r >= _rows.size() or c < 0 or c >= 16:
		return "#"
	return _rows[r][c]


func _is_free_cell(cell: String) -> bool:
	return not (cell in ["#", "~", "o", "L", "=", "^", "-", "v", "<", ">", "T", "I", "C"])


func _is_support_cell(cell: String) -> bool:
	return cell in ["#", "=", "o", "<", ">", "T"]


var _gameplay_active := true
var _saved_collisions := {}


func set_player_active(active: bool) -> void:
	# Congela/descongela la pantalla completa y sus colisiones durante el
	# deslizamiento: ni murciélagos ni pinchos de la pantalla vecina deben
	# actuar hasta que el sapo esté realmente dentro.
	_gameplay_active = active
	if not active:
		process_mode = Node.PROCESS_MODE_DISABLED
		_set_collisions_enabled(false)
		_freeze_falling_objects(true)
		if _frog != null:
			_frog.set_physics_process(false)
			_frog.set_active(false)
		return

	process_mode = Node.PROCESS_MODE_INHERIT
	_set_collisions_enabled(true)
	if _frog != null:
		_frog.set_physics_process(true)
		_frog.set_active(true)
	# Las rocas y la llave siguen congeladas durante un frame de física: hasta
	# que el servidor de física no registra los cuerpos de esta pantalla recién
	# activada, su sonda de apoyo no ve a las demás rocas y darían un paso de
	# caída de más (la de arriba se incrustaría en la de abajo).
	# El primer physics_frame llega antes del paso de física de ese frame; el
	# cuerpo se registra al completarse ese paso, así que esperamos dos.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not _gameplay_active or not is_inside_tree():
		return
	_freeze_falling_objects(false)


func _freeze_falling_objects(frozen: bool) -> void:
	for node in get_tree().get_nodes_in_group("rocks"):
		if is_ancestor_of(node):
			node.set_physics_process(not frozen)
	for node in get_tree().get_nodes_in_group("keys"):
		if is_ancestor_of(node):
			node.set_physics_process(not frozen)


func _physics_process(_delta: float) -> void:
	_update_dark_overlay_frog()
	# Con la salida del lado de entrada aún desarmada, si el sapo retrocede
	# hacia ese borde (p. ej. se arrepiente nada más entrar) se vuelve a la
	# pantalla anterior en vez de caminar fuera y caer al vacío.
	if not _gameplay_active or _frog == null or not _frog.alive or entry_side == "":
		return
	if entry_side == "left" and not _exit_armed["left"] and _frog.position.x < 0.0:
		_exit_armed["left"] = true
		call_deferred("_emit_exit", entry_rows, "left")
	elif entry_side == "right" and not _exit_armed["right"] and _frog.position.x > SCREEN_WIDTH - TILE:
		_exit_armed["right"] = true
		call_deferred("_emit_exit", entry_rows, "right")


func _set_collisions_enabled(enabled: bool) -> void:
	if enabled:
		for node in _saved_collisions.keys():
			if is_instance_valid(node):
				node.collision_layer = _saved_collisions[node][0]
				node.collision_mask = _saved_collisions[node][1]
		_saved_collisions.clear()
		return
	for node in find_children("*", "CollisionObject2D", true, false):
		# Rocas y llaves conservan sus capas durante el deslizamiento: sus
		# cuerpos ya están registrados en el espacio de física y así, al
		# reactivar la pantalla, ven su apoyo desde el primer frame sin dar un
		# paso de caída de más ni incrustarse unas en otras.
		if node.is_in_group("rocks") or node.is_in_group("keys"):
			continue
		_saved_collisions[node] = [node.collision_layer, node.collision_mask]
		node.collision_layer = 0
		node.collision_mask = 0


func _on_exit_body_entered(body: Node2D, rows: Vector2i, side: String) -> void:
	# Sólo el sapo de esta pantalla (el de la pantalla vecina sigue existiendo
	# durante el deslizamiento y no debe activar estas salidas).
	if body == _frog and _exit_armed.get(side, true):
		call_deferred("_emit_exit", rows, side)


func _on_exit_body_exited(body: Node2D, side: String) -> void:
	if body != _frog:
		return
	# Sólo se arma la salida cuando el sapo ya se ha adentrado en la pantalla
	# (ha dejado atrás el dintel); así no rebota al aparecer en el umbral.
	var x: float = body.position.x
	var cleared := false
	if side == "left":
		cleared = x + FROG_AABB_LEFT >= EXIT_ZONE_WIDTH
	else:
		cleared = x + FROG_AABB_RIGHT <= SCREEN_WIDTH - EXIT_ZONE_WIDTH
	if cleared:
		_exit_armed[side] = true


func _emit_exit(rows: Vector2i, side: String) -> void:
	exit_reached.emit(rows, side)


func _on_hazard_body_entered(body: Node2D) -> void:
	if not _gameplay_active:
		return
	if body == _frog and body.has_method("die") and body.get("active") != false:
		body.die()


func _on_frog_died() -> void:
	GameState.register_death()
	player_died.emit()
