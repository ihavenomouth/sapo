extends Node2D
## Construye una pantalla a partir de su mapa ASCII.
## Cada carácter es un tile de 24x24 px.

signal exit_reached(rows: Vector2i, side: String)
signal player_died
signal frog_spawned(frog: CharacterBody2D)

const TILE := 24
const FROG_SCENE := preload("res://scenes/frog.tscn")
const FERN_SCENE := preload("res://scenes/fern.tscn")
const AXE_SCENE := preload("res://scenes/axe_pickup.tscn")
const KEY_SCENE := preload("res://scenes/key_pickup.tscn")
const LOCK_SCENE := preload("res://scenes/lock.tscn")
const ROCK_SCENE := preload("res://scenes/rock.tscn")
const BAT_SCENE := preload("res://scenes/bat.tscn")

# # muro
# ~ helecho (fern)
# . nada
# H puerta
# S posición inicial
# = plataforma
# o roca
# ^ pincho
# K llave
# L puerta

# B murciélago rojo
# b murciélago morado

const MAPS := {
	"p0": [
		"#.......aa.....#",
		"#........o...^.#",
		"H......====..==#",
		"#=.............#",
		"#.............=#",
		"#^.....o.......#",
		"##..^..#......=#",
		"#.S.#..#.......H",
		"########^^^^#^##",
	],
	#"p0": [
	#	"#..............#",
	#	"#..............#",
	#	"#.....#=====...#",
	#	"#S..###........#",
	#	"#####..........#",
	#	"##........#====#",
	#	"#....##====....H",
	#	"#..............H",
	#	"################",
	#],
	"p1": [
		"#..........B...#",
		"#..~##.........#",
		"#..~... ###=...#",
		"#A.~.........==#",
		"####...........#",
		"##...........~~#",
		"H....##..===.~~H",
		"H.S..........~.H",
		"################",
	],
	"p2": [
		"#..............#",
		"#..............#",
		"#..====........H",
		"#..............H",
		"##........=#####",
		"#..==......#...#",
		"H..........#K..H",
		"H........o.##..H",
		"####^^##########",
	],
	"p3": [
		"#....B..b......#",
		"#..............#",
		"H.............B#",
		"H.........~~...#",
		"###.......~~...#",
		"#.........#~...#",
		"H~........#~...H",
		"H~......~##~...H",
		"################",
	],
	"p4": [
		"#....B..b.....LH",
		"#.............LH",
		"#===..~.=..#####",
		"##...~~........#",
		"######~........#",
		"#....#~...=====#",
		"H....~.......~~#",
		"H....~.......###",
		"##^^#####^^#####",
	],
	"p5": [
		"H.~~#=.........#",
		"H.~.#..........H",
		"##........B....H",
		"#.............##",
		"#............###",
		"#..........#####",
		"#....~......#..H",
		"#..o~~~.....#K.H",
		"#^##############",
	],
	"p6": [
		"#.b.......Bo...#",
		"H...~...~......#",
		"H..~~#####====.#",
		"#####.......####",
		"#.......~.....B#",
		"#...===##===####",
		"~......##......#",
		"~......~~......H",
		"###^^#######^###",
	],
	"p7": [
		"#.........^..L.#",
		"#.o...o...#..L.#",
		"#==o..=......#.#",
		"#..o.........#.#",
		"#.==.........#.#",
		"#...=.o......#.#",
		"#=...........#.H",
		"H..o..o......#.H",
		"############^###",
	],
	"p8": [
		"#.......aa.....#",
		"#........o...^.#",
		"H......====..==#",
		"#=.............#",
		"#.............=#",
		"#^.....o.......#",
		"##..^..#......=#",
		"#.S.#..#.......H",
		"########^^^^#^##",
	],
}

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
var _rows: Array = []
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
	queue_redraw()


func _draw() -> void:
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
				"H":
					_draw_door(c, r)


func _draw_block(c: int, r: int) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	var variant := (c * 7 + r * 13) % 3
	var base := Color("#3a4054") if variant == 0 else (Color("#343a4c") if variant == 1 else Color("#3f465c"))
	draw_rect(Rect2(pos, Vector2(TILE, TILE)), base)
	draw_rect(Rect2(pos, Vector2(TILE, 3.0)), Color("#5b6480"))
	draw_rect(Rect2(pos + Vector2(0.0, TILE - 3.0), Vector2(TILE, 3.0)), Color("#222736"))
	draw_rect(Rect2(pos + Vector2(0.0, 11.0), Vector2(TILE, 2.0)), Color("#2a2f3f"))
	draw_rect(Rect2(pos + Vector2(8.0, 0.0), Vector2(2.0, 11.0)), Color("#2a2f3f"))
	draw_rect(Rect2(pos + Vector2(16.0, 13.0), Vector2(2.0, 11.0)), Color("#2a2f3f"))


func _draw_platform(c: int, r: int) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	draw_rect(Rect2(pos, Vector2(TILE, 7.0)), Color("#c58b4a"))
	draw_rect(Rect2(pos, Vector2(TILE, 2.0)), Color("#e3b06a"))
	draw_rect(Rect2(pos + Vector2(0.0, 7.0), Vector2(TILE, 4.0)), Color("#6b4326"))
	draw_rect(Rect2(pos + Vector2(11.0, 0.0), Vector2(2.0, 7.0)), Color("#9a6735"))


func _draw_pit(c: int, r: int) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	# Fondo de la mazmorra (no negro): el foso se lee como un hueco del suelo.
	draw_rect(Rect2(pos, Vector2(TILE, TILE)), Color("#0a0d16"))
	# Base metálica donde van montados los pinchos.
	draw_rect(Rect2(pos + Vector2(0.0, 19.0), Vector2(TILE, 5.0)), Color("#262b3b"))
	draw_rect(Rect2(pos + Vector2(0.0, 19.0), Vector2(TILE, 1.0)), Color("#454c66"))
	draw_rect(Rect2(pos + Vector2(0.0, 23.0), Vector2(TILE, 1.0)), Color("#151925"))
	# Tres pinchos con luz y sombra para darles volumen.
	for i in range(3):
		var cx := pos.x + 6.0 + float(i) * 6.0
		var tip_y := pos.y + 8.0
		var base_y := pos.y + 20.0
		var half := 3.5
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - half, base_y),
			Vector2(cx, tip_y),
			Vector2(cx + half, base_y),
		]), Color("#c04a5c"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx, tip_y),
			Vector2(cx + half, base_y),
			Vector2(cx + 1.0, base_y),
		]), Color("#8a3042"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - half + 1.0, base_y),
			Vector2(cx, tip_y + 1.0),
			Vector2(cx - 1.5, base_y),
		]), Color("#e07a88"))
		draw_rect(Rect2(cx - 1.0, tip_y + 1.0, 2.0, 2.0), Color("#ffe1e6"))


func _draw_door(c: int, r: int) -> void:
	var pos := Vector2(c * TILE, r * TILE)
	draw_rect(Rect2(pos, Vector2(TILE, TILE)), Color("#171b28"))
	draw_rect(Rect2(pos + Vector2(0.0, 0.0), Vector2(3.0, TILE)), Color("#f2c94c"))
	draw_rect(Rect2(pos + Vector2(3.0, 0.0), Vector2(2.0, TILE)), Color("#7a6420"))


func _build() -> void:
	var rows: Array = MAPS.get(level_id, [])
	if rows.is_empty():
		push_error("Mapa no encontrado: %s" % level_id)
		return
	_rows = rows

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
				"=":
					_add_box(one_way, c, r, true)
				"^":
					# Caja algo encogida: evita falsos roces con el sapo al
					# borde de un hueco mientras la pantalla se desliza.
					_add_box(hazards, c, r, false, 20.0)
				"S":
					_start_position = Vector2(c * TILE, r * TILE)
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
				"~":
					pass

	_spawn_ferns(rows)
	_spawn_exits()
	_spawn_frog()


func _add_box(body: Node2D, c: int, r: int, is_one_way: bool = false, box_size: float = float(TILE)) -> void:
	var collision := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(box_size, box_size)
	collision.shape = box
	collision.position = Vector2(c * TILE + TILE * 0.5, r * TILE + TILE * 0.5)
	collision.one_way_collision = is_one_way
	body.add_child(collision)


func _spawn_ferns(rows: Array) -> void:
	# Un helecho por tile `~` (cada uno se golpea y elimina por separado).
	for r in range(rows.size()):
		var row: String = rows[r]
		for c in range(16):
			if c >= row.length() or row[c] != "~":
				continue
			var fern: StaticBody2D = FERN_SCENE.instantiate()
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
	axe.collision_layer = 0
	axe.collision_mask = 4
	axe.position = Vector2(c * TILE + 4.0, r * TILE + 4.0)
	add_child(axe)


func _spawn_key(c: int, r: int) -> void:
	if GameState.has_key:
		return
	var key: Area2D = KEY_SCENE.instantiate()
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


func _spawn_rock(c: int, r: int) -> void:
	var rock: Node2D = ROCK_SCENE.instantiate()
	rock.position = Vector2(c * TILE, r * TILE)
	add_child(rock)


func _spawn_bat(c: int, r: int, variant: int) -> void:
	var bat: Area2D = BAT_SCENE.instantiate()
	bat.position = Vector2(c * TILE, r * TILE)
	bat.variant = variant
	add_child(bat)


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
	_frog.position = _entry_position() if entry_side != "" else _start_position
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
		if cell in ["#", "~", "o", "L", "=", "^"]:
			continue
		if c < below.length() and below[c] in ["#", "=", "o"]:
			return Vector2(float(c * TILE), float(ground_row * TILE))
	return Vector2(0.0, float(ground_row * TILE))


func rows_at(r: int, c: int) -> String:
	if r < 0 or r >= _rows.size() or c < 0 or c >= 16:
		return "#"
	return _rows[r][c]


func _is_free_cell(cell: String) -> bool:
	return not (cell in ["#", "~", "o", "L", "=", "^"])


func _is_support_cell(cell: String) -> bool:
	return cell in ["#", "=", "o"]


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
	player_died.emit()
