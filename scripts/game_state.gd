extends Node
## Estado global de la partida: inventario persistente y mapa de acciones.

signal inventory_changed

var has_axe: bool = false
var has_key: bool = false


func _ready() -> void:
	_setup_input()


func collect_axe() -> void:
	if has_axe:
		return
	has_axe = true
	inventory_changed.emit()


func collect_key() -> void:
	if has_key:
		return
	has_key = true
	inventory_changed.emit()


func use_key() -> void:
	# La llave se gasta al abrir un cancelín: desaparece del inventario.
	if not has_key:
		return
	has_key = false
	inventory_changed.emit()


func reset_inventory() -> void:
	has_axe = false
	has_key = false
	inventory_changed.emit()


## Pide una sacudida de pantalla sutil (ver scripts/screen_shake.gd).
func shake(strength: float) -> void:
	var shake_node := get_tree().get_first_node_in_group("screen_shake")
	if shake_node != null and shake_node.has_method("shake"):
		shake_node.shake(strength)


func _setup_input() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("crouch", [KEY_S, KEY_DOWN])
	_add_action("jump", [KEY_SPACE, KEY_W, KEY_UP, KEY_Z])
	_add_action("attack", [KEY_J, KEY_X])
	_add_action("reset_room", [KEY_R])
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
