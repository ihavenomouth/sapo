extends Node
## Estado global de la partida: inventario persistente, cancelas abiertas,
## ajustes de sonido y mapa de acciones.

signal inventory_changed

var has_axe: bool = false
var has_key: bool = false

## Celdas de cancelas ya abiertas durante la partida, indexadas por
## "nivel:col,fila". Persisten al cambiar de pantalla; se limpian al empezar
## una partida nueva.
var opened_locks: Dictionary = {}

## Sonido desactivado por defecto; la tecla S lo activa o silencia.
var sound_enabled: bool = false
## Último efecto realmente reproducido (útil para las pruebas).
var last_played_sfx: String = ""

const SFX_STREAMS := {
	"jump": preload("res://assets/snd/jump.ogg"),
	"death": preload("res://assets/snd/death.wav"),
	"collect": preload("res://assets/snd/collect.mp3"),
	"hit": preload("res://assets/snd/hit.mp3"),
}

var _sfx_players: Dictionary = {}


func _ready() -> void:
	_setup_input()
	_setup_audio()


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


func collect_key() -> void:
	if has_key:
		return
	has_key = true
	inventory_changed.emit()
	play_sfx("collect")


func use_key() -> void:
	# La llave se gasta al abrir un cancelín: desaparece del inventario.
	if not has_key:
		return
	has_key = false
	inventory_changed.emit()
	play_sfx("collect")


func reset_inventory() -> void:
	has_axe = false
	has_key = false
	opened_locks.clear()
	last_played_sfx = ""
	inventory_changed.emit()


func lock_key(level_id: String, cell: Vector2i) -> String:
	return "%s:%d,%d" % [level_id, cell.x, cell.y]


func is_lock_open(level_id: String, cell: Vector2i) -> bool:
	return opened_locks.has(lock_key(level_id, cell))


func mark_lock_open(level_id: String, cell: Vector2i) -> void:
	opened_locks[lock_key(level_id, cell)] = true


## Fotografía del estado al entrar en una habitación: inventario y cancelas.
func snapshot_room_state() -> Dictionary:
	return {
		"has_axe": has_axe,
		"has_key": has_key,
		"opened_locks": opened_locks.duplicate(),
	}


## Restaura la fotografía al morir o resetear la habitación.
func restore_room_state(state: Dictionary) -> void:
	has_axe = bool(state.get("has_axe", false))
	has_key = bool(state.get("has_key", false))
	opened_locks = state.get("opened_locks", {}).duplicate()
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
	_add_action("debug_finish_game", [KEY_Q])


func _add_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
