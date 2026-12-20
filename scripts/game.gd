extends Node2D
## Controla título, cambio de pantalla, fundido de muerte/reset y final.

const LEVEL_SCENE := preload("res://scenes/level.tscn")
const LevelData := preload("res://scripts/level.gd")

## Pantalla inicial de la partida (y a la que se vuelve desde el final).
const START_LEVEL := "p23_dark"

## Conexiones derivadas automáticamente de los mapas (ver derive_links en
## level.gd): orden de MAPS + huecos coincidentes en los bordes derecho e
## izquierdo de pantallas consecutivas. La pantalla "" representa el FIN.

@onready var _world: Node2D = $World
@onready var _fade: ColorRect = $Fade/FadeRect
@onready var _hud: CanvasLayer = $HUD
@onready var _title: CanvasLayer = $Title
@onready var _end: CanvasLayer = $End

var _level: Node2D
var _current_id: String = START_LEVEL
var _entry_side: String = ""
var _entry_rows := Vector2i(-1, -1)
var _busy: bool = false
var _waiting_title: bool = true
var _waiting_end: bool = false
## True mientras corre el cronómetro de la partida (del primer mapa al FIN).
var _timer_running: bool = false
## Estado (inventario y cancelas abiertas) al entrar en la pantalla actual:
## al morir o resetear la habitación se restaura tal cual estaba entonces.
var _room_snapshot: Dictionary = {}
var _links: Array = []
## Si está definido, sustituye a get_tree().quit() al pulsar Q (pruebas).
var quit_handler: Callable = Callable()


func _ready() -> void:
	_links = LevelData.derive_links(LevelData.MAPS)
	_title.visible = true
	_end.visible = false
	_hud.visible = false
	_fade.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade_in_title()


func _fade_in_title() -> void:
	_busy = true
	var fade_in := create_tween()
	fade_in.tween_property(_fade, "color:a", 0.0, 0.35)
	await fade_in.finished
	_busy = false


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("quit_game"):
		_quit_game()
		return

	if _waiting_title:
		if not _busy and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("attack")):
			_start_game()
		return

	if _waiting_end:
		if not _busy and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("reset_room")):
			_restart_game()
		return

	if _timer_running:
		GameState.add_run_time(_delta)

	if not _busy and Input.is_action_just_pressed("reset_room"):
		_reset_room()
	if not _busy and Input.is_action_just_pressed("skip_phase"):
		_skip_phase()
	if not _busy and Input.is_action_just_pressed("debug_give_items"):
		_debug_give_items()
	if not _busy and Input.is_action_just_pressed("show_map_name"):
		_show_map_name()


## Atajo de depuración (U): muestra el identificador de la pantalla actual en
## el HUD (arriba a la derecha) durante unos segundos y lo imprime en consola.
func _show_map_name() -> void:
	if _waiting_title or _waiting_end:
		return
	print("Mapa actual: ", _current_id)
	var hud_control := _hud.get_node_or_null("Hud")
	if hud_control != null and hud_control.has_method("show_map_name"):
		hud_control.show_map_name(_current_id)


func _debug_give_items() -> void:
	# Atajo de depuración (Y): obtiene hacha y llave al instante.
	GameState.collect_axe()
	GameState.collect_key()


func _quit_game() -> void:
	# Atajo de salida (Q): cierra el juego en cualquier pantalla.
	if quit_handler.is_valid():
		quit_handler.call()
		return
	get_tree().quit()


func _skip_phase() -> void:
	# Atajo de depuración (T): salta a la siguiente pantalla de MAPS y
	# aparece en la primera H de su mapa, en la fila baja de esa banda.
	var ids: Array = LevelData.MAPS.keys()
	if ids.is_empty():
		return
	var index := ids.find(_current_id)
	if index < 0:
		return
	var next_id: String = ids[(index + 1) % ids.size()]
	var info: Dictionary = LevelData.first_h_entry(LevelData.MAPS[next_id])
	_load_level(next_id, info["side"], info["rows"])


func _start_game() -> void:
	if not _waiting_title or _busy:
		return
	_busy = true
	_waiting_title = false

	var fade_out := create_tween()
	fade_out.tween_property(_fade, "color:a", 1.0, 0.18)
	await fade_out.finished

	_title.visible = false
	GameState.reset_inventory()
	_hud.visible = true
	_timer_running = false
	_load_level(START_LEVEL, "", Vector2i(-1, -1))

	var fade_in := create_tween()
	fade_in.tween_property(_fade, "color:a", 0.0, 0.25)
	await fade_in.finished
	# El cronómetro empieza cuando el primer mapa ya está visible.
	GameState.reset_run_timer()
	_timer_running = true
	_busy = false


func _load_level(id: String, side: String, rows: Vector2i) -> void:
	if is_instance_valid(_level):
		_world.remove_child(_level)
		_level.queue_free()

	_current_id = id
	_entry_side = side
	_entry_rows = rows

	_level = LEVEL_SCENE.instantiate()
	_level.name = "Level"
	_level.level_id = id
	_level.entry_side = side
	_level.entry_rows = rows
	_level.exit_zones = _exit_zones_for(id)
	_world.add_child(_level)
	_connect_level(_level)
	_room_snapshot = GameState.snapshot_room_state()


func _connect_level(level: Node2D) -> void:
	level.exit_reached.connect(_on_room_exit.bind(level))
	level.player_died.connect(_on_player_died.bind(level))


func _on_room_exit(rows: Vector2i, side: String, level: Node2D) -> void:
	if _busy or level != _level:
		return

	var link := _find_link(_current_id, side, rows.x)
	if link.is_empty():
		return

	var target: String = link["target"]
	if target == "":
		_finish_demo()
		return

	_slide_to(target, link["entry"], link["rows"], side)


func _find_link(screen_id: String, side: String, row: int) -> Dictionary:
	for link in _links:
		var rows: Vector2i = link["rows"]
		if row < rows.x or row > rows.y:
			continue
		if screen_id == link["a"] and side == link["a_side"]:
			return {"target": link["b"], "entry": link["b_side"], "rows": rows}
		if link["b"] != "" and screen_id == link["b"] and side == link["b_side"]:
			return {"target": link["a"], "entry": link["a_side"], "rows": rows}
	return {}


func _exit_zones_for(screen_id: String) -> Array:
	var zones: Array = []
	for link in _links:
		if screen_id == link["a"]:
			zones.append({"side": link["a_side"], "rows": link["rows"]})
		if link["b"] != "" and screen_id == link["b"]:
			zones.append({"side": link["b_side"], "rows": link["rows"]})
	return zones


func _slide_to(target_id: String, entry_side: String, rows: Vector2i, exit_side: String) -> void:
	_busy = true
	var direction := 1 if exit_side == "right" else -1

	_level.set_player_active(false)

	var old_level := _level
	var new_level: Node2D = LEVEL_SCENE.instantiate()
	new_level.name = "Level"
	new_level.level_id = target_id
	new_level.entry_side = entry_side
	new_level.entry_rows = rows
	new_level.exit_zones = _exit_zones_for(target_id)
	new_level.position.x = direction * 384.0
	_world.add_child(new_level)
	new_level.set_player_active(false)

	var slide := create_tween()
	slide.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	slide.tween_property(_world, "position:x", -direction * 384.0, 0.45)
	await slide.finished

	_world.remove_child(old_level)
	old_level.queue_free()
	_world.position.x = 0.0
	new_level.position.x = 0.0
	_level = new_level
	_current_id = target_id
	_entry_side = entry_side
	_entry_rows = rows
	_connect_level(new_level)
	_room_snapshot = GameState.snapshot_room_state()
	new_level.set_player_active(true)
	_busy = false


func _on_player_died(level: Node2D) -> void:
	if level != _level:
		return
	_reset_room()


func _reset_room() -> void:
	if _busy:
		return
	_busy = true

	var fade_out := create_tween()
	fade_out.tween_property(_fade, "color:a", 1.0, 0.20)
	await fade_out.finished

	# Al morir o resetear la sala se vuelve exactamente al estado con el que
	# se entró en ella: si traías la llave, la recuperas; si la gastaste aquí
	# dentro, la cancela vuelve a cerrarse. Las cancelas abiertas en salas
	# anteriores siguen abiertas porque ya estaban en la fotografía de entrada.
	GameState.restore_room_state(_room_snapshot)
	_load_level(_current_id, _entry_side, _entry_rows)

	var fade_in := create_tween()
	fade_in.tween_property(_fade, "color:a", 0.0, 0.20)
	await fade_in.finished
	_busy = false


func _finish_demo() -> void:
	if _busy:
		return
	_busy = true
	# El tiempo se congela al terminar el último mapa, antes del fundido a FIN.
	_timer_running = false
	if is_instance_valid(_level):
		_level.set_player_active(false)

	var fade_out := create_tween()
	fade_out.tween_property(_fade, "color:a", 1.0, 0.30)
	await fade_out.finished

	_hud.visible = false
	_world.visible = false
	_end.visible = true
	_waiting_end = true

	var fade_in := create_tween()
	fade_in.tween_property(_fade, "color:a", 0.0, 0.30)
	await fade_in.finished
	_busy = false


func _restart_game() -> void:
	if not _waiting_end or _busy:
		return
	_busy = true
	_waiting_end = false
	_timer_running = false

	var fade_out := create_tween()
	fade_out.tween_property(_fade, "color:a", 1.0, 0.20)
	await fade_out.finished

	_end.visible = false
	GameState.reset_inventory()
	if is_instance_valid(_level):
		_world.remove_child(_level)
		_level.queue_free()
		_level = null
	_current_id = START_LEVEL
	_entry_side = ""
	_entry_rows = Vector2i(-1, -1)
	_room_snapshot = {}
	_world.position = Vector2.ZERO
	_world.visible = true
	_hud.visible = false
	_title.visible = true
	_waiting_title = true

	var fade_in := create_tween()
	fade_in.tween_property(_fade, "color:a", 0.0, 0.30)
	await fade_in.finished
	_busy = false
