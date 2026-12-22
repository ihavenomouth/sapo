extends Node
## Estado global de la partida: inventario persistente, cancelas abiertas,
## ajustes de sonido y mapa de acciones.

signal inventory_changed

var has_axe: bool = false
var has_key: bool = false
## Muertes del sapo en la partida actual (se muestra en la pantalla de FIN).
var deaths: int = 0
## Tiempo total de la partida en segundos, desde que empieza el primer mapa
## hasta que se llega al FIN (se muestra en la pantalla final).
var run_time_seconds: float = 0.0

## Celdas de cancelas ya abiertas durante la partida, indexadas por
## "nivel:col,fila". Persisten al cambiar de pantalla; se limpian al empezar
## una partida nueva.
var opened_locks: Dictionary = {}
## Celdas de llaves ya recogidas durante la partida, con el mismo formato
## "nivel:col,fila". Aunque la llave se gaste al abrir una cancela, su celda
## sigue marcada para que no vuelva a aparecer al revisitar la sala.
var collected_keys: Dictionary = {}

## Sonido desactivado por defecto; la tecla S lo activa o silencia.
var sound_enabled: bool = false
## Último efecto realmente reproducido (útil para las pruebas).
var last_played_sfx: String = ""

const SFX_STREAMS := {
	"jump": preload("res://assets/snd/jump.ogg"),
	"death": preload("res://assets/snd/death.wav"),
	"collect": preload("res://assets/snd/collect.mp3"),
	"hit": preload("res://assets/snd/hit.mp3"),
	"craft": preload("res://assets/snd/craft.mp3"),
	"shoot": preload("res://assets/snd/Shoot_01.mp3"),
}

## Capas visuales de la cascada `a` (Lote 8). Se añaden dinámicamente a cada
## nivel con agua desde aquí para no tener que tocar los mapas ni el parser.
const WaterfallLayerScript := preload("res://scripts/waterfall_layer.gd")
const TerrainForegroundScript := preload("res://scripts/terrain_foreground.gd")
const WATERFALL_FOREGROUND_Z := 30

var _sfx_players: Dictionary = {}


func _ready() -> void:
	_setup_input()
	_setup_audio()
	if not get_tree().node_added.is_connected(_on_tree_node_added):
		get_tree().node_added.connect(_on_tree_node_added)


func _on_tree_node_added(node: Node) -> void:
	# Todo nivel (juego o prueba) pasa por aquí al entrar en el árbol.
	if not (node is Node2D):
		return
	var node_script := node.get_script() as Script
	if node_script == null or node_script.resource_path != "res://scripts/level.gd":
		return
	call_deferred("_decorate_level_with_waterfall", node)


func _decorate_level_with_waterfall(level: Node) -> void:
	if not is_instance_valid(level) or not level.is_inside_tree():
		return
	if level.get_node_or_null("WaterfallLayer") != null:
		return
	var rows_value: Variant = level.get("_rows")
	if not (rows_value is Array):
		return
	var rows: Array = rows_value
	if WaterfallLayerScript.waterfall_starts(rows).is_empty():
		return
	# Los objetos del mapa que se listan abajo se dibujan por delante de la
	# cascada; el sapo, murciélagos, bolas de fuego, helechos y partículas
	# quedan detrás.
	for child in level.get_children():
		if _is_foreground_map_object(child):
			var node2d := child as Node2D
			if node2d != null:
				node2d.z_index = WATERFALL_FOREGROUND_Z
	var blackout: bool = bool(level.get("_blackout"))
	var theme_value: Variant = level.get("_block_theme")
	var block_theme: int = int(theme_value) if theme_value is int else 0
	var foreground: Node2D = TerrainForegroundScript.new()
	foreground.name = "TerrainForeground"
	foreground.setup(rows, blackout, block_theme)
	level.add_child(foreground)
	var waterfall: Node2D = WaterfallLayerScript.new()
	waterfall.name = "WaterfallLayer"
	waterfall.setup(rows, blackout)
	level.add_child(waterfall)


func _is_foreground_map_object(node: Node) -> bool:
	if not (node is Node2D):
		return false
	# Rocas, pinchos, puertas y helechos quedan detrás de la cascada; las
	# burbujas, plataformas móviles y demás objetos del mapa, por delante.
	for group_name in ["moving_platforms", "bubbles", "locks", "totems", "falling_blocks", "keys"]:
		if node.is_in_group(group_name):
			return true
	var node_script := node.get_script() as Script
	return node_script != null and node_script.resource_path.ends_with("/axe_pickup.gd")


func _process(_delta: float) -> void:
	if InputMap.has_action("toggle_sound") and Input.is_action_just_pressed("toggle_sound"):
		toggle_sound()


func _setup_audio() -> void:
	for sfx_name in SFX_STREAMS.keys():
		var player := AudioStreamPlayer.new()
		player.name = "Sfx_" + String(sfx_name)
		player.stream = SFX_STREAMS[sfx_name]
		player.max_polyphony = 4
		add_child(player)
		_sfx_players[sfx_name] = player


func toggle_sound() -> void:
	sound_enabled = not sound_enabled


func play_sfx(sfx_name: String) -> void:
	if not sound_enabled:
		return
	var player: AudioStreamPlayer = _sfx_players.get(sfx_name)
	if player == null:
		return
	last_played_sfx = sfx_name
	player.play()


func collect_axe() -> void:
	if has_axe:
		return
	has_axe = true
	inventory_changed.emit()
	play_sfx("collect")


func collect_key(source_key: String = "") -> void:
	if has_key:
		return
	has_key = true
	if source_key != "":
		collected_keys[source_key] = true
	inventory_changed.emit()
	play_sfx("collect")


func use_key() -> void:
	# La llave se gasta al abrir un cancelín: desaparece del inventario.
	if not has_key:
		return
	has_key = false
	inventory_changed.emit()
	play_sfx("collect")


func register_death() -> void:
	deaths += 1


func add_run_time(delta: float) -> void:
	run_time_seconds += maxf(delta, 0.0)


func reset_run_timer() -> void:
	run_time_seconds = 0.0


func reset_inventory() -> void:
	has_axe = false
	has_key = false
	deaths = 0
	run_time_seconds = 0.0
	opened_locks.clear()
	collected_keys.clear()
	last_played_sfx = ""
	inventory_changed.emit()


func lock_key(level_id: String, cell: Vector2i) -> String:
	return "%s:%d,%d" % [level_id, cell.x, cell.y]


func is_lock_open(level_id: String, cell: Vector2i) -> bool:
	return opened_locks.has(lock_key(level_id, cell))


func mark_lock_open(level_id: String, cell: Vector2i) -> void:
	opened_locks[lock_key(level_id, cell)] = true


func is_key_collected(level_id: String, cell: Vector2i) -> bool:
	return collected_keys.has(lock_key(level_id, cell))


## Fotografía del estado al entrar en una habitación: inventario y cancelas.
func snapshot_room_state() -> Dictionary:
	return {
		"has_axe": has_axe,
		"has_key": has_key,
		"opened_locks": opened_locks.duplicate(),
		"collected_keys": collected_keys.duplicate(),
	}


## Restaura la fotografía al morir o resetear la habitación.
func restore_room_state(state: Dictionary) -> void:
	has_axe = bool(state.get("has_axe", false))
	has_key = bool(state.get("has_key", false))
	opened_locks = state.get("opened_locks", {}).duplicate()
	collected_keys = state.get("collected_keys", {}).duplicate()
	inventory_changed.emit()


## Pide una sacudida de pantalla sutil (ver scripts/screen_shake.gd).
func shake(strength: float) -> void:
	var shake_node := get_tree().get_first_node_in_group("screen_shake")
	if shake_node != null and shake_node.has_method("shake"):
		shake_node.shake(strength)


func _setup_input() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("crouch", [KEY_DOWN])
	_add_action("jump", [KEY_SPACE, KEY_W, KEY_UP, KEY_Z])
	_add_action("attack", [KEY_J, KEY_X])
	_add_action("reset_room", [KEY_R])
	_add_action("toggle_sound", [KEY_S])
	_add_action("skip_phase", [KEY_T])
	_add_action("debug_give_items", [KEY_Y])
	_add_action("quit_game", [KEY_Q])
	_add_action("show_map_name", [KEY_U])


func _add_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
