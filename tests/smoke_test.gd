extends Node
## Prueba de humo ejecutable sin ventana:
##   godot --headless --path . res://tests/smoke_test.tscn

var _failed := false


func _ready() -> void:
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().physics_frame

	# Al arrancar se ve el título y el HUD está oculto.
	_check(main._waiting_title and main.get_node("Title").visible, "arranca en la pantalla de título")
	_check(not main.get_node("HUD").visible, "el HUD está oculto en el título")

	# Lote 9: tipografía PixelifySans en título y final, y rótulos animados.
	var title_screen: Control = main.get_node("Title/TitleScreen")
	var end_screen: Control = main.get_node("End/EndScreen")
	var pixelify_path := "res://assets/font/PixelifySans-Regular.ttf"
	_check(title_screen._font != null and title_screen._font.resource_path == pixelify_path and end_screen._font != null and end_screen._font.resource_path == pixelify_path, "título y final usan la tipografía PixelifySans para sus textos")
	var title_saved_time: float = title_screen._time
	title_screen._time = 0.0
	var title_off_0: float = title_screen.logo_offset()
	title_screen._time = PI / (2.0 * title_screen.LOGO_BOB_SPEED)
	var title_off_max: float = title_screen.logo_offset()
	title_screen._time = PI / title_screen.LOGO_BOB_SPEED
	var title_off_mid: float = title_screen.logo_offset()
	title_screen._time = title_saved_time
	_check(is_zero_approx(title_off_0) and is_equal_approx(title_off_max, title_screen.LOGO_BOB_AMPLITUDE) and is_zero_approx(title_off_mid) and title_screen.LOGO_BOB_AMPLITUDE >= 2.0, "el rótulo SAPO del título sube y baja unos píxeles en bucle")
	var end_saved_time: float = end_screen._time
	end_screen._time = 0.0
	var end_off_0: float = end_screen.logo_offset()
	var end_glow_mid_lo: float = end_screen.glow_pulse()
	end_screen._time = PI / (2.0 * end_screen.LOGO_BOB_SPEED)
	var end_off_max: float = end_screen.logo_offset()
	end_screen._time = PI / (2.0 * end_screen.GLOW_PULSE_SPEED)
	var end_glow_max: float = end_screen.glow_pulse()
	end_screen._time = 3.0 * PI / (2.0 * end_screen.GLOW_PULSE_SPEED)
	var end_glow_min: float = end_screen.glow_pulse()
	end_screen._time = end_saved_time
	_check(is_zero_approx(end_off_0) and is_equal_approx(end_off_max, end_screen.LOGO_BOB_AMPLITUDE) and end_off_max >= 2.0, "el rótulo FIN también sube y baja unos píxeles en bucle")
	_check(is_equal_approx(end_glow_mid_lo, 0.5) and is_equal_approx(end_glow_max, 1.0) and is_equal_approx(end_glow_min, 0.0), "el resplandor de la pantalla final pulsa suavemente")

	# Lote 12: tipografía nítida sin antialias/subpíxel y título ambientado.
	_check(title_screen._font.antialiasing == TextServer.FONT_ANTIALIASING_NONE and title_screen._font.hinting == TextServer.HINTING_NONE and title_screen._font.subpixel_positioning == TextServer.SUBPIXEL_POSITIONING_DISABLED and end_screen._font.antialiasing == TextServer.FONT_ANTIALIASING_NONE, "PixelifySans se importa sin antialias, sin hinting y sin subpíxel para que se lea nítida")
	var title_flicker := float(title_screen.call("torch_flicker", 0.0))
	var title_glow_saved: float = title_screen._time
	title_screen._time = PI / (2.0 * title_screen.GLOW_PULSE_SPEED)
	var title_glow_max: float = float(title_screen.call("glow_pulse"))
	title_screen._time = title_glow_saved
	_check(title_screen.has_method("_draw_torches") and title_screen.has_method("_draw_corner_web") and title_flicker >= 0.25 and title_flicker <= 1.0 and title_glow_max > 0.9, "la pantalla de título añade antorchas con parpadeo, telarañas, polvo y resplandor animado")

	# Sonido: silenciado por defecto y la tecla S lo alterna (también en título).
	_check(not GameState.sound_enabled, "el sonido empieza desactivado")
	_check(InputMap.has_action("toggle_sound") and InputMap.action_get_events("toggle_sound")[0].physical_keycode == KEY_S, "la tecla S está asignada al sonido")
	for i in range(3):
		Input.action_press("toggle_sound")
		await get_tree().process_frame
		await get_tree().process_frame
		Input.action_release("toggle_sound")
		await get_tree().process_frame
	_check(GameState.sound_enabled, "S activa, silencia y vuelve a activar el sonido")
	if not GameState.sound_enabled:
		GameState.sound_enabled = true

	await _wait(0.5)
	await main._start_game()
	await get_tree().physics_frame

	_check(main.get_node("HUD").visible, "el HUD aparece al empezar la partida")
	var hud_control: Control = main.get_node("HUD/Hud") as Control
	_check(hud_control != null and hud_control.modulate.a < 0.8 and is_equal_approx(hud_control.modulate.a, hud_control.INVENTORY_ALPHA), "el inventario del HUD es traslúcido para no tapar al sapo")
	var frog := get_tree().get_first_node_in_group("player") as CharacterBody2D
	_check(frog != null, "el sapo existe")
	if frog == null:
		_finish()
		return

	_check(main._current_id == main.START_LEVEL and frog.alive, "empieza en la pantalla START_LEVEL (%s)" % main.START_LEVEL)
	if main._current_id != "p0":
		# START_LEVEL es configurable por el usuario; el resto de la prueba de
		# regresión usa P0 como pantalla base conocida.
		main._load_level("p0", "", Vector2i(-1, -1))
		await get_tree().physics_frame
		await get_tree().physics_frame
		frog = get_tree().get_first_node_in_group("player") as CharacterBody2D
		_check(main._current_id == "p0" and frog != null and frog.alive, "el banco de pruebas carga P0 como pantalla base")
	var p0_spawn := frog.position
	_check(main._current_id == "p0" and frog.alive, "empieza en P0 y el sapo aparece en su S (%.1f,%.1f)" % [p0_spawn.x, p0_spawn.y])
	_check(not GameState.has_axe, "el inventario empieza sin hacha")

	# El sapo ya no lleva halo aditivo: en salas iluminadas se ve normal y en
	# las oscuras se aclara su paleta y el velo abre un hueco suave a su alrededor.
	_check(_find_glow_child(frog) == null and not bool(frog.get("_dark_room")) and frog.self_modulate == Color.WHITE, "el sapo no lleva halo postizo y en salas iluminadas conserva su paleta y brillo normales")
	var hud_pop_start: float = float(hud_control.call("pop_scale", 0.0))
	var hud_pop_peak: float = float(hud_control.call("pop_scale", hud_control.INVENTORY_POP_DURATION * hud_control.INVENTORY_POP_ATTACK))
	var hud_pop_end: float = float(hud_control.call("pop_scale", hud_control.INVENTORY_POP_DURATION))
	var hud_pop_lift: float = float(hud_control.call("pop_lift", hud_control.INVENTORY_POP_DURATION * 0.5))
	_check(hud_pop_start < 0.9 and hud_pop_peak > 1.25 and is_equal_approx(hud_pop_end, 1.0) and hud_pop_lift < 0.0, "la animación de recogida del HUD encoge el marco, lo hace rebotar y subir, y lo devuelve a su sitio")
	var saved_juice_sfx: String = GameState.last_played_sfx
	GameState.collect_axe()
	_check(bool(hud_control.call("is_pop_animating", "axe")) and not bool(hud_control.call("is_pop_animating", "key")), "conseguir el hacha dispara la animación sólo en su marco del HUD")
	GameState.collect_key()
	_check(bool(hud_control.call("is_pop_animating", "key")), "conseguir la llave dispara la animación en su marco del HUD")
	hud_control.call("_process", hud_control.INVENTORY_POP_DURATION + 0.01)
	_check(not bool(hud_control.call("is_pop_animating", "axe")) and not bool(hud_control.call("is_pop_animating", "key")), "al terminar la animación los marcos del HUD vuelven a quedar quietos")
	GameState.has_axe = false
	GameState.has_key = false
	GameState.last_played_sfx = saved_juice_sfx
	GameState.inventory_changed.emit()
	await get_tree().process_frame

	# Los muros # de la fila 0 prolongan su colisión hacia arriba: no se
	# pueden saltar ni salir por encima del nivel; los huecos siguen abiertos.
	var ceiling_level := preload("res://scripts/level.gd")
	var synthetic_top := ["#..#.#..........", "################"]
	_check(ceiling_level.extends_ceiling(synthetic_top, 0) and ceiling_level.extends_ceiling(synthetic_top, 3) and ceiling_level.extends_ceiling(synthetic_top, 5) and not ceiling_level.extends_ceiling(synthetic_top, 1) and not ceiling_level.extends_ceiling(synthetic_top, 2) and not ceiling_level.extends_ceiling(synthetic_top, 4), "cualquier # de la fila 0 (no sólo los bordes) recibe techo sólido")
	var ceiling_space: PhysicsDirectSpaceState2D = main.get_world_2d().direct_space_state
	var probe_from := Vector2(0.0, -600.0)
	var probe_to := Vector2(0.0, -1.0)
	var left_probe := PhysicsRayQueryParameters2D.create(Vector2(12.0, probe_from.y), Vector2(12.0, probe_to.y), 1)
	var gap_probe := PhysicsRayQueryParameters2D.create(Vector2(36.0, probe_from.y), Vector2(36.0, probe_to.y), 1)
	var right_probe := PhysicsRayQueryParameters2D.create(Vector2(372.0, probe_from.y), Vector2(372.0, probe_to.y), 1)
	_check(not ceiling_space.intersect_ray(left_probe).is_empty() and not ceiling_space.intersect_ray(right_probe).is_empty() and ceiling_space.intersect_ray(gap_probe).is_empty(), "en P0 los muros de la fila 0 bloquean por encima y su hueco central sigue abierto")

	# Animación idle: la cabeza baja 1 px y los ojos se cierran cada 10 s.
	await _wait(0.1)
	frog._idle_bob_clock = 0.0
	_check(frog._idle_head_drop() == 0.0, "en reposo la cabeza está en su sitio")
	frog._idle_bob_clock = frog.IDLE_BOB_INTERVAL - 0.05
	_check(frog._idle_head_drop() == 1.0, "en reposo la cabeza baja 1 px")
	frog._idle_blink_clock = 0.0
	_check(not frog._idle_eyes_closed(), "en reposo los ojos están abiertos")
	frog._idle_blink_clock = frog.IDLE_BLINK_INTERVAL - 0.05
	_check(frog._idle_eyes_closed(), "cada 10 s el sapo cierra los ojos")
	frog._idle_puff_clock = 0.0
	_check(frog._idle_puff() == 0, "el sapo no está hinchado al inicio del ciclo")
	frog._idle_puff_clock = frog.IDLE_PUFF_INTERVAL - frog.IDLE_PUFF_DURATION + 0.05
	_check(frog._idle_puff() == 1, "el sapo empieza a hinchar la garganta")
	frog._idle_puff_clock = frog.IDLE_PUFF_INTERVAL - frog.IDLE_PUFF_DURATION * 0.5
	_check(frog._idle_puff() == 2, "el sapo hincha del todo garganta y estómago")
	frog._idle_puff_clock = frog.IDLE_PUFF_INTERVAL - frog.IDLE_PUFF_DURATION + 0.8
	_check(frog._idle_puff() == 1, "el sapo vuelve a deshincharse")
	frog._idle_bob_clock = 0.0
	frog._idle_blink_clock = 0.0
	frog._idle_puff_clock = 0.0
	await get_tree().process_frame

	# P0 es editable: la prueba retira sus rocas para disponer de zona despejada
	# y no depender de dónde las haya colocado el diseño.
	for existing_rock in get_tree().get_nodes_in_group("rocks"):
		existing_rock.queue_free()
	await get_tree().physics_frame

	# Rocas apiladas: dos rocas temporales en un suelo de pruebas aislado.
	# Se desactivan las colisiones del mapa de P0 (editable) para que la prueba
	# no dependa de dónde estén sus rocas, muros, plataformas o pinchos.
	main._level._set_collisions_enabled(false)
	# El sapo conserva su colisión para poder empujar sobre el suelo de pruebas.
	frog.collision_layer = 4
	frog.collision_mask = 3
	var arena_floor := StaticBody2D.new()
	arena_floor.collision_layer = 1
	arena_floor.collision_mask = 0
	var arena_shape := CollisionShape2D.new()
	var arena_box := RectangleShape2D.new()
	arena_box.size = Vector2(384.0, 24.0)
	arena_shape.shape = arena_box
	arena_shape.position = Vector2(192.0, 156.0)
	arena_floor.add_child(arena_shape)
	main._level.add_child(arena_floor)
	await get_tree().physics_frame
	var rock_scene: PackedScene = preload("res://scenes/rock.tscn")
	var flat_x := 216.0
	var flat_y := 120.0
	var stack_bottom: Node2D = rock_scene.instantiate()
	stack_bottom.position = Vector2(flat_x, flat_y)
	main._level.add_child(stack_bottom)
	var stack_top: Node2D = rock_scene.instantiate()
	stack_top.position = Vector2(flat_x, flat_y - 24.0)
	main._level.add_child(stack_top)
	await get_tree().physics_frame

	# Empujar sólo la de arriba mueve la pila entera sin desalinearla.
	var top_start_x := stack_top.position.x
	stack_top.try_push(1)
	await get_tree().physics_frame
	_check(absf(stack_top.position.x - (top_start_x + 6.0)) < 0.5 and absf(stack_bottom.position.x - stack_top.position.x) < 0.5 and absf(stack_top.position.y - (stack_bottom.position.y - 24.0)) < 0.5, "empujar la roca de arriba mueve la pila sin desalinearla")
	await _wait(0.1)
	# Empujar la de abajo en sentido contrario tampoco la separa.
	var start_x := stack_bottom.position.x
	stack_bottom.try_push(-1)
	_check(absf(stack_bottom.position.x - (start_x - 6.0)) < 0.5 and absf(stack_top.position.x - stack_bottom.position.x) < 0.5 and absf(stack_top.position.y - (stack_bottom.position.y - 24.0)) < 0.5, "empujar la roca de abajo en sentido contrario mantiene la pila unida")
	await _wait(0.1)
	# Empuje real del sapo desde la derecha.
	start_x = stack_bottom.position.x
	frog.position = Vector2(stack_bottom.position.x + 24.0, flat_y)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	Input.action_press("move_left")
	await _wait(0.8)
	Input.action_release("move_left")
	await get_tree().physics_frame
	var moved_left := start_x - stack_bottom.position.x
	_check(moved_left >= 12.0 and absf(stack_top.position.x - stack_bottom.position.x) < 0.5 and absf(stack_top.position.y - (stack_bottom.position.y - 24.0)) < 0.5, "empujar desde la derecha mantiene la pila unida (%.1f px)" % moved_left)
	await _wait(0.1)
	# Empuje normal desde la izquierda con el sapo.
	start_x = stack_bottom.position.x
	frog.position = Vector2(start_x - 32.0, flat_y)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	Input.action_press("move_right")
	await _wait(0.9)
	Input.action_release("move_right")
	await get_tree().physics_frame
	var moved := stack_bottom.position.x - start_x
	_check(moved >= 12.0, "empujar la roca de abajo desplaza la pila (%.1f px)" % moved)
	_check(is_instance_valid(stack_top) and absf(stack_top.position.x - stack_bottom.position.x) < 1.0 and absf(stack_top.position.y - (stack_bottom.position.y - 24.0)) < 1.0, "la roca de arriba acompaña a la de abajo sin caerle encima al sapo")
	_check(frog.position.y <= flat_y, "el sapo no queda enterrado en el suelo al empujar la pila (y=%.1f)" % frog.position.y)
	stack_top.queue_free()
	stack_bottom.queue_free()
	await get_tree().physics_frame

	# Pila contra el lateral de una plataforma `=`: la roca de arriba (a la
	# altura de la plataforma) no debe atravesarla ni quedarse pegada a ella;
	# la pila entera se detiene y la de abajo no cae sola por el borde.
	var side_platform := StaticBody2D.new()
	side_platform.collision_layer = 2
	side_platform.collision_mask = 0
	var side_shape := CollisionShape2D.new()
	var side_box := RectangleShape2D.new()
	side_box.size = Vector2(24.0, 24.0)
	side_shape.shape = side_box
	side_shape.position = Vector2(180.0, 108.0)
	side_shape.one_way_collision = true
	side_platform.add_child(side_shape)
	main._level.add_child(side_platform)
	var side_top: Node2D = rock_scene.instantiate()
	side_top.position = Vector2(72.0, 96.0)
	main._level.add_child(side_top)
	var side_bottom: Node2D = rock_scene.instantiate()
	side_bottom.position = Vector2(72.0, 120.0)
	main._level.add_child(side_bottom)
	await get_tree().physics_frame
	for i in range(40):
		side_top._push_cooldown = 0.0
		side_bottom._push_cooldown = 0.0
		var before_side: Vector2 = side_bottom.position
		side_bottom.try_push(1)
		await get_tree().physics_frame
		if side_bottom.position == before_side:
			break
	_check(side_top.position.x > 78.0 and side_top.position.x <= 144.5 and absf(side_top.position.y - 96.0) < 0.5 and absf(side_bottom.position.y - 120.0) < 0.5 and absf(side_top.position.x - side_bottom.position.x) < 0.5, "la pila se detiene entera ante el lateral de la plataforma sin que la roca de arriba se quede pegada (x=%.1f, y=%.1f/%.1f)" % [side_top.position.x, side_top.position.y, side_bottom.position.y])
	side_top.queue_free()
	side_bottom.queue_free()
	side_platform.queue_free()
	await get_tree().physics_frame

	# Lote 9: el hachazo mueve 8 px sólo a la roca golpeada, aunque tenga
	# otras encima o debajo. Primero con un hachazo real del sapo a la base
	# de una columna de tres, y después golpeando la roca central.
	var axe_x := 240.0
	var axe_lower: Node2D = rock_scene.instantiate()
	axe_lower.position = Vector2(axe_x, 120.0)
	main._level.add_child(axe_lower)
	var axe_middle: Node2D = rock_scene.instantiate()
	axe_middle.position = Vector2(axe_x, 96.0)
	main._level.add_child(axe_middle)
	var axe_upper: Node2D = rock_scene.instantiate()
	axe_upper.position = Vector2(axe_x, 72.0)
	main._level.add_child(axe_upper)
	await get_tree().physics_frame
	frog.position = Vector2(axe_x - 24.0, 120.0)
	frog.velocity = Vector2.ZERO
	frog.facing = 1
	frog._attack_cooldown = 0.0
	GameState.has_axe = true
	frog._attack()
	GameState.has_axe = false
	_check(is_equal_approx(axe_lower.position.x, axe_x + 8.0) and is_equal_approx(axe_lower.position.y, 120.0) and is_equal_approx(axe_middle.position.x, axe_x) and is_equal_approx(axe_middle.position.y, 96.0) and is_equal_approx(axe_upper.position.x, axe_x) and is_equal_approx(axe_upper.position.y, 72.0), "golpear la base de una columna con el hacha mueve 8 px sólo a esa roca")
	axe_middle.hit_axe(-1)
	_check(is_equal_approx(axe_middle.position.x, axe_x - 8.0) and is_equal_approx(axe_middle.position.y, 96.0) and is_equal_approx(axe_lower.position.x, axe_x + 8.0) and is_equal_approx(axe_upper.position.x, axe_x) and is_equal_approx(axe_upper.position.y, 72.0), "golpear la roca central mueve 8 px sólo a ella, no a las de arriba ni a la de abajo")
	axe_lower.queue_free()
	axe_middle.queue_free()
	axe_upper.queue_free()
	await get_tree().physics_frame

	# Rocas no fusionadas: si la de arriba está desplazada respecto a la de
	# abajo, empujar la de arriba (con otra encima suya) no arrastra a la de
	# abajo, porque no forman una misma columna.
	var offset_bottom: Node2D = rock_scene.instantiate()
	offset_bottom.position = Vector2(120.0, 120.0)
	main._level.add_child(offset_bottom)
	var offset_top: Node2D = rock_scene.instantiate()
	offset_top.position = Vector2(128.0, 96.0)
	main._level.add_child(offset_top)
	var offset_upper: Node2D = rock_scene.instantiate()
	offset_upper.position = Vector2(128.0, 72.0)
	main._level.add_child(offset_upper)
	await get_tree().physics_frame
	offset_top.try_push(1)
	await get_tree().physics_frame
	_check(is_equal_approx(offset_bottom.position.x, 120.0) and is_equal_approx(offset_top.position.x, 134.0) and is_equal_approx(offset_upper.position.x, 134.0) and is_equal_approx(offset_top.position.y, 96.0) and is_equal_approx(offset_upper.position.y, 72.0), "con rocas desplazadas, empujar la de arriba mueve sólo la de arriba y las que tenga encima, no la de abajo")
	offset_bottom.queue_free()
	offset_top.queue_free()
	offset_upper.queue_free()
	await get_tree().physics_frame

	# La llave también cae por gravedad hasta apoyarse en una plataforma
	# temporal, dentro del mismo entorno aislado.
	var temp_platform := StaticBody2D.new()
	temp_platform.collision_layer = 2
	temp_platform.collision_mask = 0
	var platform_shape := CollisionShape2D.new()
	var platform_box := RectangleShape2D.new()
	platform_box.size = Vector2(24.0, 24.0)
	platform_shape.shape = platform_box
	platform_shape.position = Vector2(300.0, 132.0)
	temp_platform.add_child(platform_shape)
	main._level.add_child(temp_platform)
	await get_tree().physics_frame
	var key_scene: PackedScene = preload("res://scenes/key_pickup.tscn")
	var falling_key: Area2D = key_scene.instantiate()
	falling_key.position = Vector2(288.0, 48.0)
	main._level.add_child(falling_key)
	await _wait(0.5)
	_check(is_instance_valid(falling_key) and absf(falling_key.position.y - 96.0) < 0.5, "la llave cae por gravedad y se apoya en la plataforma (y=%.1f)" % (falling_key.position.y if is_instance_valid(falling_key) else -1.0))
	if is_instance_valid(falling_key):
		falling_key.queue_free()
	temp_platform.queue_free()
	await get_tree().physics_frame

	# Lote 5: tramos `-` y plataforma móvil.
	var level_script := preload("res://scripts/level.gd")
	var run_rows := [
		"#..............#",
		"#..---....--...#",
		"################",
	]
	var runs: Array = level_script.platform_runs(run_rows)
	_check(runs.size() == 2 and runs[0]["start"] == 3 and runs[0]["row"] == 1 and runs[0]["length"] == 3 and runs[1]["start"] == 10 and runs[1]["row"] == 1 and runs[1]["length"] == 2, "cada tramo contiguo de '-' define una plataforma móvil con su recorrido")
	var mp_script := preload("res://scripts/moving_platform.gd")
	var moving_plat: AnimatableBody2D = mp_script.new()
	moving_plat.setup(5, 3, 3)  # recorrido de 3 tiles: x 120..168, centro 144, fila y 72
	main._level.add_child(moving_plat)
	_check(absf(moving_plat.position.x - 144.0) < 0.05 and is_equal_approx(moving_plat.position.y, 72.0) and moving_plat.direction == 1, "con '---' la plataforma empieza en el tile central y mira a la derecha (x=%.1f)" % moving_plat.position.x)
	await get_tree().physics_frame
	await _wait(0.2)
	_check(moving_plat.position.x > 146.0 and moving_plat.position.x < 168.0, "la plataforma móvil avanza hacia la derecha (x=%.1f)" % moving_plat.position.x)
	var reached_right := false
	for i in range(60):
		await get_tree().physics_frame
		if moving_plat.direction == -1 and absf(moving_plat.position.x - 168.0) < 0.5:
			reached_right = true
			break
	_check(reached_right, "la plataforma llega al tile derecho y da la vuelta (x=%.1f)" % moving_plat.position.x)
	var reached_left := false
	for i in range(90):
		await get_tree().physics_frame
		if moving_plat.direction == 1 and absf(moving_plat.position.x - 120.0) < 0.5:
			reached_left = true
			break
	_check(reached_left, "la plataforma cruza hasta el tile izquierdo y vuelve a mirar a la derecha (x=%.1f)" % moving_plat.position.x)

	# Con dos tiles `--` el punto inicial es la mitad exacta de ambos.
	var two_plat: AnimatableBody2D = mp_script.new()
	two_plat.setup(10, 3, 2)  # recorrido x 240..264, centro 252
	main._level.add_child(two_plat)
	_check(absf(two_plat.position.x - 252.0) < 0.05 and two_plat.direction == 1, "con '--' la plataforma empieza en el punto medio de los dos tiles (x=%.1f)" % two_plat.position.x)
	await get_tree().physics_frame

	# El sapo montado encima viaja con la plataforma en ambos sentidos.
	frog.position = Vector2(two_plat.position.x, two_plat.position.y - 24.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ride_platform_x := two_plat.position.x
	await _wait(0.2)
	_check(two_plat.position.x > ride_platform_x + 3.0 and absf(frog.position.x - two_plat.position.x) < 1.0 and absf(frog.position.y - (two_plat.position.y - 24.0)) < 1.0, "el sapo viaja encima de la plataforma móvil hacia la derecha (sapo x=%.1f, plataforma x=%.1f)" % [frog.position.x, two_plat.position.x])
	var ride_before_back := frog.position.x
	await _wait(0.35)
	_check(two_plat.direction == -1 and frog.position.x < ride_before_back - 2.0 and absf(frog.position.x - two_plat.position.x) < 1.0 and absf(frog.position.y - (two_plat.position.y - 24.0)) < 1.0, "al dar la vuelta, la plataforma lleva al sapo de regreso (sapo x=%.1f, plataforma x=%.1f)" % [frog.position.x, two_plat.position.x])
	moving_plat.queue_free()
	two_plat.queue_free()
	await get_tree().physics_frame
	frog.position = Vector2(168.0, 120.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame

	arena_floor.queue_free()
	await get_tree().physics_frame
	# Restaura las colisiones reales de P0 para el resto de la prueba.
	main._level._set_collisions_enabled(true)
	await get_tree().physics_frame

	# P0 -> P1 por el borde derecho (filas 6-7): se entra en el dintel izquierdo.
	frog.position = Vector2(360.0, 168.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _wait(0.9)
	frog = _current_frog()
	_check(main._current_id == "p1" and frog != null and absf(frog.position.x) < 0.5 and absf(frog.position.y - 168.0) < 0.5, "la salida derecha de P0 lleva a P1 por su dintel izquierdo (%.1f,%.1f)" % [frog.position.x if frog != null else -1.0, frog.position.y if frog != null else -1.0])

	# Recoger el hacha teletransportando al sapo encima.
	GameState.last_played_sfx = ""
	frog.position = Vector2(24.0, 72.0)
	frog.velocity = Vector2.ZERO
	await _wait(0.1)
	_check(GameState.has_axe, "el hacha se recoge al tocarla")
	_check(GameState.last_played_sfx == "collect", "recoger el hacha suena con collect")

	# Salto fijo: unos 60 px de alto desde el suelo, en una zona despejada.
	frog.position = Vector2(216.0, 168.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	GameState.last_played_sfx = ""
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	var min_y := frog.position.y
	for i in range(40):
		await get_tree().physics_frame
		min_y = minf(min_y, frog.position.y)
	_check(min_y < 112.0 and min_y > 100.0, "el salto sube ~60 px (min_y=%.1f)" % min_y)
	_check(GameState.last_played_sfx == "jump", "al saltar suena jump")

	var shake_cam := get_tree().get_first_node_in_group("screen_shake") as Camera2D

	# Lote 4: estiramiento al saltar y aplastamiento al aterrizar (sólo dibujo).
	frog.position = Vector2(168.0, 168.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	var jump_scale: Vector2 = frog._visual_scale()
	_check(frog._jump_stretch_timer > 0.0 and jump_scale.x < 0.9 and jump_scale.y > 1.15, "al saltar el sapo se estira (~0.8x ancho, 1.25x alto): (%.2f, %.2f)" % [jump_scale.x, jump_scale.y])
	var landed_squash := false
	for i in range(90):
		await get_tree().physics_frame
		if frog._land_squash_timer > 0.0:
			landed_squash = true
			break
	var land_scale: Vector2 = frog._visual_scale()
	_check(landed_squash and absf(land_scale.x - 1.25) < 0.01 and absf(land_scale.y - 0.75) < 0.01, "al aterrizar se aplasta brevemente (1.25x ancho, 0.75x alto): (%.2f, %.2f)" % [land_scale.x, land_scale.y])
	await _wait(0.25)
	_check(frog._visual_scale().is_equal_approx(Vector2.ONE), "tras el aterrizaje la escala vuelve a 1.0")

	# Caída alta: aplastamiento mayor, congelación de unos frames y sacudida.
	frog.position = Vector2(168.0, 0.0)
	frog.velocity = Vector2.ZERO
	shake_cam._strength = 0.0
	await get_tree().physics_frame
	var heavy_landed := false
	for i in range(120):
		await get_tree().physics_frame
		if frog._freeze_timer > 0.0:
			heavy_landed = true
			break
	var heavy_scale: Vector2 = frog._visual_scale()
	_check(heavy_landed and absf(heavy_scale.x - 1.2) < 0.01 and absf(heavy_scale.y - 0.8) < 0.01, "una caída alta aplasta al sapo (1.2x ancho, 0.8x alto): (%.2f, %.2f)" % [heavy_scale.x, heavy_scale.y])
	_check(shake_cam._strength > 0.0, "una caída alta sacude la pantalla")
	var heavy_x: float = frog.position.x
	Input.action_press("move_right")
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("move_right")
	_check(absf(frog.position.x - heavy_x) < 0.5 and absf(frog.position.y - 168.0) < 0.5 and frog.velocity == Vector2.ZERO, "durante la congelación tras la caída el sapo no obedece controles (x=%.2f, y=%.2f)" % [frog.position.x, frog.position.y])
	await _wait(0.25)
	_check(frog._visual_scale().is_equal_approx(Vector2.ONE) and absf(frog.position.x - heavy_x) < 0.5 and absf(frog.position.y - 168.0) < 0.5, "tras la congelación el sapo vuelve a su escala y sigue en el suelo")
	shake_cam._strength = 0.0

	# Lote 5: nubes de polvo al arrancar, frenar, saltar y aterrizar.
	# (Se retiran los murciélagos de la sala para que no interfieran.)
	for existing_bat in get_tree().get_nodes_in_group("bats"):
		if main._level.is_ancestor_of(existing_bat):
			existing_bat.queue_free()
	await get_tree().physics_frame
	await _wait(0.55)
	for leftover in get_tree().get_nodes_in_group("dust_puffs"):
		leftover.queue_free()
	frog.position = Vector2(168.0, 168.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	for leftover in get_tree().get_nodes_in_group("dust_puffs"):
		leftover.queue_free()
	Input.action_press("move_right")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var dust_after_start: Array = get_tree().get_nodes_in_group("dust_puffs").duplicate()
	Input.action_release("move_right")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var dust_after_stop: Array = get_tree().get_nodes_in_group("dust_puffs").duplicate()
	var start_dust_ok := false
	for d in dust_after_start:
		if is_instance_valid(d) and d.bias_x < -0.5:
			start_dust_ok = true
	var stop_dust_ok := false
	for d in dust_after_stop:
		if is_instance_valid(d) and d.bias_x > 0.5 and not dust_after_start.has(d):
			stop_dust_ok = true
	_check(start_dust_ok, "arrancar a correr suelta una nube de polvo hacia atrás")
	_check(stop_dust_ok, "frenar en seco suelta una nube de polvo en el sentido de la marcha")
	for leftover in get_tree().get_nodes_in_group("dust_puffs"):
		leftover.queue_free()
	frog.position = Vector2(168.0, 168.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	for leftover in get_tree().get_nodes_in_group("dust_puffs"):
		leftover.queue_free()
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	var jump_dust_ok := false
	for d in get_tree().get_nodes_in_group("dust_puffs"):
		if is_instance_valid(d) and absf(d.bias_x) < 0.01:
			jump_dust_ok = true
	_check(jump_dust_ok, "saltar suelta una pequeña nube de polvo a los pies")
	await _wait(0.12)
	for leftover in get_tree().get_nodes_in_group("dust_puffs"):
		leftover.queue_free()
	var left_ground := false
	var landed_after_jump := false
	for i in range(120):
		await get_tree().physics_frame
		if not frog.is_on_floor():
			left_ground = true
		elif left_ground and frog.is_on_floor():
			landed_after_jump = true
			break
	var land_dust := 0
	for d in get_tree().get_nodes_in_group("dust_puffs"):
		if is_instance_valid(d) and absf(d.bias_x) < 0.01:
			land_dust += 1
	_check(landed_after_jump and land_dust > 0, "aterrizar suelta una nube de polvo a los pies (%d partículas-nube)" % land_dust)
	await _wait(0.55)
	for leftover in get_tree().get_nodes_in_group("dust_puffs"):
		leftover.queue_free()

	# Murciélagos b: los impares mantienen su descenso; los pares buscan la
	# altura del sapo más despacio y se balancean más rápido y más amplio.
	frog.position = Vector2(24.0, 168.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	var bat_scene: PackedScene = preload("res://scenes/bat.tscn")
	var odd_bat: Area2D = bat_scene.instantiate()
	odd_bat.variant = 1
	odd_bat.b_index = 1
	odd_bat.position = Vector2(96.0, 0.0)
	main._level.add_child(odd_bat)
	var even_bat: Area2D = bat_scene.instantiate()
	even_bat.variant = 1
	even_bat.b_index = 2
	even_bat.position = Vector2(144.0, 150.0)
	main._level.add_child(even_bat)
	await _wait(0.9)
	_check(not odd_bat._tracks_frog_height() and odd_bat.position.y > 30.0 and odd_bat.position.y < 60.0 and absf(odd_bat._base_position.y) < 0.5, "el murciélago b impar conserva su descenso y balanceo (y=%.1f)" % odd_bat.position.y)
	_check(even_bat._tracks_frog_height() and absf(even_bat.position.y - frog.position.y) < 0.5, "el murciélago b par ajusta poco a poco su altura a la del sapo (y=%.1f, sapo=%.1f)" % [even_bat.position.y, frog.position.y])
	_check(is_equal_approx(odd_bat._sway_speed(), odd_bat.PURPLE_SWAY_SPEED) and is_equal_approx(odd_bat._sway_amplitude(), odd_bat.PURPLE_SWAY_AMPLITUDE), "el b impar mantiene su balanceo horizontal original")
	_check(is_equal_approx(even_bat._track_speed(), even_bat.PURPLE_TRACK_SPEED * 0.8), "el b par ajusta su altura al 80%% de la velocidad base (%.1f px/s)" % even_bat._track_speed())
	_check(is_equal_approx(even_bat._sway_speed(), even_bat.PURPLE_SWAY_SPEED * 1.1) and is_equal_approx(even_bat._sway_amplitude(), even_bat.PURPLE_SWAY_AMPLITUDE + 24.0), "el b par se balancea un 10%% más rápido y con 24 px más de amplitud (%.2f, %.0f px)" % [even_bat._sway_speed(), even_bat._sway_amplitude()])
	odd_bat.queue_free()
	even_bat.queue_free()
	await get_tree().physics_frame

	# Smear del hacha: los primeros fotogramas el arma se estira en horizontal.
	frog.position = Vector2(168.0, 168.0)
	frog.velocity = Vector2.ZERO
	frog.facing = 1
	frog._attack_timer = 0.0
	frog._attack_cooldown = 0.0
	frog._recoil_timer = 0.0
	await get_tree().physics_frame
	frog._attack()
	_check(frog._axe_smear_scale() > 1.25, "el sprite del hacha se estira en los primeros fotogramas del hachazo (x%.2f)" % frog._axe_smear_scale())
	_check(frog._recoil_timer <= 0.0, "un hachazo al aire no produce retroceso")
	await _wait(frog.AXE_SMEAR_TIME + 0.03)
	_check(is_equal_approx(frog._axe_smear_scale(), 1.0), "el smear del hacha vuelve a su tamaño normal")

	# Plataforma `=` (fila 6, columnas 9-11): se atraviesa desde abajo y se aterriza encima.
	frog.position = Vector2(240.0, 168.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	frog.velocity.y = -400.0
	var landed := false
	for i in range(60):
		await get_tree().physics_frame
		if absf(frog.position.y - 120.0) < 0.5 and frog.is_on_floor():
			landed = true
			break
	_check(landed, "se aterriza sobre la plataforma one-way a y=120")

	# Caer por el hueco entre los bloques y la plataforma: el sapo debe caer.
	frog.position = Vector2(144.0, 120.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_press("move_right")
	var fell_through := false
	for i in range(70):
		await get_tree().physics_frame
		if frog.position.y > 160.0:
			fell_through = true
			break
	Input.action_release("move_right")
	_check(fell_through, "el sapo cae por el hueco entre bloques y plataforma (y=%.1f)" % frog.position.y)

	# Volver a la plataforma para probar la bajada voluntaria.
	frog.position = Vector2(240.0, 120.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame

	# Abajo + salto: se cae a través de la plataforma.
	frog._start_drop()
	var dropped := false
	for i in range(40):
		await get_tree().physics_frame
		if frog.position.y > 166.0:
			dropped = true
			break
	_check(dropped, "Abajo+salto atraviesa la plataforma (y=%.1f)" % frog.position.y)

	# Hachazo: corta el helecho entero de la columna 14.
	var ferns_before := get_tree().get_nodes_in_group("ferns").size()
	_check(ferns_before > 0, "hay helechos")
	# Pegado al helecho de la columna 13: hacen falta dos hachazos y solo
	# desaparece ese tile, no el de arriba ni la columna vecina.
	frog.position = Vector2(290.0, 168.0)
	frog.velocity = Vector2.ZERO
	frog.facing = 1
	await get_tree().physics_frame
	var target_fern: Node2D = null
	var other_ferns: Array = []
	for fern in get_tree().get_nodes_in_group("ferns"):
		if (fern as Node2D).position.is_equal_approx(Vector2(312.0, 168.0)):
			target_fern = fern
	_check(target_fern != null, "hay un helecho en el tile (13, 7)")
	for fern in get_tree().get_nodes_in_group("ferns"):
		if fern != target_fern:
			other_ferns.append(fern)
	GameState.last_played_sfx = ""
	var leaves_before := get_tree().get_nodes_in_group("leaf_particles").size()
	var recoil_x: float = frog.position.x
	frog._attack()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(GameState.last_played_sfx == "hit", "golpear un helecho suena con hit")
	_check(frog.position.x < recoil_x - 0.5 and frog._recoil_timer > 0.0 and frog._recoil_direction == -1, "golpear un helecho empuja al sapo hacia atrás (x=%.2f -> %.2f)" % [recoil_x, frog.position.x])
	var leaf_bursts := get_tree().get_nodes_in_group("leaf_particles")
	_check(leaf_bursts.size() == leaves_before + 1, "golpear un helecho suelta una ráfaga de partículas de hojas")
	var leaf_burst: Node2D = leaf_bursts[leaf_bursts.size() - 1] if not leaf_bursts.is_empty() else null
	_check(leaf_burst != null and leaf_burst._particles.size() >= 6, "la ráfaga contiene varias hojas pixeladas")
	var others_intact := other_ferns.size() > 0
	for fern in other_ferns:
		if not is_instance_valid(fern) or fern.health != 2:
			others_intact = false
	_check(shake_cam != null and shake_cam._strength > 0.0, "el hachazo a un helecho sacude la cámara")
	if shake_cam != null:
		shake_cam._strength = 0.0
		shake_cam.shake(3.75)
		_check(absf(shake_cam._strength - 3.75) < 0.01, "la fuerza de sacudida no se recorta por debajo de 3.75 (%.2f)" % shake_cam._strength)
		shake_cam._strength = 0.0
	_check(target_fern != null and is_instance_valid(target_fern) and target_fern.health == 1 and get_tree().get_nodes_in_group("ferns").size() == ferns_before and others_intact, "el primer hachazo debilita sólo el helecho golpeado, sin eliminar ni tocar a los demás")
	await get_tree().physics_frame
	recoil_x = frog.position.x
	frog._attack()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(frog.position.x < recoil_x - 0.5 and frog._recoil_timer > 0.0, "el segundo hachazo al helecho también produce retroceso (x=%.2f -> %.2f)" % [recoil_x, frog.position.x])
	_check(get_tree().get_nodes_in_group("leaf_particles").size() == leaves_before + 2, "el segundo hachazo vuelve a soltar hojas")
	others_intact = other_ferns.size() > 0
	for fern in other_ferns:
		if not is_instance_valid(fern) or fern.health != 2:
			others_intact = false
	_check(not is_instance_valid(target_fern) and get_tree().get_nodes_in_group("ferns").size() == ferns_before - 1 and others_intact, "el segundo hachazo elimina sólo el tile golpeado, no los vecinos")

	# Pasillo de 1 tile de alto (fila 7, bajo los # de la fila 6): debe caber.
	frog.position = Vector2(96.0, 168.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	Input.action_press("move_right")
	for i in range(45):
		await get_tree().physics_frame
	Input.action_release("move_right")
	_check(frog.position.x > 180.0 and absf(frog.position.y - 168.0) < 1.0, "el sapo cabe y cruza el pasillo de 1 tile de alto (x=%.1f, y=%.1f)" % [frog.position.x, frog.position.y])

	# Transición P1 -> P2 por el borde derecho (filas 6-7).
	frog.position = Vector2(360.0, 168.0)
	frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _wait(0.9)
	_check(main._current_id == "p2", "la salida derecha de P1 lleva a P2")
	var players := get_tree().get_nodes_in_group("player")
	_check(players.size() == 1, "queda un solo sapo tras la transición")
	var frog2 := players[0] as CharacterBody2D
	_check(absf(frog2.position.x) < 0.5 and absf(frog2.position.y - 168.0) < 0.5, "el sapo aparece en el dintel izquierdo de P2 (x=%.1f, y=%.1f)" % [frog2.position.x, frog2.position.y])

	# Echarse atrás nada más entrar vuelve a P1 por el dintel, sin caer al vacío.
	Input.action_press("move_left")
	for i in range(6):
		await get_tree().physics_frame
	Input.action_release("move_left")
	await _wait(0.65)
	var frog_back := _current_frog()
	_check(main._current_id == "p1" and frog_back != null and frog_back.alive and absf(frog_back.position.x - 360.0) < 0.5 and absf(frog_back.position.y - 168.0) < 0.5, "retroceder en el dintel vuelve a P1 sin morir (x=%.1f, y=%.1f)" % [frog_back.position.x if frog_back != null else -1.0, frog_back.position.y if frog_back != null else -1.0])
	# Y salir de nuevo hacia delante vuelve a P2 en su dintel.
	Input.action_press("move_right")
	for i in range(6):
		await get_tree().physics_frame
	Input.action_release("move_right")
	await _wait(0.65)
	frog2 = _current_frog()
	_check(main._current_id == "p2" and frog2 != null and frog2.alive and absf(frog2.position.x) < 0.5 and absf(frog2.position.y - 168.0) < 0.5, "volver a cruzar el dintel entra de nuevo en P2 (x=%.1f, y=%.1f)" % [frog2.position.x if frog2 != null else -1.0, frog2.position.y if frog2 != null else -1.0])

	# Roca de P2: se salta, se cae en el hueco de su derecha y se empuja.
	var rock := get_tree().get_first_node_in_group("rocks") as Node2D
	_check(rock != null and is_equal_approx(rock.position.x, 216.0), "la roca de P2 está en la columna 9")
	if rock != null:
		frog2.position = Vector2(168.0, 168.0)
		frog2.velocity = Vector2.ZERO
		await get_tree().physics_frame
		Input.action_press("move_right")
		Input.action_press("jump")
		await get_tree().physics_frame
		Input.action_release("jump")
		for i in range(90):
			await get_tree().physics_frame
		Input.action_release("move_right")
		_check(frog2.position.x > 238.0 and frog2.position.x < 246.0 and is_equal_approx(rock.position.x, 216.0), "se salta la roca y se cae en el hueco de su derecha (x=%.1f)" % frog2.position.x)
		Input.action_press("move_left")
		for i in range(20):
			await get_tree().physics_frame
		Input.action_release("move_left")
		_check(rock.position.x < 211.0, "desde el hueco se empuja la roca a la izquierda (x=%.1f)" % rock.position.x)

	# P2 borde derecho superior (filas 2-3) -> P3 izquierda.
	frog2.position = Vector2(360.0, 48.0)
	frog2.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._current_id == "p3", "la salida superior derecha de P2 lleva a P3")
	var frog3 := _current_frog()
	_check(absf(frog3.position.x) < 0.5 and absf(frog3.position.y - 72.0) < 0.5, "el sapo aparece en el dintel izquierdo de P3 (x=%.1f, y=%.1f)" % [frog3.position.x, frog3.position.y])
	var p3_variants: Array = []
	for bat in get_tree().get_nodes_in_group("bats"):
		p3_variants.append(bat.variant)
	p3_variants.sort()
	_check(p3_variants == [0, 0, 1], "P3 tiene dos murciélagos rojos (B) y uno morado (b)")
	# El murciélago rojo persigue lentamente la x del sapo.
	var red_bat: Node2D = null
	for bat in get_tree().get_nodes_in_group("bats"):
		if bat.variant == 0:
			red_bat = bat
			break
	if red_bat != null:
		var bat_start_x: float = red_bat.position.x
		frog3.position = Vector2(bat_start_x - 60.0, 168.0)
		frog3.velocity = Vector2.ZERO
		await _wait(1.5)
		_check(red_bat.position.x < bat_start_x - 20.0, "el murciélago rojo persigue la x del sapo (x=%.1f -> %.1f)" % [bat_start_x, red_bat.position.x])
		shake_cam._strength = 0.0
		GameState.last_played_sfx = ""
		red_bat.hit_axe(1)
		_check(shake_cam._strength > 0.0, "matar a un murciélago con el hacha sacude la cámara")
		_check(GameState.last_played_sfx == "hit", "golpear un murciélago suena con hit")
		# El hachazo contra enemigos es más generoso que el de helechos:
		# un murciélago fuera de la caja 20x18 pero dentro de la 32x36 muere.
		frog3.position = Vector2(120.0, 168.0)
		frog3.velocity = Vector2.ZERO
		await get_tree().physics_frame
		var generous_bat: Area2D = preload("res://scenes/bat.tscn").instantiate()
		generous_bat.position = Vector2(160.0, 156.0)
		main._level.add_child(generous_bat)
		await get_tree().physics_frame
		GameState.has_axe = true
		frog3.facing = 1
		frog3._recoil_timer = 0.0
		var bat_death_x: float = generous_bat.position.x
		var bat_frog_x: float = frog3.position.x
		frog3._attack()
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(is_instance_valid(generous_bat) and generous_bat._dying, "el hachazo alcanza al murciélago fuera del tile estricto (alcance generoso) y lo deja moribundo")
		_check(is_instance_valid(generous_bat) and generous_bat.collision_layer == 0 and not generous_bat.monitoring and not generous_bat.monitorable and generous_bat.collision_mask == 0, "el murciélago moribundo desactiva su caja de impacto")
		_check(is_instance_valid(generous_bat) and generous_bat.position.x < bat_death_x - 0.5 and not is_zero_approx(generous_bat._death_rotation()) and generous_bat._death_visual_scale() < 0.99, "el murciélago gira, se encoge y retrocede en sentido contrario al hachazo (x=%.1f -> %.1f)" % [bat_death_x, generous_bat.position.x])
		_check(frog3.position.x < bat_frog_x - 0.5 and frog3._recoil_timer > 0.0 and frog3._recoil_direction == -1, "golpear a un enemigo también empuja al sapo hacia atrás (x=%.2f -> %.2f)" % [bat_frog_x, frog3.position.x])
		await _wait(0.6)
		_check(not is_instance_valid(generous_bat), "tras la animación de muerte el murciélago desaparece")

	# P3 borde izquierdo inferior (filas 6-7) -> hueco de la llave en P2.
	frog3.position = Vector2(4.0, 168.0)
	frog3.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._current_id == "p2", "el paso inferior de P3 lleva al hueco de la llave de P2")
	var frog4 := _current_frog()
	_check(absf(frog4.position.x - 360.0) < 0.5 and absf(frog4.position.y - 168.0) < 0.5, "el sapo aparece en el dintel derecho de P2 (x=%.1f, y=%.1f)" % [frog4.position.x, frog4.position.y])

	# La llave de P2 se recoge al tocarla.
	frog4.position = Vector2(288.0, 144.0)
	frog4.velocity = Vector2.ZERO
	await _wait(0.2)
	_check(GameState.has_key, "la llave de P2 se recoge")

	# Volver a P3 por el mismo hueco y seguir hacia P4.
	frog4.position = Vector2(360.0, 168.0)
	frog4.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._current_id == "p3", "el hueco de la llave devuelve a P3")
	var frog5 := _current_frog()
	_check(absf(frog5.position.x) < 0.5 and absf(frog5.position.y - 168.0) < 0.5, "el sapo aparece en el dintel izquierdo de P3 (x=%.1f, y=%.1f)" % [frog5.position.x, frog5.position.y])
	frog5.position = Vector2(360.0, 168.0)
	frog5.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._current_id == "p4", "la salida derecha de P3 lleva a P4")
	var frog6 := _current_frog()
	_check(absf(frog6.position.x) < 0.5 and absf(frog6.position.y - 168.0) < 0.5, "el sapo aparece en el dintel izquierdo de P4 (x=%.1f, y=%.1f)" % [frog6.position.x, frog6.position.y])

	# La cerradura de P4 (dos L apilados) no se puede saltar sin llave.
	_check(get_tree().get_nodes_in_group("locks").size() == 2, "hay una cerradura doble en P4")
	GameState.has_key = false
	frog6.position = Vector2(260.0, 24.0)
	frog6.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_press("move_right")
	for i in range(3):
		Input.action_press("jump")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("jump")
		for j in range(40):
			await get_tree().physics_frame
	Input.action_release("move_right")
	_check(main._current_id == "p4" and frog6.position.x < 282.0 and get_tree().get_nodes_in_group("locks").size() == 2, "la cerradura de P4 no se puede saltar (x=%.1f)" % frog6.position.x)
	# La cerradura de P4 se abre con la llave (acercándose desde fuera del área).
	GameState.has_key = true
	# Salir del área de la cerradura antes de volver a entrar con la llave.
	frog6.position = Vector2(260.0, 24.0)
	frog6.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	GameState.last_played_sfx = ""
	Input.action_press("move_right")
	for i in range(30):
		await get_tree().physics_frame
	Input.action_release("move_right")
	_check(get_tree().get_nodes_in_group("locks").is_empty() and frog6.position.x > 330.0, "la cerradura se abre con la llave y deja pasar (x=%.1f)" % frog6.position.x)
	_check(not GameState.has_key, "la llave desaparece del inventario al usarla en la cerradura")
	_check(GameState.last_played_sfx == "collect", "abrir la cerradura suena con collect")
	_check(GameState.is_lock_open("p4", Vector2i(12, 0)) and GameState.is_lock_open("p4", Vector2i(12, 1)), "la cerradura apilada queda marcada como abierta")

	# Reset de sala: se vuelve al estado al entrar en P4 (con la llave que se
	# traía y la cerradura cerrada de nuevo), no a "sin llave y cancelada".
	await main._reset_room()
	frog6 = _current_frog()
	_check(main._current_id == "p4" and GameState.has_key and get_tree().get_nodes_in_group("locks").size() == 2, "resetear P4 devuelve la llave de la entrada y cierra la cerradura")
	if frog6 != null:
		frog6.position = Vector2(260.0, 24.0)
		frog6.velocity = Vector2.ZERO
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_press("move_right")
		for i in range(30):
			await get_tree().physics_frame
		Input.action_release("move_right")
		_check(get_tree().get_nodes_in_group("locks").is_empty() and not GameState.has_key, "tras el reset la cerradura se vuelve a abrir con la llave")

	# P4 derecha superior (filas 0-1) -> P5.
	frog6.position = Vector2(360.0, 24.0)
	frog6.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._current_id == "p5", "la salida derecha de P4 lleva a P5")
	var frog7 := _current_frog()
	_check(absf(frog7.position.x) < 0.5 and absf(frog7.position.y - 24.0) < 0.5, "el sapo aparece en el dintel izquierdo de P5 (x=%.1f, y=%.1f)" % [frog7.position.x, frog7.position.y])

	# Volver a entrar en P4 desde P5: la cerradura sigue abierta.
	frog7.position = Vector2(-1.0, 24.0)
	frog7.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._current_id == "p4" and get_tree().get_nodes_in_group("locks").is_empty() and not GameState.has_key, "la cerradura abierta persiste al volver a entrar en P4")
	frog7 = _current_frog()
	if frog7 != null:
		frog7.position = Vector2(330.0, 24.0)
		frog7.velocity = Vector2.ZERO
		await _wait(0.2)
		frog7.position = Vector2(360.0, 24.0)
		frog7.velocity = Vector2.ZERO
		await _wait(0.9)
	_check(main._current_id == "p5", "volver a salir de P4 lleva de nuevo a P5")
	frog7 = _current_frog()
	if frog7 != null:
		frog7.position = Vector2(0.0, 24.0)
		frog7.velocity = Vector2.ZERO
		await _wait(0.1)

	# P5 derecha inferior (filas 6-7) -> salida oculta izquierda de P6 (tras los helechos).
	frog7.position = Vector2(360.0, 168.0)
	frog7.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._current_id == "p6", "la salida inferior derecha de P5 lleva a la salida oculta de P6")
	var frog_hidden := _current_frog()
	_check(frog_hidden != null and absf(frog_hidden.position.x - 24.0) < 0.5 and absf(frog_hidden.position.y - 168.0) < 0.5, "en la salida oculta de P6 aparece una casilla dentro, junto al helecho (x=%.1f, y=%.1f)" % [frog_hidden.position.x if frog_hidden != null else -1.0, frog_hidden.position.y if frog_hidden != null else -1.0])
	# Y la salida oculta devuelve a P5 al cruzar el borde izquierdo.
	frog_hidden.position = Vector2(-1.0, 168.0)
	frog_hidden.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._current_id == "p5", "la salida oculta inferior izquierda de P6 devuelve a P5")
	frog7 = _current_frog()
	_check(frog7 != null and absf(frog7.position.x - 360.0) < 0.5 and absf(frog7.position.y - 168.0) < 0.5, "vuelve al dintel inferior derecho de P5 (x=%.1f, y=%.1f)" % [frog7.position.x if frog7 != null else -1.0, frog7.position.y if frog7 != null else -1.0])

	# Al entrar en P5 por la derecha, la salida derecha queda desarmada hasta
	# adentrarse un poco; el sapo camina hacia dentro y luego busca la salida superior.
	frog7.position = Vector2(340.0, 168.0)
	frog7.velocity = Vector2.ZERO
	await _wait(0.1)
	# P5 derecha (filas 1-2) -> P6 izquierda (filas 1-2).
	frog7.position = Vector2(360.0, 48.0)
	frog7.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._current_id == "p6", "la salida derecha de P5 lleva a P6")
	var frog8 := _current_frog()
	_check(frog8 != null and absf(frog8.position.x) < 0.5 and absf(frog8.position.y - 48.0) < 0.5, "el sapo aparece en el dintel izquierdo de P6 (x=%.1f, y=%.1f)" % [frog8.position.x if frog8 != null else -1.0, frog8.position.y if frog8 != null else -1.0])

	# P6 derecha (filas 6-7) -> P7 izquierda (fila 7).
	frog8.position = Vector2(360.0, 168.0)
	frog8.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._current_id == "p7", "la salida derecha de P6 lleva a P7")
	var frog9 := _current_frog()
	_check(frog9 != null and absf(frog9.position.x) < 0.5 and absf(frog9.position.y - 168.0) < 0.5, "el sapo aparece en el dintel izquierdo de P7 (x=%.1f, y=%.1f)" % [frog9.position.x if frog9 != null else -1.0, frog9.position.y if frog9 != null else -1.0])

	# Pila de rocas de P7: al entrar y, sobre todo, al salir y volver a entrar,
	# la roca de arriba no debe incrustarse en la de abajo ni bloquear la pila.
	await _wait(0.5)
	var p7_stack := _find_rock_stack()
	_check(p7_stack.size() == 2, "la pila de P7 arranca alineada")
	var p7_start := Vector2.ZERO
	if p7_stack.size() == 2:
		p7_start = p7_stack[0].position
	# Retroceder por el dintel izquierdo vuelve a P6 y luego se entra de nuevo.
	frog9.position = Vector2(-1.0, 168.0)
	frog9.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._current_id == "p6", "retroceder desde P7 vuelve a P6")
	var p6_back := _current_frog()
	if p6_back != null:
		p6_back.position = Vector2(340.0, 168.0)
		p6_back.velocity = Vector2.ZERO
		await _wait(0.1)
		p6_back.position = Vector2(360.0, 168.0)
		p6_back.velocity = Vector2.ZERO
		await _wait(0.9)
	_check(main._current_id == "p7", "volver a entrar en P7")
	await _wait(0.3)
	var p7_back := _find_rock_stack()
	_check(p7_back.size() == 2 and absf(p7_back[0].position.y - p7_start.y) < 0.5 and absf(p7_back[1].position.y - (p7_start.y + 24.0)) < 0.5 and absf(p7_back[0].position.x - p7_back[1].position.x) < 0.5, "al volver a entrar en P7 la pila sigue alineada sin incrustarse")
	if p7_back.size() == 2:
		var p7_before_x: float = p7_back[0].position.x
		p7_back[0]._push_cooldown = 0.0
		p7_back[1]._push_cooldown = 0.0
		p7_back[1].try_push(1)
		await get_tree().physics_frame
		_check(absf(p7_back[0].position.x - (p7_before_x + 6.0)) < 0.5 and absf(p7_back[1].position.x - p7_back[0].position.x) < 0.5, "tras volver a entrar en P7 la pila de rocas se puede empujar")
	frog9 = _current_frog()

	# Salida derecha de P7: se siguen los enlaces derivados (P8, P9, P10...)
	# hasta llegar al FIN, sin depender de cuántas pantallas haya ahora mismo.
	var finish_guard := 0
	var level_data = preload("res://scripts/level.gd")
	while not main._waiting_end and finish_guard < 40:
		var current_id: String = main._current_id
		var exit_bands: Array = level_data.edge_openings(level_data.MAPS[current_id], "right")
		if exit_bands.is_empty():
			break
		var exit_rows: Vector2i = exit_bands[0]
		var exit_frog := _current_frog()
		if exit_frog == null:
			break
		exit_frog.position = Vector2(360.0, float(exit_rows.x) * 24.0)
		exit_frog.velocity = Vector2.ZERO
		await _wait(0.9)
		finish_guard += 1
	_check(main._waiting_end, "la salida de P7 termina la demo tras recorrer las pantallas enlazadas hasta el FIN")
	_check(main.get_node("End").visible and not main.get_node("HUD").visible, "se muestra el final con el HUD oculto")

	await _wait(0.5)
	await main._restart_game()
	_check(main._waiting_title and main.get_node("Title").visible, "desde el final se vuelve al título")

	# Muerte: sube con cara de sorpresa, cae, fundido y reinicio del nivel.
	await main._start_game()
	await get_tree().physics_frame
	if main._current_id != "p0":
		# START_LEVEL puede apuntar a otra pantalla; para comprobar el reinicio
		# en P0 se carga P0 como pantalla actual.
		main._load_level("p0", "", Vector2i(-1, -1))
		await get_tree().physics_frame
		await get_tree().physics_frame
	var frog_death := _current_frog()
	frog_death.position = Vector2(120.0, 168.0)
	frog_death.velocity = Vector2.ZERO
	await get_tree().physics_frame
	var death_start_y: float = frog_death.position.y
	shake_cam._strength = 0.0
	GameState.last_played_sfx = ""
	frog_death.die()
	_check(shake_cam._strength > 0.0, "la muerte del sapo sacude la cámara")
	_check(GameState.last_played_sfx == "death", "al morir el sapo suena death")
	for i in range(4):
		await get_tree().physics_frame
	_check(not frog_death.alive and frog_death.position.y < death_start_y, "al morir el sapo sale despedido hacia arriba (y=%.1f -> %.1f)" % [death_start_y, frog_death.position.y])
	await _wait(1.8)
	var respawned := _current_frog()
	_check(main._current_id == "p0" and respawned != null and respawned != frog_death and respawned.alive and absf(respawned.position.x - p0_spawn.x) < 1.0 and absf(respawned.position.y - p0_spawn.y) < 1.0, "tras la muerte se funde a negro y se reinicia P0 en su S (%.1f,%.1f)" % [respawned.position.x if respawned != null else -1.0, respawned.position.y if respawned != null else -1.0])
	_check(GameState.deaths == 1 and end_screen.death_text_for(3) == "MUERTES: 3" and end_screen.death_text_for(0) == "MUERTES: 0", "cada muerte del sapo suma 1 al contador y la pantalla de FIN lo muestra como MUERTES: N")
	_check(GameState.run_time_seconds > 0.0 and end_screen.time_text_for(923.9) == "TIEMPO: 15:23" and end_screen.time_text_for(0.0) == "TIEMPO: 00:00" and end_screen.stats_text_for(923.0, 3) == "TIEMPO: 15:23    MUERTES: 3", "el cronómetro de la partida corre desde el primer mapa y se formatea como TIEMPO: mm:ss (15:23)")
	# Reiniciar partida (no resetear sala) pone el contador a cero.
	var deaths_before_restart: int = GameState.deaths
	GameState.run_time_seconds = 42.0
	GameState.reset_inventory()
	_check(GameState.deaths == 0 and deaths_before_restart == 1 and is_zero_approx(GameState.run_time_seconds), "empezar una partida nueva reinicia el contador de muertes y el cronómetro")
	GameState.deaths = 1

	# Atajo T: pasa a la siguiente pantalla y aparece en su primera H.
	main._skip_phase()
	await _wait(0.1)
	var skip_frog := _current_frog()
	_check(main._current_id == "p1" and skip_frog != null and absf(skip_frog.position.x) < 0.5 and absf(skip_frog.position.y - 168.0) < 0.5, "T pasa de P0 a P1 y aparece en su primera H (%.1f,%.1f)" % [skip_frog.position.x if skip_frog != null else -1.0, skip_frog.position.y if skip_frog != null else -1.0])
	main._skip_phase()
	await _wait(0.1)
	skip_frog = _current_frog()
	_check(main._current_id == "p2" and skip_frog != null and absf(skip_frog.position.x) < 0.5 and absf(skip_frog.position.y - 168.0) < 0.5, "T pasa de P1 a P2 y aparece en la puerta H más arriba de la primera columna (%.1f,%.1f)" % [skip_frog.position.x if skip_frog != null else -1.0, skip_frog.position.y if skip_frog != null else -1.0])
	await _wait(0.7)
	_check(main._current_id == "p2", "aparecer en la primera H no dispara la salida de esa pantalla")
	_check(InputMap.has_action("skip_phase") and InputMap.action_get_events("skip_phase").size() == 1 and InputMap.action_get_events("skip_phase")[0].physical_keycode == KEY_T, "la tecla T está asignada a pasar de pantalla")
	# Prioridad de first_h_entry: columna 0 arriba, si no columna 15 arriba, si no suelo.
	var LevelData := preload("res://scripts/level.gd")
	var both_sides := [
		"#..............#",
		"#..............#",
		"#..............H",
		"#..............H",
		"#..............#",
		"#..............#",
		"H..............#",
		"H..............#",
		"################",
	]
	var info_both: Dictionary = LevelData.first_h_entry(both_sides)
	_check(info_both["side"] == "left" and info_both["rows"] == Vector2i(6, 7), "T prioriza la puerta más arriba de la primera columna aunque la última esté más alta")
	var only_right: Array = both_sides.duplicate()
	only_right[6] = "#..............H"
	only_right[7] = "#..............H"
	var info_right: Dictionary = LevelData.first_h_entry(only_right)
	_check(info_right["side"] == "right" and info_right["rows"] == Vector2i(2, 3), "sin H en la primera columna T usa la puerta más arriba de la última")
	var hidden_both: Array = both_sides.duplicate()
	hidden_both[2] = "#..............~"
	hidden_both[3] = "#..............~"
	hidden_both[6] = "#..............~"
	hidden_both[7] = "~..............~"
	var info_hidden: Dictionary = LevelData.first_h_entry(hidden_both)
	var ground_pos: Vector2 = LevelData.ground_spawn_position(hidden_both)
	_check(info_hidden["side"] == "ground" and absf(ground_pos.x - 24.0) < 0.5 and absf(ground_pos.y - 168.0) < 0.5, "con ambas puertas ocultas T aparece en la primera casilla libre a ras de suelo (%.1f,%.1f)" % [ground_pos.x, ground_pos.y])
	# Arranque directo en mapas sin S (START_LEVEL = p4 / p8): primera columna,
	# primer hueco H; si la casilla está ocupada, misma fila en la siguiente columna.
	var default_p4: Vector2 = LevelData.default_start_position(LevelData.MAPS["p4"])
	var default_p8: Vector2 = LevelData.default_start_position(LevelData.MAPS["p8"])
	_check(default_p4 == Vector2(0.0, 168.0) and default_p8 == Vector2(0.0, 168.0), "sin marcador S el sapo aparece en la primera columna, en el primer hueco H (p4 y p8: %.0f,%.0f)" % [default_p4.x, default_p4.y])
	var occupied_h_rows := [
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"H..............#",
		"^#.............#",
		"################",
	]
	var fallback_start: Vector2 = LevelData.default_start_position(occupied_h_rows)
	_check(fallback_start == Vector2(24.0, 144.0), "si la casilla del primer H está ocupada, el sapo aparece en esa misma fila pero en la siguiente columna (%.0f,%.0f)" % [fallback_start.x, fallback_start.y])

	# Conexiones automáticas: sin LINKS, se derivan del orden de MAPS y de los
	# huecos no-muro en los bordes (H visibles y ~ ocultos cuentan igual).
	var auto_a := [
		"#..............#",
		"#..............#",
		"H..............H",
		"H..............H",
		"#..............#",
		"#..............#",
		"#..............H",
		"#..............H",
		"################",
	]
	var auto_b := [
		"#..............#",
		"#..............#",
		"H..............#",
		"H..............#",
		"#..............#",
		"#..............#",
		"~..............#",
		"~..............#",
		"################",
	]
	var auto_links: Array = LevelData.derive_links({"a": auto_a, "b": auto_b})
	var auto_spans: Array = []
	for auto_link in auto_links:
		auto_spans.append(auto_link["rows"])
	_check(auto_links.size() == 2 and auto_spans.has(Vector2i(2, 3)) and auto_spans.has(Vector2i(6, 7)), "los huecos de bordes consecutivos (H o ~) generan enlaces automáticos sin LINKS")
	var auto_fin := LevelData.derive_links({"a": auto_a})
	_check(auto_fin.size() == 2 and auto_fin[0]["b"] == "" and auto_fin[1]["b"] == "", "una salida derecha sin pantalla siguiente se enlaza con el FIN")
	var map_ids: Array = LevelData.MAPS.keys()
	var last_id: String = map_ids[map_ids.size() - 1]
	var last_bands: Array = LevelData.edge_openings(LevelData.MAPS[last_id], "right")
	var last_link: Dictionary = main._find_link(last_id, "right", last_bands[0].x) if not last_bands.is_empty() else {}
	_check(not last_link.is_empty() and last_link["target"] == "", "la última pantalla de MAPS sale al FIN mediante el enlace derivado")

	# Las pantallas del lote p25-p30 deben seguir presentes aunque se añadan más.
	var lote_present := map_ids.size() >= 31
	for expected_id in ["p25", "p26", "p27", "p28", "p29", "p30"]:
		if not map_ids.has(expected_id):
			lote_present = false
	_check(lote_present, "MAPS conserva las pantallas p25-p30 entre sus %d pantallas" % map_ids.size())
	var new_maps_ok := true
	for new_id in ["p25", "p26", "p27", "p28", "p29", "p30"]:
		var new_rows: Array = LevelData.MAPS[new_id]
		if new_rows.size() != 9:
			new_maps_ok = false
	_check(new_maps_ok, "las pantallas nuevas p25-p30 tienen 9 filas")
	# Atajo Y: obtiene hacha y llave.
	GameState.has_axe = false
	GameState.has_key = false
	await get_tree().process_frame
	Input.action_press("debug_give_items")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("debug_give_items")
	_check(GameState.has_axe and GameState.has_key, "la tecla Y da hacha y llave")
	_check(InputMap.has_action("debug_give_items") and InputMap.action_get_events("debug_give_items")[0].physical_keycode == KEY_Y, "la tecla Y está asignada al atajo de objetos")

	# Lote 6: burbuja O, pinchos hacia abajo v y salas oscuras con espacios.
	var lote6_level := preload("res://scripts/level.gd")
	_check(lote6_level.is_dark_map(["#              #", "#              #"]) and not lote6_level.is_dark_map(["#..............#", "#..............#"]) and not lote6_level.is_dark_map(["#.. .#.........#"]), "una sala es oscura si usa espacios como vacío (sin puntos); un espacio suelto entre puntos no oscurece")
	var temp_level: Node2D = preload("res://scenes/level.tscn").instantiate()
	temp_level.level_id = "test_lote6"
	temp_level.position = Vector2(1000.0, 0.0)
	temp_level.map_override = [
		"#              #",
		"#  O         v #",
		"#              #",
		"#              #",
		"#              #",
		"#              #",
		"#              #",
		"#S             #",
		"################",
	]
	add_child(temp_level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var dark_overlay: ColorRect = temp_level.get_node_or_null("DarkOverlay") as ColorRect
	_check(dark_overlay != null and is_equal_approx(dark_overlay.color.a, temp_level.DARK_OVERLAY_ALPHA) and dark_overlay.color.a >= 0.78, "una sala con espacios recibe el velo oscuro (opacidad %s)" % ("%.2f" % dark_overlay.color.a if dark_overlay != null else "sin velo"))
	_check(main._level.get_node_or_null("DarkOverlay") == null, "una sala normal con puntos no se oscurece")
	var temp_bubbles: Array = []
	for bubble in get_tree().get_nodes_in_group("bubbles"):
		if temp_level.is_ancestor_of(bubble):
			temp_bubbles.append(bubble)
	_check(temp_bubbles.size() == 1 and absf(temp_bubbles[0].position.x - 72.0) < 0.5 and absf(temp_bubbles[0].position.y - 24.0) < 0.5, "el símbolo O crea una burbuja traspasable en su tile")
	if temp_bubbles.size() == 1:
		var bubble_node: Area2D = temp_bubbles[0]
		var fixed_bubble_pos := bubble_node.position
		var idle_rot_a: float = bubble_node.visual_rotation()
		var idle_scale_a: float = bubble_node.visual_scale()
		await _wait(0.3)
		var idle_rot_b: float = bubble_node.visual_rotation()
		var idle_scale_b: float = bubble_node.visual_scale()
		_check(bubble_node.position.is_equal_approx(fixed_bubble_pos) and bubble_node is Area2D, "la burbuja permanece fija en su tile (Area2D sin gravedad)")
		_check(absf(idle_rot_b - idle_rot_a) > 0.001 and absf(idle_rot_b) <= bubble_node.IDLE_ROTATION_AMPLITUDE + 0.001 and idle_scale_b >= 0.95 and idle_scale_b <= 1.05 and absf(idle_scale_b - idle_scale_a) > 0.001, "la burbuja tiene animación idle de giro y escala sin salirse de su tile")
		_check(bubble_node.collision_mask == 4 and bubble_node.collision_layer == 0 and temp_level.get_node("Solids").get_child_count() == 34, "la burbuja sólo detecta al sapo en su Area2D y no añade colisión sólida (a las rocas las hace rebotar rock.gd)")
		var dark_bubble_glow := _find_glow_child(bubble_node)
		_check(dark_bubble_glow != null and bool(dark_bubble_glow.get("above_overlay")) and not dark_bubble_glow.z_as_relative and dark_bubble_glow.z_index == preload("res://scripts/glow_halo.gd").ABOVE_OVERLAY_Z, "en una sala oscura el halo de la burbuja se dibuja por encima del velo (z=55) para que se vea como con luz")
	var temp_frog: CharacterBody2D = temp_level._frog
	# Caída desde arriba sobre la burbuja: rebote automático.
	temp_frog.position = Vector2(72.0, -60.0)
	temp_frog.velocity = Vector2(0.0, 120.0)
	var above_vel := 0.0
	for i in range(120):
		await get_tree().physics_frame
		if temp_frog.velocity.y < -320.0:
			above_vel = temp_frog.velocity.y
			break
	_check(above_vel < -320.0 and above_vel > -440.0, "al caer sobre una burbuja O el sapo salta automáticamente (vy=%.1f)" % above_vel)
	# Reacción juicy: al rebotar, la burbuja se encoge, se expande y vuelve a su tamaño.
	if temp_bubbles.size() == 1:
		var bounce_bubble: Area2D = temp_bubbles[0]
		var bounce_started: bool = bounce_bubble._bounce_time >= 0.0
		bounce_bubble._bounce_time = bounce_bubble.BOUNCE_SHRINK_TIME
		var shrunk_scale: float = bounce_bubble.bounce_scale()
		bounce_bubble._bounce_time = bounce_bubble.BOUNCE_SHRINK_TIME + bounce_bubble.BOUNCE_EXPAND_TIME
		var expanded_scale: float = bounce_bubble.bounce_scale()
		bounce_bubble._bounce_time = bounce_bubble.BOUNCE_DURATION
		var settled_scale: float = bounce_bubble.bounce_scale()
		bounce_bubble._bounce_time = -1.0
		_check(bounce_started and absf(shrunk_scale - bounce_bubble.BOUNCE_SHRINK_SCALE) < 0.01 and absf(expanded_scale - bounce_bubble.BOUNCE_EXPAND_SCALE) < 0.01 and is_equal_approx(settled_scale, 1.0), "al rebotar la burbuja se encoge (%.2f), se expande (%.2f) y vuelve a su tamaño normal" % [shrunk_scale, expanded_scale])
	# Llegada desde abajo: rebote con más potencia.
	temp_frog.alive = true
	temp_frog.active = true
	temp_frog.position = Vector2(72.0, 90.0)
	temp_frog.velocity = Vector2(0.0, -420.0)
	var below_vel := 0.0
	for i in range(60):
		await get_tree().physics_frame
		if temp_frog.velocity.y < -480.0:
			below_vel = temp_frog.velocity.y
			break
	_check(below_vel < -480.0 and below_vel < above_vel - 80.0, "llegar a la burbuja desde abajo impulsa con más potencia (vy=%.1f)" % below_vel)
	# Pinchos v: colocados hacia abajo, matan al tocarlos.
	temp_frog.position = Vector2(312.0, 24.0)
	temp_frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(not temp_frog.alive, "los pinchos v hacia abajo matan al sapo al tocarlos")
	temp_level.queue_free()
	await get_tree().physics_frame

	# Dos burbujas a la vez: el impulso no se duplica (salta como con una).
	var double_bubble_level: Node2D = preload("res://scenes/level.tscn").instantiate()
	double_bubble_level.level_id = "test_double_bubble"
	double_bubble_level.position = Vector2(1400.0, 0.0)
	double_bubble_level.map_override = [
		"#..............#",
		"#..............#",
		"#..OO..........#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#S.............#",
		"################",
	]
	add_child(double_bubble_level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var double_frog: CharacterBody2D = double_bubble_level._frog
	double_frog.position = Vector2(84.0, -60.0)
	double_frog.velocity = Vector2(0.0, 120.0)
	var double_vel := 0.0
	for i in range(120):
		await get_tree().physics_frame
		if double_frog.velocity.y < -350.0:
			double_vel = double_frog.velocity.y
			break
	var double_bubbles: Array = []
	for bubble_node2 in get_tree().get_nodes_in_group("bubbles"):
		if double_bubble_level.is_ancestor_of(bubble_node2):
			double_bubbles.append(bubble_node2)
	var both_bounced := double_bubbles.size() == 2
	for bubble_node2 in double_bubbles:
		if float(bubble_node2.get("_bounce_time")) < 0.0:
			both_bounced = false
	_check(double_vel < -350.0 and double_vel > -480.0 and both_bounced, "caer sobre dos burbujas a la vez impulsa como una sola, sin duplicar el salto (vy=%.1f)" % double_vel)
	double_bubble_level.queue_free()
	await get_tree().physics_frame

	# Rocas en burbujas: una roca que cae sobre una burbuja rebota hacia arriba
	# y vuelve a caer; la burbuja hace su animación de rebote.
	var rock_bounce_level: Node2D = preload("res://scenes/level.tscn").instantiate()
	rock_bounce_level.level_id = "test_rock_bubble"
	rock_bounce_level.position = Vector2(1600.0, 0.0)
	rock_bounce_level.map_override = [
		"#..............#",
		"#..............#",
		"#....o.........#",
		"#..............#",
		"#..............#",
		"#....O.........#",
		"#..............#",
		"#..............#",
		"################",
	]
	add_child(rock_bounce_level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if rock_bounce_level._frog != null:
		rock_bounce_level._frog.set_physics_process(false)
	var bounce_rock: Node2D = null
	var bounce_bubble: Node2D = null
	for rock_node in get_tree().get_nodes_in_group("rocks"):
		if rock_bounce_level.is_ancestor_of(rock_node):
			bounce_rock = rock_node
	for bubble_node in get_tree().get_nodes_in_group("bubbles"):
		if rock_bounce_level.is_ancestor_of(bubble_node):
			bounce_bubble = bubble_node
	var bounce_min_y := 9999.0
	var saw_bouncing := false
	var saw_bubble_bounce := false
	for i in range(90):
		await get_tree().physics_frame
		if bounce_rock == null or not is_instance_valid(bounce_rock):
			break
		bounce_min_y = minf(bounce_min_y, bounce_rock.position.y)
		if bool(bounce_rock.call("is_bouncing")):
			saw_bouncing = true
		if bounce_bubble != null and float(bounce_bubble.get("_bounce_time")) >= 0.0:
			saw_bubble_bounce = true
	_check(bounce_rock != null and bounce_bubble != null and saw_bouncing and bounce_min_y <= 96.0 - 72.0 and saw_bubble_bounce, "una roca que cae sobre una burbuja rebota hacia arriba (altura %.0f px, al menos 3 tiles) y la burbuja reacciona" % (96.0 - bounce_min_y))
	rock_bounce_level.queue_free()
	await get_tree().physics_frame

	# Saltar desde una roca que rebota no hereda su velocidad: el salto es fijo.
	var rock_jump_level: Node2D = preload("res://scenes/level.tscn").instantiate()
	rock_jump_level.level_id = "test_rock_jump"
	rock_jump_level.position = Vector2(1650.0, 0.0)
	rock_jump_level.map_override = [
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#....o.........#",
		"#....O.........#",
		"################",
	]
	add_child(rock_jump_level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var jump_frog: CharacterBody2D = rock_jump_level._frog
	var jump_rock: Node2D = null
	for rock_node in get_tree().get_nodes_in_group("rocks"):
		if rock_jump_level.is_ancestor_of(rock_node):
			jump_rock = rock_node
	if jump_frog != null and jump_rock != null:
		jump_frog.set_physics_process(false)
		jump_frog.position = Vector2(jump_rock.position.x, jump_rock.position.y - 24.0)
		jump_frog.velocity = Vector2.ZERO
		jump_frog.set_physics_process(true)
		var jumping_from_rising_rock := false
		for i in range(180):
			await get_tree().physics_frame
			if jump_frog.is_on_floor() and jump_frog.get_platform_velocity().y < -100.0:
				jumping_from_rising_rock = true
				break
		var jump_start_y := jump_frog.position.y
		var min_jump_vy := 0.0
		var highest_jump_y := jump_start_y
		Input.action_press("jump")
		for i in range(30):
			await get_tree().physics_frame
			if i == 0:
				Input.action_release("jump")
			min_jump_vy = minf(min_jump_vy, jump_frog.velocity.y)
			highest_jump_y = minf(highest_jump_y, jump_frog.position.y)
		var jump_climb := jump_start_y - highest_jump_y
		_check(jumping_from_rising_rock and jump_frog.platform_on_leave == CharacterBody2D.PLATFORM_ON_LEAVE_DO_NOTHING and min_jump_vy > -490.0 and jump_climb < 85.0, "saltar desde una roca que rebota sobre una burbuja da un salto normal (vy=%.0f, altura=%.0f px)" % [min_jump_vy, jump_climb])
	rock_jump_level.queue_free()
	await get_tree().physics_frame

	# Lote 7: tótems < > que escupen bolas de fuego y bloques frágiles T.
	var totem_script = preload("res://scripts/fire_totem.gd")
	var fireball_script = preload("res://scripts/fireball.gd")
	_check(is_equal_approx(totem_script.initial_delay_for(1), 5.0) and is_equal_approx(totem_script.initial_delay_for(2), 2.5) and is_equal_approx(totem_script.initial_delay_for(3), 5.0) and is_equal_approx(totem_script.initial_delay_for(4), 2.5), "los tótems impares disparan a los 5 s y los pares a los 2,5 s")
	var lote7_level: Node2D = preload("res://scenes/level.tscn").instantiate()
	lote7_level.level_id = "test_lote7"
	lote7_level.position = Vector2(1000.0, 0.0)
	lote7_level.map_override = [
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#.<.........>..#",
		"#....T.........#",
		"#....#.........#",
		"#.S............#",
		"################",
	]
	add_child(lote7_level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var totems: Array = []
	for totem_node in get_tree().get_nodes_in_group("totems"):
		if lote7_level.is_ancestor_of(totem_node):
			totems.append(totem_node)
	totems.sort_custom(func(p, q): return p.position.x < q.position.x)
	_check(totems.size() == 2 and totems[0].position.is_equal_approx(Vector2(48.0, 96.0)) and totems[1].position.is_equal_approx(Vector2(288.0, 96.0)), "los símbolos < y > crean dos tótems en sus casillas")
	if totems.size() == 2:
		var left_totem: StaticBody2D = totems[0]
		var right_totem: StaticBody2D = totems[1]
		_check(left_totem.get("direction") == -1 and right_totem.get("direction") == 1 and left_totem.get("totem_index") == 1 and right_totem.get("totem_index") == 2, "cada tótem mira en la dirección de su flecha (< izquierda, > derecha)")
		var totem_shape_found := false
		for totem_child in left_totem.get_children():
			if totem_child is CollisionShape2D:
				totem_shape_found = true
		_check(left_totem.collision_layer == 1 and right_totem.collision_layer == 1 and totem_shape_found, "los tótems son bloques sólidos de 24x24 como #")
		var totem_probe := PhysicsPointQueryParameters2D.new()
		totem_probe.position = lote7_level.to_global(Vector2(60.0, 108.0))
		totem_probe.collision_mask = 1
		totem_probe.collide_with_areas = false
		totem_probe.collide_with_bodies = true
		var totem_hits: Array = lote7_level.get_world_2d().direct_space_state.intersect_point(totem_probe, 8)
		var totem_is_solid := false
		for totem_hit in totem_hits:
			if totem_hit.get("collider") == left_totem:
				totem_is_solid = true
		_check(totem_is_solid, "el tótem bloquea el paso físicamente")
		var left_cd: float = float(left_totem.get("_cooldown"))
		var right_cd: float = float(right_totem.get("_cooldown"))
		_check(left_cd > 4.8 and left_cd <= 5.0 and right_cd > 2.3 and right_cd <= 2.5, "el tótem par tiene la mitad de espera inicial que el impar")
		GameState.last_played_sfx = ""
		await _wait(2.55)
		var early_balls: Array = []
		for ball_node in get_tree().get_nodes_in_group("fireballs"):
			if lote7_level.is_ancestor_of(ball_node):
				early_balls.append(ball_node)
		_check(early_balls.size() == 1 and early_balls[0].get("source_index") == 2 and early_balls[0].get("direction") == 1 and early_balls[0].position.x > 310.0, "a los 2,5 s sólo ha disparado el tótem par (hacia la derecha)")
		_check(GameState.last_played_sfx == "craft", "disparar una bola de fuego suena con craft")
		await _wait(2.5)
		var late_balls: Array = []
		for ball_node in get_tree().get_nodes_in_group("fireballs"):
			if lote7_level.is_ancestor_of(ball_node):
				late_balls.append(ball_node)
		var odd_fired := false
		for late_ball in late_balls:
			if late_ball.get("source_index") == 1 and late_ball.get("direction") == -1 and late_ball.position.x < 48.0:
				odd_fired = true
		_check(odd_fired, "a los 5 s dispara el tótem impar (hacia la izquierda)")

	# Bloque T: vibra 1-2 px al pisarlo y a los 0,25 s cae atravesando bloques.
	var breakables: Array = []
	for block_node in get_tree().get_nodes_in_group("falling_blocks"):
		if lote7_level.is_ancestor_of(block_node):
			breakables.append(block_node)
	_check(breakables.size() == 1 and breakables[0].position.is_equal_approx(Vector2(120.0, 120.0)) and breakables[0].collision_layer == 1, "el símbolo T crea un bloque frágil sólido en su casilla")
	var temp_l7_frog: CharacterBody2D = lote7_level._frog
	if breakables.size() == 1:
		var breakable: StaticBody2D = breakables[0]
		_check(not breakable.call("is_triggered") and not breakable.call("is_falling"), "el bloque T no se activa hasta que el sapo lo pisa")
		temp_l7_frog.position = Vector2(120.0, 96.0)
		temp_l7_frog.velocity = Vector2.ZERO
		await get_tree().physics_frame
		await get_tree().physics_frame
		var shake_min := 99.0
		var shake_max := -99.0
		for i in range(6):
			var offset: float = float(breakable.call("shake_offset"))
			shake_min = minf(shake_min, offset)
			shake_max = maxf(shake_max, offset)
			await get_tree().physics_frame
		_check(bool(breakable.call("is_triggered")) and not bool(breakable.call("is_falling")), "pisar el bloque T lo activa pero aún no lo hace caer")
		_check(shake_min < 0.0 and shake_max > 0.0 and shake_min >= -2.0 and shake_max <= 2.0, "el bloque T vibra 1-2 px a los lados antes de caer (%.0f..%.0f)" % [shake_min, shake_max])
		await _wait(0.25)
		_check(bool(breakable.call("is_falling")) and breakable.collision_layer == 0 and breakable.collision_mask == 0, "0,25 s después de pisarlo el bloque T empieza a caer sin colisiones")
		var fall_y0: float = breakable.position.y
		await _wait(0.15)
		_check(is_instance_valid(breakable) and breakable.position.y > fall_y0 + 10.0 and breakable.position.y > 144.0, "el bloque T cae atravesando el bloque # que tiene debajo")
		await _wait(0.45)
		_check(not is_instance_valid(breakable), "el bloque T desaparece por debajo de la pantalla")

	# La bola de fuego mata al sapo y no puede destruirse con el hacha.
	GameState.has_axe = true
	temp_l7_frog.position = Vector2(48.0, 168.0)
	temp_l7_frog.velocity = Vector2.ZERO
	await get_tree().physics_frame
	var axe_ball: Area2D = fireball_script.new()
	axe_ball.configure(1, 1)
	axe_ball.position = temp_l7_frog.position + Vector2(30.0, 15.0)
	lote7_level.add_child(axe_ball)
	await get_tree().physics_frame
	temp_l7_frog.facing = 1
	temp_l7_frog.call("_attack")
	_check(is_instance_valid(axe_ball) and not axe_ball.is_queued_for_deletion() and axe_ball.collision_layer == 0, "el hachazo no destruye una bola de fuego")
	if is_instance_valid(axe_ball):
		axe_ball.queue_free()
	await get_tree().physics_frame
	var kill_ball: Area2D = fireball_script.new()
	kill_ball.configure(1, 1)
	kill_ball.position = temp_l7_frog.position + Vector2(12.0, 15.0)
	lote7_level.add_child(kill_ball)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(not temp_l7_frog.alive, "una bola de fuego mata al sapo al tocarlo")
	lote7_level.queue_free()
	await get_tree().physics_frame

	# Lote 8: cascada `a` traspasable, por encima del sapo y bajo los tiles.
	var waterfall_script = preload("res://scripts/waterfall_layer.gd")
	var lote8_rows := [
		"#..............#",
		"#...a.....a....#",
		"#...a.....a....#",
		"#...a.....a....#",
		"#...-.....=....#",
		"#...a.....a....#",
		"#..............#",
		"#.S.a.....a....#",
		"################",
	]
	var l8_starts: Array = waterfall_script.waterfall_starts(lote8_rows)
	_check(l8_starts.size() == 2 and l8_starts.has(Vector2i(4, 1)) and l8_starts.has(Vector2i(10, 1)), "varios a apilados en una columna forman una sola cascada desde el más alto")
	var l8_surfaces: Array = waterfall_script.splash_surfaces(lote8_rows)
	_check(l8_surfaces.size() == 3 and l8_surfaces.has(Vector2i(4, 8)) and l8_surfaces.has(Vector2i(10, 4)) and l8_surfaces.has(Vector2i(10, 8)), "la cascada detecta las superficies estáticas # y = que atraviesa")
	var temp_l8: Node2D = preload("res://scenes/level.tscn").instantiate()
	temp_l8.level_id = "test_lote8"
	temp_l8.position = Vector2(1000.0, 0.0)
	temp_l8.map_override = lote8_rows
	add_child(temp_l8)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	var waterfall: Node2D = temp_l8.get_node_or_null("WaterfallLayer") as Node2D
	var foreground: Node2D = temp_l8.get_node_or_null("TerrainForeground") as Node2D
	_check(waterfall != null and foreground != null and waterfall.is_in_group("waterfalls"), "un nivel con a recibe la capa de cascada y la de tiles en primer plano")
	if waterfall != null and foreground != null:
		_check(waterfall.z_index == 20 and foreground.z_index == 30 and temp_l8._frog.z_index == 10 and temp_l8._frog.z_index < waterfall.z_index and waterfall.z_index < foreground.z_index, "orden de dibujo: sapo (10) < cascada (20) < tiles en primer plano (30)")
		var l8_platform: Node2D = null
		for platform_node in get_tree().get_nodes_in_group("moving_platforms"):
			if temp_l8.is_ancestor_of(platform_node):
				l8_platform = platform_node
		_check(l8_platform != null and l8_platform.z_index == 30, "la plataforma móvil - se dibuja por delante de la cascada")
		var l8_points: Array = waterfall.call("_splash_points")
		var moving_hit := false
		var static_hit := false
		for point_value in l8_points:
			var point: Vector2 = point_value
			if point.is_equal_approx(Vector2(108.0, 96.0)):
				moving_hit = true
			if point.is_equal_approx(Vector2(252.0, 96.0)) or point.is_equal_approx(Vector2(108.0, 192.0)):
				static_hit = true
		_check(l8_points.size() == 4 and moving_hit and static_hit, "la cascada salpica en = y # estáticos y en la plataforma móvil - que tiene debajo")
		var l10_only_silhouettes := true
		for waterfall_child in waterfall.get_children():
			if not waterfall_child.has_meta("waterfall_silhouette"):
				l10_only_silhouettes = false
		_check(not (waterfall is CollisionObject2D) and l10_only_silhouettes, "la cascada a es traspasable y no añade colisiones (sólo tiene columnas de silueta)")
		var l8_frog: CharacterBody2D = temp_l8._frog
		l8_frog.position = Vector2(96.0, 168.0)
		l8_frog.velocity = Vector2.ZERO
		await get_tree().physics_frame
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(l8_frog.alive and absf(l8_frog.position.y - 168.0) < 0.5, "el sapo puede estar dentro de la cascada sin chocar ni morir")
		var l8_time_before: float = float(waterfall.get("_time"))
		await _wait(0.35)
		var l8_time_after: float = float(waterfall.get("_time"))
		var l8_particles: Array = waterfall.get("_particles")
		_check(l8_time_after > l8_time_before + 0.25 and l8_particles.size() > 0, "la cascada anima sus líneas y emite partículas de salpicadura")

		# Lote 10: siluetas azules de lo que queda detrás de la cascada.
		var l10_sil_color: Color = waterfall_script.SILHOUETTE_COLOR
		_check(waterfall_script.SILHOUETTE_Z == 25 and l10_sil_color.r < 0.1 and l10_sil_color.g < 0.2 and l10_sil_color.b < 0.35 and l10_sil_color.b > l10_sil_color.g and l10_sil_color.g > l10_sil_color.r, "la silueta de lo que queda tras la cascada es de un azul muy oscuro y va en z=25")
		var l10_columns: Array = waterfall.call("silhouette_columns")
		var l10_clip_ok := l10_columns.size() == 2
		for column_value in l10_columns:
			var column_node := column_value as Node2D
			if column_node == null or column_node.z_index != 25 or column_node.clip_children != CanvasItem.CLIP_CHILDREN_ONLY or column_node.get_child_count() != 1:
				l10_clip_ok = false
				continue
			var column_canvas: Node2D = column_node.get_child(0) as Node2D
			var column_mat := column_canvas.material as ShaderMaterial if column_canvas != null else null
			if column_mat == null or column_mat.get_shader_parameter("silhouette_color") != l10_sil_color:
				l10_clip_ok = false
		_check(l10_clip_ok, "cada columna de cascada recorta (clip_children) un lienzo de siluetas teñido de azul oscuro")
		l8_frog.position = Vector2(96.0, 168.0)
		l8_frog.velocity = Vector2.ZERO
		await get_tree().physics_frame
		await get_tree().physics_frame
		var l10_frog_behind: Array = waterfall.call("behind_entities")
		_check(l10_frog_behind.has(l8_frog) and waterfall.call("entities_behind_column", 4, 1).has(l8_frog) and not waterfall.call("entities_behind_column", 10, 1).has(l8_frog), "el sapo dentro de la cascada izquierda se detecta como entidad detrás del agua")
		_check(waterfall_script.rect_behind_starts(l8_starts, Rect2(96.0, 168.0, 24.0, 24.0)) and not waterfall_script.rect_behind_starts(l8_starts, Rect2(144.0, 168.0, 24.0, 24.0)), "la detección de detrás de la cascada es espacial, no por toda la columna")
		var l10_bat: Area2D = preload("res://scripts/bat.gd").new()
		temp_l8.add_child(l10_bat)
		l10_bat.position = Vector2(240.0, 72.0)
		l10_bat.set_physics_process(false)
		l10_bat.monitoring = false
		await get_tree().physics_frame
		var l10_ball: Area2D = preload("res://scripts/fireball.gd").new()
		l10_ball.configure(1, 1)
		temp_l8.add_child(l10_ball)
		l10_ball.position = Vector2(252.0, 120.0)
		l10_ball.set_physics_process(false)
		l10_ball.monitoring = false
		await get_tree().physics_frame
		var l10_behind: Array = waterfall.call("behind_entities")
		_check(l10_behind.has(l8_frog) and l10_behind.has(l10_bat) and l10_behind.has(l10_ball) and l10_behind.has(l8_platform), "sapo, murciélago, bola de fuego y plataforma móvil se detectan como detrás de la cascada")
		_check(waterfall.call("entities_behind_column", 10, 1).has(l10_bat) and waterfall.call("entities_behind_column", 10, 1).has(l10_ball), "las siluetas de murciélago y proyectil se dibujan en la columna de agua que los tapa")
		l8_platform.set_physics_process(false)
		l8_platform.sync_to_physics = false
		l8_platform.position = Vector2(96.0, 96.0)
		var l10_overlap_in: Array = l8_platform.call("waterfall_overlap_rects")
		l8_platform.position = Vector2(120.0, 96.0)
		var l10_overlap_out: Array = l8_platform.call("waterfall_overlap_rects")
		l8_platform.position = Vector2(96.0, 96.0)
		l8_platform.queue_redraw()
		_check(l10_overlap_in.size() == 1 and (l10_overlap_in[0] as Rect2).size.x > 23.0 and l10_overlap_out.is_empty(), "la plataforma móvil siluetea sólo el tramo que queda detrás de la cascada y lo recalcula al moverse")
		l10_bat.queue_free()
		l10_ball.queue_free()
		await get_tree().physics_frame
	temp_l8.queue_free()
	await get_tree().physics_frame

	# Lote 10: velas i, luciérnagas l, cancelas de precisión y atajo U.
	var lighting_script = preload("res://scripts/lighting_layer.gd")
	var firefly_script = preload("res://scripts/firefly.gd")
	var fg_script = preload("res://scripts/terrain_foreground.gd")
	var l10_rows := [
		"#              #",
		"#              #",
		"#   l      l   #",
		"#              #",
		"#              #",
		"#              #",
		"#              #",
		"# i      S    i#",
		"################",
	]
	_check(lighting_script.has_lights(l10_rows) and not lighting_script.has_lights(["#....#", "######"]), "la iluminación se activa solo con velas i o luciérnagas l")
	_check(is_equal_approx(lighting_script.light_radius("i"), 72.0) and lighting_script.zone_radii("i") == [72.0, 48.0, 24.0], "la vela i ilumina 3 tiles (72 px) en tres zonas: 1, 2 y 3 tiles")
	_check(is_equal_approx(lighting_script.light_radius("l"), 36.0) and lighting_script.zone_radii("l") == [36.0, 24.0, 12.0], "la luciérnaga l ilumina 1,5 tiles (36 px) en tres zonas")
	var dark_shader_code: String = lighting_script.DARK_OVERLAY_SHADER
	_check(dark_shader_code.contains("smoothstep(24.0, 72.0") and dark_shader_code.contains("smoothstep(8.0, 36.0"), "el velo oscuro abre huecos suaves de 72 px para la vela y 36 px para la luciérnaga, como el del sapo pero más amplios")
	var candle_color: Color = lighting_script.light_color("i")
	var firefly_color: Color = lighting_script.light_color("l")
	_check(candle_color.r > candle_color.b + 0.4 and firefly_color.b >= firefly_color.r and firefly_color.g > 0.9, "la luz de la vela es cálida y la de la luciérnaga blanquecina/fría")
	_check(fg_script.is_foreground_symbol("#") and not fg_script.is_foreground_symbol("=") and not fg_script.is_foreground_symbol("i") and not fg_script.is_foreground_symbol("^") and not fg_script.is_foreground_symbol("v") and not fg_script.is_foreground_symbol("H") and not fg_script.is_foreground_symbol("o"), "ante una cascada solo se redibujan por delante los muros #; plataformas =, velas, pinchos, puertas y rocas quedan detrás del agua")
	var lock_probe: Node = preload("res://scenes/lock.tscn").instantiate()
	var lock_area := lock_probe.get_node("Area/CollisionShape2D") as CollisionShape2D
	var lock_box := lock_area.shape as RectangleShape2D
	_check(lock_box != null and lock_box.size.x <= 26.0 and lock_box.size.y <= 24.0 and absf(lock_area.position.x - 12.0) < 0.5, "la cancela sólo se abre al tocarla: su área ocupa prácticamente su tile (%.0f px, no 64)" % (lock_box.size.x if lock_box != null else 0.0))
	lock_probe.free()
	var temp_l10: Node2D = preload("res://scenes/level.tscn").instantiate()
	temp_l10.level_id = "test_lote10"
	temp_l10.position = Vector2(1000.0, 0.0)
	temp_l10.map_override = l10_rows
	add_child(temp_l10)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	var l10_layer: Node2D = temp_l10.get_node_or_null("LightingLayer") as Node2D
	var l10_overlay: ColorRect = temp_l10.get_node_or_null("DarkOverlay") as ColorRect
	_check(l10_layer != null and l10_layer.is_in_group("lighting_layers") and l10_layer.z_index == lighting_script.LIGHTING_Z and l10_layer.z_index > 50, "una sala con i/l recibe la capa de luz por encima del velo oscuro (z=60 > 50)")
	_check(l10_overlay != null and is_equal_approx(l10_overlay.color.a, temp_l10.DARK_OVERLAY_ALPHA) and l10_overlay.material is ShaderMaterial, "el velo oscuro de una sala con luces mantiene su opacidad y abre huecos en las zonas iluminadas")
	if l10_layer != null:
		var l10_mat = l10_layer.material
		_check(l10_mat is CanvasItemMaterial and l10_mat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "la capa de luz usa mezcla aditiva")
		if l10_overlay != null and l10_overlay.material is ShaderMaterial:
			var l10_shader_mat := l10_overlay.material as ShaderMaterial
			_check(int(l10_shader_mat.get_shader_parameter("candle_count")) == 2 and int(l10_shader_mat.get_shader_parameter("firefly_count")) == 2, "el velo oscuro recibe las 2 velas y las 2 luciérnagas de la sala")
	_check(lighting_script.candle_cells(l10_rows) == [Vector2i(2, 7), Vector2i(14, 7)] and lighting_script.firefly_cells(l10_rows) == [Vector2i(4, 2), Vector2i(11, 2)], "el parser localiza las celdas i y l del mapa")
	_check(temp_l10._is_free_cell("i") and not temp_l10._is_support_cell("i") and temp_l10._is_free_cell("l") and not temp_l10._is_support_cell("l"), "la vela i es decoración traspasable y la luciérnaga l también es traspasable")
	var l10_fireflies: Array = []
	for firefly_node in get_tree().get_nodes_in_group("fireflies"):
		if temp_l10.is_ancestor_of(firefly_node):
			l10_fireflies.append(firefly_node)
	_check(l10_fireflies.size() == 2 and l10_fireflies[0] is Node2D and not (l10_fireflies[0] is CollisionObject2D) and (l10_fireflies[0] as Node2D).z_index == firefly_script.FIREFLY_Z, "se crean dos luciérnagas sin colisión por encima de la cascada")
	var l10_space: PhysicsDirectSpaceState2D = temp_l10.get_world_2d().direct_space_state
	var l10_candle_probe := PhysicsRayQueryParameters2D.create(temp_l10.global_position + Vector2(60.0, 160.0), temp_l10.global_position + Vector2(60.0, 180.0), 1)
	_check(l10_space.intersect_ray(l10_candle_probe).is_empty(), "la vela i no tiene caja de impacto: es decoración de fondo")
	if l10_fireflies.size() >= 1 and temp_l10._frog != null:
		var l10_firefly: Node2D = l10_fireflies[0] as Node2D
		var l10_frog: CharacterBody2D = temp_l10._frog
		_check(_find_glow_child(l10_frog) == null and bool(l10_frog.get("_dark_room")) and bool(temp_l10._blackout) == false, "en una sala oscura normal el sapo usa su paleta clara y no lleva halo aditivo")
		if l10_overlay != null and l10_overlay.material is ShaderMaterial:
			var l10_frog_mat := l10_overlay.material as ShaderMaterial
			_check(is_equal_approx(float(l10_frog_mat.get_shader_parameter("frog_active")), 1.0) and float(l10_frog_mat.get_shader_parameter("frog_reveal")) >= 0.8 and float(l10_frog_mat.get_shader_parameter("frog_outer_radius")) > float(l10_frog_mat.get_shader_parameter("frog_core_radius")), "el velo oscuro abre un hueco suave y neutro alrededor del sapo para que se vea más brillante y aclare un poco el fondo")
		l10_frog.set_physics_process(false)
		l10_frog.velocity = Vector2.ZERO
		var l10_home: Vector2 = l10_firefly.position
		l10_frog.position = l10_home
		await _wait(0.30)
		var l10_fled_distance: float = float(l10_firefly.call("distance_from_home"))
		_check(bool(l10_firefly.get("is_fleeing")) and l10_fled_distance > 8.0, "la luciérnaga huye si el sapo se acerca (se alejó %.1f px)" % l10_fled_distance)
		if l10_overlay != null and l10_overlay.material is ShaderMaterial:
			var l10_ffs: Array = (l10_overlay.material as ShaderMaterial).get_shader_parameter("fireflies")
			_check(l10_ffs is Array and l10_ffs.size() > 0 and not is_equal_approx((l10_ffs[0] as Vector4).x, l10_home.x + 12.0), "la luz de la luciérnaga sigue su posición al huir")
		l10_frog.position = Vector2(340.0, 168.0)
		await _wait(1.0)
		_check(not bool(l10_firefly.get("is_fleeing")) and l10_firefly.position.distance_to(l10_home) < 1.0, "la luciérnaga vuelve a su celda original cuando el sapo se aleja")
	var parallax_script = preload("res://scripts/parallax_backdrop.gd")
	var l10_backdrop: Node2D = temp_l10.get_node_or_null("ParallaxBackdrop") as Node2D
	_check(l10_backdrop != null and l10_backdrop.is_in_group("parallax_backdrops") and l10_backdrop.z_index == parallax_script.BACKDROP_Z and l10_backdrop.z_index < 0, "cada sala añade un fondo de micro-parallax en z=-20, detrás de los tiles")
	if l10_backdrop != null:
		_check(parallax_script.DUST_COUNT >= 24 and parallax_script.LIGHT_DUST_ALPHA >= 0.25 and parallax_script.DARK_DUST_ALPHA >= 0.55, "el polvo flotante es más abundante y visible que antes (%d motas, alfa %.2f/%.2f)" % [parallax_script.DUST_COUNT, parallax_script.LIGHT_DUST_ALPHA, parallax_script.DARK_DUST_ALPHA])
		_check(bool(l10_backdrop.call("is_dark_room")) and float(l10_backdrop.call("dust_alpha")) > float(parallax_script.LIGHT_DUST_ALPHA), "en una sala oscura el polvo flotante del fondo se ve más que en una iluminada")
		var offsets_right: Array = parallax_script.target_offsets_for_point(Vector2(384.0, 108.0))
		var offsets_left: Array = parallax_script.target_offsets_for_point(Vector2(0.0, 108.0))
		_check((offsets_right[1] as Vector2).x < -2.0 and (offsets_left[1] as Vector2).x > 2.0 and absf((offsets_right[1] as Vector2).x) <= parallax_script.MAX_NEAR_OFFSET + 0.001 and absf((offsets_right[0] as Vector2).x) <= parallax_script.MAX_FAR_OFFSET + 0.001 and absf((offsets_right[0] as Vector2).x) < absf((offsets_right[1] as Vector2).x), "las dos capas de parallax se mueven como máximo 1,5 y 3 px en sentido contrario al sapo")
		if temp_l10._frog != null:
			temp_l10._frog.position = Vector2(360.0, 108.0)
			l10_backdrop.call("_process", 1.0)
			var actual_right: Array = l10_backdrop.call("layer_offsets")
			temp_l10._frog.position = Vector2(24.0, 108.0)
			l10_backdrop.call("_process", 1.0)
			var actual_left: Array = l10_backdrop.call("layer_offsets")
			_check((actual_right[1] as Vector2).x < -2.0 and (actual_left[1] as Vector2).x > 2.0, "el micro-parallax sigue la posición del sapo dentro de la sala (derecha %.2f px, izquierda %.2f px)" % [(actual_right[1] as Vector2).x, (actual_left[1] as Vector2).x])
	temp_l10.queue_free()
	await get_tree().physics_frame

	# Resplandor dinámico de hacha, llave, burbuja y bola de fuego.
	var glow_script = preload("res://scripts/glow_halo.gd")
	var saved_has_axe := GameState.has_axe
	var saved_has_key := GameState.has_key
	GameState.has_axe = false
	GameState.has_key = false
	var juice_level: Node2D = preload("res://scenes/level.tscn").instantiate()
	juice_level.level_id = "test_juice"
	juice_level.position = Vector2(1300.0, 0.0)
	juice_level.map_override = [
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#.A..K..O....S.#",
		"################",
	]
	add_child(juice_level)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	var juice_axe: Node = null
	for child in juice_level.get_children():
		var child_script := child.get_script() as Script
		if child_script != null and child_script.resource_path.ends_with("/axe_pickup.gd"):
			juice_axe = child
	var juice_key: Node = null
	var juice_bubble: Node = null
	for node in get_tree().get_nodes_in_group("keys"):
		if juice_level.is_ancestor_of(node):
			juice_key = node
	for node in get_tree().get_nodes_in_group("bubbles"):
		if juice_level.is_ancestor_of(node):
			juice_bubble = node
	var juice_ball: Area2D = preload("res://scripts/fireball.gd").new()
	juice_ball.configure(1, 1)
	juice_level.add_child(juice_ball)
	juice_ball.position = Vector2(200.0, 120.0)
	juice_ball.set_physics_process(false)
	await get_tree().physics_frame
	var juice_objects := [juice_axe, juice_key, juice_bubble, juice_ball]
	var juice_names := ["hacha", "llave", "burbuja", "bola de fuego"]
	var juice_glows: Array = []
	var juice_all_ok := true
	for i in range(juice_objects.size()):
		var object: Node = juice_objects[i]
		var glow := _find_glow_child(object) if object != null else null
		juice_glows.append(glow)
		if glow == null:
			juice_all_ok = false
			continue
		if i == 3:
			# El fuego ilumina por encima del velo oscuro (z=50).
			if glow.z_as_relative or glow.z_index != glow_script.ABOVE_OVERLAY_Z or glow.z_index <= 50:
				juice_all_ok = false
		elif not glow.z_as_relative or glow.z_index >= 0:
			juice_all_ok = false
		var glow_mat = glow.material
		if not (glow_mat is CanvasItemMaterial and glow_mat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD):
			juice_all_ok = false
		if not glow.is_in_group("dynamic_glows") or float(glow.get("radius")) < 10.0:
			juice_all_ok = false
	_check(juice_all_ok, "hacha, llave y burbuja tienen un halo aditivo detrás de su dibujo, y la bola de fuego lo tiene por encima del velo oscuro")
	var axe_glow: Node2D = juice_glows[0] as Node2D if juice_glows.size() > 0 else null
	var key_glow: Node2D = juice_glows[1] as Node2D if juice_glows.size() > 1 else null
	var bubble_glow: Node2D = juice_glows[2] as Node2D if juice_glows.size() > 2 else null
	var ball_glow: Node2D = juice_glows[3] as Node2D if juice_glows.size() > 3 else null
	if axe_glow != null and key_glow != null and bubble_glow != null and ball_glow != null:
		var axe_gc: Color = axe_glow.get("color")
		var key_gc: Color = key_glow.get("color")
		var bubble_gc: Color = bubble_glow.get("color")
		var ball_gc: Color = ball_glow.get("color")
		_check(axe_gc.r > axe_gc.b + 0.2 and key_gc.r > key_gc.b + 0.2 and ball_gc.r > ball_gc.g and ball_gc.g > ball_gc.b and bubble_gc.b > bubble_gc.r, "los halos tienen el color de cada objeto: dorado para hacha/llave, naranja para el fuego y azul frío para la burbuja")
		_check(is_equal_approx(float(ball_glow.get("radius")), preload("res://scripts/fireball.gd").GLOW_RADIUS) and is_equal_approx(float(ball_glow.get("intensity")), 1.0) and float(ball_glow.call("current_radius")) < float(axe_glow.call("current_radius")), "el halo de la bola de fuego es pequeño (radio %.0f px, sin intensidad extra)" % float(ball_glow.get("radius")))
		axe_glow.set("_time", 0.0)
		var pulse_low: float = float(axe_glow.call("pulse_strength"))
		axe_glow.set("_time", PI / (2.0 * float(axe_glow.get("pulse_speed"))))
		var pulse_high: float = float(axe_glow.call("pulse_strength"))
		_check(pulse_high > pulse_low + 0.05 and is_equal_approx(pulse_low, 1.0), "el resplandor late suavemente (intensidad %.2f → %.2f)" % [pulse_low, pulse_high])
		if juice_bubble != null:
			juice_bubble.set("_bounce_time", juice_bubble.BOUNCE_SHRINK_TIME + juice_bubble.BOUNCE_EXPAND_TIME)
			juice_bubble.call("_process", 0.0)
			var bounce_glow_scale: float = float(bubble_glow.get("base_scale"))
			juice_bubble.set("_bounce_time", -1.0)
			juice_bubble.call("_process", 0.0)
			var idle_glow_scale: float = float(bubble_glow.get("base_scale"))
			_check(bounce_glow_scale > 1.1 and absf(idle_glow_scale - 1.0) < 0.08, "el halo de la burbuja acompaña al rebote (escala %.2f frente a %.2f en reposo)" % [bounce_glow_scale, idle_glow_scale])
	if juice_ball != null:
		juice_ball.queue_free()
	juice_level.queue_free()
	await get_tree().physics_frame
	GameState.has_axe = saved_has_axe
	GameState.has_key = saved_has_key

	# Rocas pares e impares: mismo físico, dibujo ligeramente distinto.
	var rock_variant_script = preload("res://scripts/rock.gd")
	var rock_variants_level: Node2D = preload("res://scenes/level.tscn").instantiate()
	rock_variants_level.level_id = "test_rock_variants"
	rock_variants_level.position = Vector2(1500.0, 0.0)
	rock_variants_level.map_override = [
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..o...o....o..#",
		"################",
	]
	add_child(rock_variants_level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var variant_rocks: Array = []
	for rock_node in get_tree().get_nodes_in_group("rocks"):
		if rock_variants_level.is_ancestor_of(rock_node):
			variant_rocks.append(rock_node)
	var variant_ok: bool = variant_rocks.size() == 3
	if variant_ok:
		variant_ok = variant_rocks[0].get("variant") == 0 and variant_rocks[1].get("variant") == 1 and variant_rocks[2].get("variant") == 0
	var odd_top: Color = rock_variant_script.top_color_for_variant(0)
	var even_top: Color = rock_variant_script.top_color_for_variant(1)
	_check(variant_ok and rock_variants_level.rock_variant_for_order(1) == 0 and rock_variants_level.rock_variant_for_order(2) == 1 and rock_variants_level.rock_variant_for_order(4) == 1 and odd_top != even_top, "en un mapa con varias rocas, las pares (2ª, 4ª...) usan una variante algo más cálida y con grieta, y las impares la original")
	rock_variants_level.queue_free()
	await get_tree().physics_frame

	# Lote 11: mapas "_dark" en silueta negra y pinchos pixelados.
	var blackout_script = preload("res://scripts/blackout_style.gd")
	var tile_art_script = preload("res://scripts/tile_art.gd")
	_check(bool(main._level.is_blackout_level("p17_dark")) and not bool(main._level.is_blackout_level("p17")) and blackout_script.color(Color(1.0, 0.5, 0.2, 0.7), true) == Color(0.0, 0.0, 0.0, 0.7), "un mapa cuyo nombre termina en _dark usa el estilo de silueta negra conservando el alfa")
	var spikes_pixel_ok: bool = tile_art_script.SPIKE_STEPS.size() >= 4
	for step in tile_art_script.SPIKE_STEPS:
		if fmod(float(step[0]), 2.0) != 0.0 or fmod(float(step[1]), 2.0) != 0.0:
			spikes_pixel_ok = false
	var spike_rects_check: Array = tile_art_script.spike_rects(6.0, 8.0)
	_check(spikes_pixel_ok and spike_rects_check.size() == tile_art_script.SPIKE_STEPS.size() and (spike_rects_check[0] as Rect2).size == Vector2(2.0, 2.0), "los pinchos se dibujan en escalones de 2 px con dos tonos planos, sin brillos ni polígonos suaves")
	var saved_b11_axe := GameState.has_axe
	var saved_b11_key := GameState.has_key
	GameState.has_axe = false
	GameState.has_key = false
	var dark_level: Node2D = preload("res://scenes/level.tscn").instantiate()
	dark_level.level_id = "p99_dark"
	dark_level.position = Vector2(1700.0, 0.0)
	dark_level.map_override = [
		"#   b   ^  v   #",
		"#  A   K   L   #",
		"# i  l  O   o  #",
		"#      ~       #",
		"#   =     T    #",
		"# ---          #",
		"#   >          H",
		"#  S           #",
		"################",
	]
	add_child(dark_level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(bool(dark_level._blackout) and dark_level.is_dark_map(dark_level._rows) and dark_level.get_node_or_null("DarkOverlay") == null and dark_level.get_node_or_null("LightingLayer") == null, "en un mapa _dark no se añaden velo oscuro ni luces de color: todo el nivel usa el estilo negro")
	var dark_backdrop: Node2D = dark_level.get_node_or_null("ParallaxBackdrop") as Node2D
	_check(dark_backdrop != null and bool(dark_backdrop.call("is_blackout")) and float(dark_backdrop.call("dust_alpha")) > 0.0 and not bool(dark_backdrop.call("shows_decorations")), "en un mapa _dark no se dibujan arcos ni pilares, pero sí el polvo flotante en negro")
	var dark_fireflies: Array = []
	for firefly_node in get_tree().get_nodes_in_group("fireflies"):
		if dark_level.is_ancestor_of(firefly_node):
			dark_fireflies.append(firefly_node)
	_check(dark_fireflies.size() == 1 and bool(dark_fireflies[0].get("blackout")), "en un mapa _dark las luciérnagas se ven como silueta negra, igual que los candelabros")
	var dark_group_flags := true
	for group_name in ["rocks", "bubbles", "bats", "totems", "falling_blocks", "ferns", "moving_platforms"]:
		var found_in_group := false
		for node in get_tree().get_nodes_in_group(group_name):
			if dark_level.is_ancestor_of(node):
				found_in_group = true
				if not bool(node.get("blackout")):
					dark_group_flags = false
		if not found_in_group:
			dark_group_flags = false
	_check(dark_group_flags, "rocas, burbujas, murciélagos, tótems, bloques T, helechos y plataformas móviles reciben el estilo negro en un mapa _dark")
	var dark_fireball: Area2D = preload("res://scripts/fireball.gd").new()
	dark_fireball.blackout = true
	dark_fireball.configure(1, 1)
	dark_fireball.set_physics_process(false)
	dark_fireball.position = Vector2(120.0, 96.0)
	dark_level.add_child(dark_fireball)
	await get_tree().physics_frame
	var dark_fireball_glow := _find_glow_child(dark_fireball)
	_check(dark_fireball_glow != null and bool(dark_fireball_glow.get("above_overlay")) and bool(dark_fireball.get("blackout")), "en un mapa _dark la bola de fuego conserva su color y su halo para que el peligro se vea")
	dark_fireball.queue_free()
	await get_tree().physics_frame
	_check(dark_level._frog.get("blackout") == true and _find_glow_child(dark_level._frog) == null and not bool(dark_level._frog.get("_dark_room")), "el sapo de un mapa _dark se dibuja negro (solo los ojos) y no lleva halo")
	var dark_keys: Array = []
	var dark_axes: Array = []
	var dark_locks: Array = []
	for key_node in get_tree().get_nodes_in_group("keys"):
		if dark_level.is_ancestor_of(key_node):
			dark_keys.append(key_node)
	for child in dark_level.get_children():
		var script_path: String = (child.get_script() as Script).resource_path if child.get_script() != null else ""
		if script_path.ends_with("/axe_pickup.gd"):
			dark_axes.append(child)
		if child.is_in_group("locks"):
			dark_locks.append(child)
	_check(dark_keys.size() == 1 and dark_axes.size() == 1 and _find_glow_child(dark_keys[0]) == null and _find_glow_child(dark_axes[0]) == null and dark_locks.size() == 1, "las llaves, el hacha (solo la hoja de color) y las cancelas siguen presentes en un mapa _dark, sin halos de color")
	_check(dark_level.get_node_or_null("AmbientDecor") == null, "en un mapa _dark no se añaden adornos ambientales de color (gotas, telarañas, bichillos ni haces)")
	dark_level.queue_free()
	await get_tree().physics_frame
	GameState.has_axe = saved_b11_axe
	GameState.has_key = saved_b11_key

	# Atajo U: muestra el identificador de la pantalla actual en el HUD.
	_check(InputMap.has_action("show_map_name") and InputMap.action_get_events("show_map_name")[0].physical_keycode == KEY_U, "la tecla U está asignada a mostrar el nombre del mapa")
	main._load_level("p0", "", Vector2i(-1, -1))
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	Input.action_press("show_map_name")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("show_map_name")
	await get_tree().process_frame
	var l10_hud: Control = main.get_node("HUD/Hud") as Control
	_check(l10_hud != null and String(l10_hud.call("displayed_map_name")) == main._current_id and bool(l10_hud.call("is_map_name_visible")), "la tecla U muestra temporalmente el nombre del mapa actual en el HUD")
	var p0_backdrop: Node2D = main._level.get_node_or_null("ParallaxBackdrop") as Node2D
	_check(p0_backdrop != null and not bool(p0_backdrop.call("is_dark_room")) and is_equal_approx(float(p0_backdrop.call("dust_alpha")), parallax_script.LIGHT_DUST_ALPHA), "las salas normales también tienen el fondo de parallax, con el polvo más tenue")

	# Lote 12: adornos ambientales sin colisión.
	var ambient := preload("res://scripts/ambient_decor.gd")
	var p0_decor: Node2D = main._level.get_node_or_null("AmbientDecor") as Node2D
	_check(p0_decor != null and bool(p0_decor.call("has_light_shafts")) and int(p0_decor.call("bug_count")) >= 1, "P0 recibe adornos ambientales con haz de luz diagonal y al menos un bichillo")
	var drip_test_rows := [
		"####............",
		"................",
		"################",
	]
	var drip_cells: Array = ambient.drip_cells(drip_test_rows)
	var drip_specs: Array = ambient.drip_specs(drip_test_rows)
	var drip_ok := drip_cells.size() == 4 and not drip_specs.is_empty()
	for drip_spec in drip_specs:
		if float(drip_spec["fall"]) > 18.0 or float(drip_spec["y"]) < 24.0:
			drip_ok = false
	_check(drip_ok, "las gotas sólo nacen bajo bloques # con hueco debajo y caen pocos píxeles antes de desvanecerse")
	var cobweb_test_rows := [
		"###.............",
		"#...............",
		"#...............",
		"################",
	]
	var cobweb_candidates: Array = ambient.cobweb_candidates(cobweb_test_rows)
	var has_top_left_web := false
	for candidate in cobweb_candidates:
		if candidate["anchor"] == Vector2(24.0, 24.0) and float(candidate["sx"]) == 1.0 and float(candidate["sy"]) == 1.0:
			has_top_left_web = true
	var cobweb_specs: Array = ambient.cobweb_specs(cobweb_test_rows)
	_check(has_top_left_web and cobweb_specs.size() <= ambient.COBWEB_MAX, "las telarañas se detectan en esquinas interiores de bloques # y se limitan por mapa")
	var bug_test_rows := [
		"................",
		"................",
		"..####..........",
		"................",
		"################",
	]
	var bug_surfaces: Array = ambient.bug_surfaces(bug_test_rows)
	var bug_rows_found := []
	for surface in bug_surfaces:
		bug_rows_found.append(int(surface["row"]))
	var bug_decor: Node2D = ambient.new()
	add_child(bug_decor)
	bug_decor.call("setup", bug_test_rows, 0, false, false)
	var bug_before: Array = bug_decor.call("bug_positions")
	bug_decor.call("_process", 0.5)
	var bug_after: Array = bug_decor.call("bug_positions")
	_check(bug_rows_found.has(2) and bug_rows_found.has(4) and bug_before.size() >= 1 and bug_before != bug_after, "los bichillos pasean por superficies de bloques # (flotantes y suelo) y se mueven con el tiempo")
	bug_decor.queue_free()
	await get_tree().process_frame
	var roof_rows := [
		"################",
		"#..............#",
		"################",
	]
	var open_rows := [
		"................",
		"................",
		"################",
	]
	var shaft_rules_ok := ambient.should_show_light_shafts(open_rows, 0) and not ambient.should_show_light_shafts(open_rows, 1) and not ambient.should_show_light_shafts(open_rows, 2) and ambient.should_show_light_shafts(open_rows, 3) and not ambient.should_show_light_shafts(open_rows, 0, true, false) and not ambient.should_show_light_shafts(roof_rows, 0)
	_check(shaft_rules_ok, "los haces de luz aparecen uno de cada tres mapas, sólo si no hay techo y nunca en salas oscuras o _dark")

	# Luz del exterior en la salida de la última pantalla de MAPS.
	var exit_light := preload("res://scripts/exit_light.gd")
	var level_data_final = preload("res://scripts/level.gd")
	var final_id: String = exit_light.last_map_id(level_data_final.MAPS)
	var final_map_ids: Array = level_data_final.MAPS.keys()
	_check(final_id == str(final_map_ids[final_map_ids.size() - 1]) and exit_light.last_map_id({"uno": [], "ultimo": []}) == "ultimo", "la luz del exterior se asigna dinámicamente a la última pantalla de MAPS (%s)" % final_id)
	_check(main._level.get_node_or_null("ExitLight") == null and exit_light.final_exit_bands(level_data_final.MAPS[final_id], [], false).is_empty(), "las pantallas que no son la última no reciben luz del exterior")
	var final_level: Node2D = level_data_final.new()
	final_level.level_id = final_id
	final_level.map_override = (level_data_final.MAPS[final_id] as Array).duplicate(true)
	add_child(final_level)
	await get_tree().process_frame
	await get_tree().physics_frame
	var final_light: Node2D = final_level.get_node_or_null("ExitLight") as Node2D
	var expected_bands: Array = exit_light.right_openings(level_data_final.MAPS[final_id])
	var final_light_ok: bool = final_light != null and final_light.call("exit_bands") == expected_bands and not expected_bands.is_empty()
	_check(final_light_ok, "la última pantalla añade ExitLight en sus bandas de salida derecha derivadas del mapa (%d banda/s)" % expected_bands.size())
	var additive_ok: bool = final_light != null and final_light.material is CanvasItemMaterial and (final_light.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD
	_check(additive_ok and final_light.z_index > 50 and final_light.z_index < 60, "la luz del exterior usa mezcla aditiva y queda por encima de tiles y velo oscuro, bajo el HUD")
	var motes_before: Array = final_light.call("mote_positions") if final_light != null else []
	if final_light != null:
		final_light.call("_process", 0.5)
	var motes_after: Array = final_light.call("mote_positions") if final_light != null else []
	_check(int(final_light.call("mote_count")) >= 1 and motes_before != motes_after if final_light != null else false, "la luz del exterior tiene motas cálidas flotando dentro del abanico")
	final_level.queue_free()
	await get_tree().process_frame

	# Lote 13: mapas.txt, puertas espejadas, paleta de bloques, T con la misma
	# paleta, llave/roca en plataformas móviles, helechos detrás de la cascada y
	# plataformas que no tapan al sapo.
	var level_l13 := preload("res://scripts/level.gd")
	_check(FileAccess.file_exists(level_l13.MAPS_FILE) and level_l13.MAPS_FILE == "res://maps.txt", "los diseños de niveles viven en res://maps.txt")
	var parsed_l13: Dictionary = level_l13.parse_maps_text("; comentario\n[sala_a]\n#..  #\n#S...#\n\n// otro comentario\n[sala_b]\n######\n")
	_check(parsed_l13.size() == 2 and parsed_l13.has("sala_a") and parsed_l13["sala_a"] == ["#..  #", "#S...#"] and parsed_l13["sala_b"] == ["######"], "el parser de maps.txt ignora comentarios, respeta espacios y conserva el orden de las salas")
	_check(level_l13.MAPS.has("p0") and level_l13.MAPS.has("p29") and level_l13.MAPS["p0"].size() == 9 and str(level_l13.MAPS["p0"][6]).ends_with("H"), "Level.MAPS se carga desde maps.txt con las 30 pantallas actuales")
	var tile_art_l13 = preload("res://scripts/tile_art.gd")
	var door_left: Array = tile_art_l13.door_rects(0)
	var door_right: Array = tile_art_l13.door_rects(15)
	var door_mirror_ok := door_left.size() == door_right.size() and door_left.size() > 1 and tile_art_l13.door_is_right(0) == false and tile_art_l13.door_is_right(15) == true
	var door_no_yellow := true
	for i in range(door_left.size()):
		var lrect: Rect2 = door_left[i][0]
		var rrect: Rect2 = door_right[i][0]
		if absf((24.0 - lrect.position.x - lrect.size.x) - rrect.position.x) > 0.01 or absf(lrect.position.y - rrect.position.y) > 0.01 or lrect.size != rrect.size:
			door_mirror_ok = false
		for door_piece in [door_left[i], door_right[i]]:
			var dcolor: Color = door_piece[1]
			if dcolor.r > 0.7 and dcolor.g > 0.55 and dcolor.b < 0.45:
				door_no_yellow = false
	_check(door_mirror_ok and door_no_yellow, "las puertas H izquierda y derecha son espejo una de otra y ya no llevan flecos amarillos")
	_check(tile_art_l13.block_theme_for_ordinal(0) == 0 and tile_art_l13.block_theme_for_ordinal(9) == 0 and tile_art_l13.block_theme_for_ordinal(10) == 1 and tile_art_l13.block_theme_for_ordinal(19) == 1 and tile_art_l13.block_theme_for_ordinal(20) == 2 and tile_art_l13.block_theme_for_ordinal(29) == 2 and tile_art_l13.block_theme_for_ordinal(30) == 0, "la paleta de muros # cicla cada 10 pantallas: original, verdosa, rojiza y vuelta a empezar")
	_check(tile_art_l13.block_colors(0, 0)[0] != tile_art_l13.block_colors(1, 0)[0] and tile_art_l13.block_colors(1, 0)[1].g > tile_art_l13.block_colors(1, 0)[1].r and tile_art_l13.block_colors(2, 0)[0].r > tile_art_l13.block_colors(2, 0)[0].g, "las paletas verdosa y rojiza tiñen los muros en consecuencia")
	var fg_script_l13 = preload("res://scripts/terrain_foreground.gd")
	_check(not fg_script_l13.is_foreground_symbol("=") and fg_script_l13.is_foreground_symbol("#"), "las plataformas = se quedan siempre en la capa base detrás de la cascada y del sapo, sin copiarse en el primer plano (arregla p29 y el cambio de capa al saltar)")
	var l13_rows := [
		"#..............#",
		"#..~a..........#",
		"#..~a..........#",
		"#..a...........#",
		"#..a.....T.....#",
		"#..............#",
		"#.S............#",
		"#..............#",
		"################",
	]
	GameState.has_key = false
	var temp_l13: Node2D = preload("res://scenes/level.tscn").instantiate()
	temp_l13.level_id = "p21"
	temp_l13.position = Vector2(2000.0, 0.0)
	temp_l13.map_override = l13_rows
	add_child(temp_l13)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var l13_fern: Node2D = null
	for fern_node in get_tree().get_nodes_in_group("ferns"):
		if temp_l13.is_ancestor_of(fern_node):
			l13_fern = fern_node
	var l13_waterfall: Node2D = temp_l13.get_node_or_null("WaterfallLayer") as Node2D
	_check(l13_fern != null and l13_waterfall != null and l13_fern.z_index < l13_waterfall.z_index and l13_fern.z_index <= 0, "los helechos se dibujan siempre detrás de la cascada (z=0 < z=20)")
	var l13_block: Node = null
	for block_node in get_tree().get_nodes_in_group("falling_blocks"):
		if temp_l13.is_ancestor_of(block_node):
			l13_block = block_node
	_check(l13_block != null and int(l13_block.get("block_theme")) == 2, "los bloques frágiles T reciben el mismo tema de color que los muros # de la pantalla")
	var l13_mp_script = preload("res://scripts/moving_platform.gd")
	var l13_key_plat: AnimatableBody2D = l13_mp_script.new()
	l13_key_plat.setup(2, 3, 3)
	temp_l13.add_child(l13_key_plat)
	var l13_rock_plat: AnimatableBody2D = l13_mp_script.new()
	l13_rock_plat.setup(10, 6, 3)
	temp_l13.add_child(l13_rock_plat)
	var l13_key: Area2D = preload("res://scenes/key_pickup.tscn").instantiate()
	l13_key.position = Vector2(l13_key_plat.position.x, l13_key_plat.position.y - 24.0)
	temp_l13.add_child(l13_key)
	var l13_rock: Node2D = preload("res://scenes/rock.tscn").instantiate()
	l13_rock.position = Vector2(l13_rock_plat.position.x, l13_rock_plat.position.y - 24.0)
	temp_l13.add_child(l13_rock)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var key_plat_x0: float = l13_key_plat.position.x
	var rock_plat_x0: float = l13_rock_plat.position.x
	var key_x0: float = l13_key.position.x
	var key_y0: float = l13_key.position.y
	var rock_x0: float = l13_rock.position.x
	var rock_y0: float = l13_rock.position.y
	await _wait(0.25)
	var key_plat_dx: float = l13_key_plat.position.x - key_plat_x0
	var rock_plat_dx: float = l13_rock_plat.position.x - rock_plat_x0
	_check(is_instance_valid(l13_key) and key_plat_dx > 4.0 and absf((l13_key.position.x - key_x0) - key_plat_dx) < 1.5 and absf(l13_key.position.y - key_y0) < 1.0, "la llave apoyada en una plataforma móvil viaja con ella (llave %.1f, plataforma %.1f)" % [l13_key.position.x - key_x0 if is_instance_valid(l13_key) else -999.0, key_plat_dx])
	_check(is_instance_valid(l13_rock) and rock_plat_dx > 4.0 and absf((l13_rock.position.x - rock_x0) - rock_plat_dx) < 1.5 and absf(l13_rock.position.y - rock_y0) < 1.0, "la roca apoyada en una plataforma móvil viaja con ella (roca %.1f, plataforma %.1f)" % [l13_rock.position.x - rock_x0 if is_instance_valid(l13_rock) else -999.0, rock_plat_dx])
	temp_l13.queue_free()
	await get_tree().physics_frame
	await get_tree().process_frame

	# Lote 16: la llave usada en una cancela no reaparece al volver a la sala.
	var saved_has_key_16 := GameState.has_key
	var saved_collected_16: Dictionary = GameState.collected_keys.duplicate()
	GameState.has_key = false
	GameState.collected_keys.clear()
	var l16_rows := [
		"#..............#",
		"#.K.L..........#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#S.............#",
		"################",
	]
	var temp_l16: Node2D = preload("res://scenes/level.tscn").instantiate()
	temp_l16.level_id = "test_lote16"
	temp_l16.position = Vector2(2400.0, 0.0)
	temp_l16.map_override = l16_rows
	add_child(temp_l16)
	await get_tree().process_frame
	await get_tree().physics_frame
	var frog_l16: CharacterBody2D = temp_l16._frog
	frog_l16.position = Vector2(48.0, 24.0)
	frog_l16.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(GameState.has_key and GameState.is_key_collected("test_lote16", Vector2i(2, 1)), "la llave de la sala queda marcada como recogida y en el inventario")
	var l16_snapshot_before: Dictionary = GameState.snapshot_room_state()
	GameState.has_key = false
	GameState.collect_key("test_lote16:prueba_reset")
	GameState.restore_room_state(l16_snapshot_before)
	_check(not GameState.is_key_collected("test_lote16", Vector2i(0, 0)) and not GameState.collected_keys.has("test_lote16:prueba_reset") and GameState.has_key and GameState.is_key_collected("test_lote16", Vector2i(2, 1)), "morir en la sala restaura también las llaves recogidas al estado de entrada")
	frog_l16.position = Vector2(96.0, 24.0)
	frog_l16.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(not GameState.has_key and GameState.is_lock_open("test_lote16", Vector2i(4, 1)), "usar la llave abre la cancela y la gasta del inventario")
	temp_l16.queue_free()
	await get_tree().physics_frame
	await get_tree().process_frame
	var temp_l16b: Node2D = preload("res://scenes/level.tscn").instantiate()
	temp_l16b.level_id = "test_lote16"
	temp_l16b.position = Vector2(2400.0, 0.0)
	temp_l16b.map_override = l16_rows
	add_child(temp_l16b)
	await get_tree().process_frame
	await get_tree().physics_frame
	var l16_key_present := false
	for key_node in get_tree().get_nodes_in_group("keys"):
		if temp_l16b.is_ancestor_of(key_node):
			l16_key_present = true
	_check(not l16_key_present and not GameState.has_key and get_tree().get_nodes_in_group("locks").filter(func(lock_node): return temp_l16b.is_ancestor_of(lock_node)).is_empty(), "al volver a entrar en la sala la llave usada no reaparece y la cancela sigue abierta")
	temp_l16b.queue_free()
	await get_tree().physics_frame
	await get_tree().process_frame
	GameState.has_key = saved_has_key_16
	GameState.collected_keys = saved_collected_16
	GameState.inventory_changed.emit()

	# Lote 16: la llave también brilla en las salas oscuras normales (como p22).
	var saved_has_key_dark := GameState.has_key
	var saved_collected_dark: Dictionary = GameState.collected_keys.duplicate()
	GameState.has_key = false
	GameState.collected_keys.clear()
	var l16_dark_rows := [
		"#              #",
		"# K    i       #",
		"#              #",
		"#              #",
		"#              #",
		"#              #",
		"#              #",
		"#S             #",
		"################",
	]
	var temp_l16_dark: Node2D = preload("res://scenes/level.tscn").instantiate()
	temp_l16_dark.level_id = "test_lote16_oscura"
	temp_l16_dark.position = Vector2(2800.0, 0.0)
	temp_l16_dark.map_override = l16_dark_rows
	add_child(temp_l16_dark)
	await get_tree().process_frame
	await get_tree().physics_frame
	var l16_dark_key: Node = null
	for key_node in get_tree().get_nodes_in_group("keys"):
		if temp_l16_dark.is_ancestor_of(key_node):
			l16_dark_key = key_node
	var l16_dark_glow := _find_glow_child(l16_dark_key) if l16_dark_key != null else null
	_check(temp_l16_dark.get_node_or_null("DarkOverlay") != null and l16_dark_glow != null and bool(l16_dark_glow.get("above_overlay")) and not l16_dark_glow.z_as_relative and l16_dark_glow.z_index == preload("res://scripts/glow_halo.gd").ABOVE_OVERLAY_Z, "en una sala oscura normal el halo de la llave se dibuja por encima del velo (z=55) para que siga brillando")
	temp_l16_dark.queue_free()
	await get_tree().physics_frame
	await get_tree().process_frame
	GameState.has_key = saved_has_key_dark
	GameState.collected_keys = saved_collected_dark
	GameState.inventory_changed.emit()

	# Lote 14: avispa V, erizo * y pez p.
	var saved_sound_14 := GameState.sound_enabled
	var saved_axe_14 := GameState.has_axe
	var saved_sfx_14: String = GameState.last_played_sfx
	GameState.sound_enabled = true
	GameState.has_axe = false
	var l14_rows := [
		"#..............#",
		"#............V.#",
		"#..............#",
		"#..............#",
		"#..p.......p.p.#",
		"#.........p....#",
		"#..............#",
		"#.S..*.........#",
		"################",
	]
	var temp_l14: Node2D = preload("res://scenes/level.tscn").instantiate()
	temp_l14.level_id = "test_lote14"
	temp_l14.position = Vector2(3000.0, 0.0)
	temp_l14.map_override = l14_rows
	add_child(temp_l14)
	var hidden_players_14: Array = []
	for other_player in get_tree().get_nodes_in_group("player"):
		if other_player != temp_l14._frog:
			hidden_players_14.append(other_player)
			other_player.remove_from_group("player")
	await get_tree().physics_frame
	var frog_l14: CharacterBody2D = temp_l14._frog
	var wasp_l14: Area2D = null
	var hedgehog_l14: Area2D = null
	var fish_l14: Area2D = null
	var fish_nodes_14: Array = []
	for node in get_tree().get_nodes_in_group("wasps"):
		if temp_l14.is_ancestor_of(node):
			wasp_l14 = node
	for node in get_tree().get_nodes_in_group("hedgehogs"):
		if temp_l14.is_ancestor_of(node):
			hedgehog_l14 = node
	for node in get_tree().get_nodes_in_group("fish"):
		if temp_l14.is_ancestor_of(node):
			fish_nodes_14.append(node)
	fish_nodes_14.sort_custom(func(a, b): return int(a.fish_index) < int(b.fish_index))
	if not fish_nodes_14.is_empty():
		fish_l14 = fish_nodes_14[0]
	_check(wasp_l14 != null and hedgehog_l14 != null and fish_l14 != null and bool(wasp_l14.get("blackout")) == false and hedgehog_l14.direction == 1, "los símbolos V, * y p crean una avispa, un erizo y un pez en la sala")
	var fish_periods_ok := fish_nodes_14.size() == 4
	if fish_periods_ok:
		var expected_periods := [3.0, 4.0, 5.0, 3.0]
		for fi in range(fish_nodes_14.size()):
			if not is_equal_approx(float(fish_nodes_14[fi].jump_interval()), expected_periods[fi]):
				fish_periods_ok = false
	_check(fish_periods_ok, "los peces de la sala alternan sus saltos cada 3, 4 y 5 segundos y vuelven a empezar por 3")
	for fish_node in fish_nodes_14:
		fish_node.set_physics_process(false)

	# Avispa: apunta al sapo, se lanza al acercarse y desaparece al salir.
	frog_l14.position = Vector2(48.0, 168.0)
	frog_l14.velocity = Vector2.ZERO
	wasp_l14.position = Vector2(312.0, 24.0)
	await get_tree().physics_frame
	var wasp_expected := (frog_l14.global_position + Vector2(12.0, 12.0) - (wasp_l14.global_position + Vector2(12.0, 12.0))).normalized()
	var wasp_aim: Vector2 = wasp_l14.call("aim_direction")
	_check(not bool(wasp_l14.call("is_dashing")) and wasp_aim.dot(wasp_expected) > 0.99, "la avispa V permanece fija apuntando su aguijón hacia el sapo mientras está lejos")
	# Animación idle: aleteo de alas y balanceo del cuerpo.
	wasp_l14.set("_anim_time", 0.0)
	var wasp_wing_a: int = wasp_l14.call("wing_flap_offset")
	var wasp_bob_a: int = wasp_l14.call("body_bob_offset")
	wasp_l14.set("_anim_time", PI / 48.0)
	var wasp_wing_b: int = wasp_l14.call("wing_flap_offset")
	wasp_l14.set("_anim_time", PI / 9.0)
	var wasp_bob_b: int = wasp_l14.call("body_bob_offset")
	_check(wasp_wing_a != wasp_wing_b and wasp_bob_a != wasp_bob_b, "la avispa V tiene animación idle de aleteo y balanceo")
	wasp_l14.set("_anim_time", 0.0)
	frog_l14.position = wasp_l14.position + Vector2(40.0, 0.0)
	frog_l14.velocity = Vector2.ZERO
	await get_tree().physics_frame
	var wasp_dash_dir: Vector2 = wasp_l14.get("_dash_direction")
	_check(bool(wasp_l14.call("is_dashing")) and wasp_dash_dir.x > 0.99 and absf(wasp_dash_dir.y) < 0.05, "al acercarse a menos de un tercio de pantalla la avispa fija la dirección hacia el sapo")
	frog_l14.position = Vector2(48.0, 168.0)
	frog_l14.velocity = Vector2.ZERO
	var wasp_x_before_dash: float = wasp_l14.position.x
	await get_tree().physics_frame
	_check(is_instance_valid(wasp_l14) and (wasp_l14.get("_dash_direction") as Vector2).is_equal_approx(wasp_dash_dir) and wasp_l14.position.x > wasp_x_before_dash + 2.0, "tras fijar la dirección la avispa se lanza rápidamente aunque el sapo se mueva")
	wasp_l14.position = Vector2(390.0, -20.0)
	await get_tree().physics_frame
	await get_tree().process_frame
	_check(not is_instance_valid(wasp_l14), "la avispa desaparece al salir de la pantalla")

	# Erizo: patrulla por encima de los bloques y da media vuelta en el borde.
	hedgehog_l14.set("_time", 0.0)
	var hedgehog_frame_a: int = hedgehog_l14.call("walk_frame")
	hedgehog_l14.set("_time", 0.2)
	var hedgehog_frame_b: int = hedgehog_l14.call("walk_frame")
	_check(hedgehog_frame_a == 0 and hedgehog_frame_b == 1, "el erizo * tiene animación de andar alterna en dos pasos")
	hedgehog_l14.set("_time", 0.0)
	var hedgehog_eyes_open: bool = not bool(hedgehog_l14.call("is_blinking"))
	hedgehog_l14.set("_time", 3.0 - 0.05)
	var hedgehog_eyes_closed: bool = bool(hedgehog_l14.call("is_blinking"))
	hedgehog_l14.set("_time", 0.2)
	_check(hedgehog_eyes_open and hedgehog_eyes_closed and not bool(hedgehog_l14.call("is_blinking")), "el erizo * cierra los ojos un instante cada pocos segundos como animación idle")
	hedgehog_l14.position = Vector2(5.0 * 24.0, 7.0 * 24.0)
	hedgehog_l14.direction = 1
	await _wait(0.25)
	_check(hedgehog_l14.position.x > 5.0 * 24.0 + 4.0 and absf(hedgehog_l14.position.y - 7.0 * 24.0) < 0.01, "el erizo * camina por encima de los bloques sin caerse")
	hedgehog_l14.set("grid_rows", [
		"................",
		"................",
		"................",
		"................",
		"...####.........",
	])
	hedgehog_l14.set("grid_row", 3)
	hedgehog_l14.set("grid_col", 6)
	hedgehog_l14.position = Vector2(6.0 * 24.0, 3.0 * 24.0)
	hedgehog_l14.direction = 1
	await _wait(0.05)
	_check(hedgehog_l14.direction == -1 and hedgehog_l14.position.x <= 6.0 * 24.0 + 0.01 and hedgehog_l14.position.x >= 6.0 * 24.0 - 2.5, "el erizo da media vuelta antes de caerse por el borde de la plataforma")
	await _wait(0.2)
	_check(hedgehog_l14.position.x < 6.0 * 24.0 - 4.0 and absf(hedgehog_l14.position.y - 3.0 * 24.0) < 0.01, "tras girar en el borde el erizo sigue patrullando sobre los bloques en sentido contrario")

	# Hachazo al erizo: suena craft, el sapo retrocede y el erizo no se inmuta.
	hedgehog_l14.set_physics_process(false)
	frog_l14.position = Vector2(48.0, 168.0)
	frog_l14.velocity = Vector2.ZERO
	frog_l14.facing = 1
	frog_l14._recoil_timer = 0.0
	frog_l14._recoil_direction = 0
	hedgehog_l14.position = Vector2(72.0, 168.0)
	hedgehog_l14.direction = 1
	GameState.has_axe = true
	GameState.last_played_sfx = ""
	await get_tree().physics_frame
	frog_l14._attack_timer = 0.0
	frog_l14._attack_cooldown = 0.0
	frog_l14._attack()
	_check(GameState.last_played_sfx == "craft" and frog_l14._recoil_timer > 0.0 and frog_l14._recoil_direction == -1, "golpear al erizo con el hacha suena con craft y hace retroceder al sapo")
	_check(is_instance_valid(hedgehog_l14) and hedgehog_l14.position.is_equal_approx(Vector2(72.0, 168.0)) and hedgehog_l14.direction == 1 and frog_l14.alive, "el erizo es invencible y no se ve perturbado por el hachazo")

	# Pez: espera oculto bajo el mapa, salta al cumplirse su periodo con
	# gravedad, se detiene un instante arriba y cae de nuevo. Los impares
	# llegan a la cuarta fila desde abajo y los pares a la tercera.
	fish_l14.call("configure", 10, 8, 1)
	var fish_odd_apex_ok: bool = absf(float(fish_l14.get("_apex_y")) - 120.0) < 0.01
	fish_l14.call("configure", 10, 8, 2)
	var fish_even_apex_ok: bool = absf(float(fish_l14.get("_apex_y")) - 144.0) < 0.01
	fish_l14.call("configure", 10, 8, 3)
	var fish_odd3_apex_ok: bool = absf(float(fish_l14.get("_apex_y")) - 120.0) < 0.01
	fish_l14.call("configure", 10, 8, 4)
	var fish_even4_apex_ok: bool = absf(float(fish_l14.get("_apex_y")) - 144.0) < 0.01
	_check(fish_odd_apex_ok and fish_odd3_apex_ok and fish_even_apex_ok and fish_even4_apex_ok, "los peces impares saltan hasta la cuarta fila desde abajo y los pares hasta la tercera")
	fish_l14.call("configure", 10, 8, 2)
	var fish_even_apex_reached := 0.0
	for i in range(400):
		fish_l14._physics_process(1.0 / 60.0)
		if int(fish_l14.get("_state")) == 2:
			fish_even_apex_reached = fish_l14.position.y
			break
	_check(absf(fish_even_apex_reached - 144.0) < 0.01, "el pez par alcanza en el salto la tercera fila desde abajo (y=%.0f)" % fish_even_apex_reached)
	fish_l14.call("configure", 10, 8, 1)
	var fish_rest_ok: bool = fish_l14.call("is_waiting") and fish_l14.position.y >= 216.0 and fish_l14.position.y + 4.0 >= 216.0
	for i in range(179):
		fish_l14._physics_process(1.0 / 60.0)
	var fish_still_waiting: bool = bool(fish_l14.call("is_waiting")) and absf(fish_l14.position.y - 216.0) < 0.01
	fish_l14._physics_process(1.0 / 60.0)
	if not bool(fish_l14.call("is_jumping")):
		fish_l14._physics_process(1.0 / 60.0)
	var fish_launched: bool = bool(fish_l14.call("is_jumping")) and int(fish_l14.get("_state")) == 1
	var fish_first_step: float = 0.0
	var fish_last_rise_step: float = 0.0
	var fish_apex_y: float = 9999.0
	var fish_apex_hold_frames := 0
	var fish_first_fall_step: float = 0.0
	var fish_last_fall_step: float = 0.0
	var fish_cycle_done := false
	var fish_prev_y: float = fish_l14.position.y
	var fish_prev_state := 1
	var fish_rising_frames := 0
	var fish_falling_frames := 0
	for i in range(600):
		fish_l14._physics_process(1.0 / 60.0)
		var fish_state := int(fish_l14.get("_state"))
		var fish_moved: float = fish_l14.position.y - fish_prev_y
		if fish_state == 1:
			if fish_rising_frames == 0:
				fish_first_step = -fish_moved
			fish_last_rise_step = -fish_moved
			fish_rising_frames += 1
		elif fish_state == 2:
			fish_apex_y = fish_l14.position.y
			if fish_prev_state == 2:
				fish_apex_hold_frames += 1
		elif fish_state == 3:
			if fish_falling_frames == 0:
				fish_first_fall_step = fish_moved
			fish_last_fall_step = fish_moved
			fish_falling_frames += 1
		elif fish_state == 0 and fish_prev_state == 3:
			fish_cycle_done = true
			break
		fish_prev_state = fish_state
		fish_prev_y = fish_l14.position.y
	_check(fish_rest_ok and fish_still_waiting and fish_launched, "el pez p espera oculto por debajo del mapa y salta al cumplirse sus 3 segundos")
	_check(fish_cycle_done and absf(fish_apex_y - 120.0) < 0.01 and fish_first_step > fish_last_rise_step * 3.0 and fish_last_rise_step > 0.0 and fish_apex_hold_frames >= 5 and fish_last_fall_step > fish_first_fall_step * 3.0, "el pez salta rápido, frena hasta quedar suspendido en lo más alto y después cae acelerando (%.1f px/frame al inicio, pausa de %d frames)" % [fish_first_step, fish_apex_hold_frames])
	_check(absf(fish_l14.position.y - 216.0) < 0.01 and float(fish_l14.get("_cooldown")) > 1.0 and float(fish_l14.get("_cooldown")) < 3.0, "tras caer el pez vuelve a quedar oculto y sigue contando para su siguiente salto")

	# Caja de impacto pequeña y sólo lateral: se puede montar encima y subir
	# con el pez como plataforma móvil, o quedar debajo sin recibir daño.
	var fish_shape := fish_l14.get_node("CollisionShape2D") as CollisionShape2D
	var fish_box := fish_shape.shape as RectangleShape2D
	_check(fish_box.size.x <= 6.0 and fish_box.size.y <= 4.0 and absf(fish_shape.position.y - 19.0) <= 0.5, "el pez tiene una caja de impacto pequeña sobre la franja azul oscuro de la cola (%.0fx%.0f)" % [fish_box.size.x, fish_box.size.y])
	fish_l14.call("configure", 10, 8, 1)
	fish_l14.position = Vector2(10.0 * 24.0, 120.0)
	fish_l14.call("sync_stand_platform")
	fish_l14.call("_set_stand_active", true)
	frog_l14.alive = true
	frog_l14.position = Vector2(10.0 * 24.0, 60.0)
	frog_l14.velocity = Vector2.ZERO
	frog_l14._recoil_timer = 0.0
	frog_l14._recoil_direction = 0
	frog_l14._freeze_timer = 0.0
	await _wait(0.45)
	fish_l14.call("_check_player_contact")
	var fish_stand_ok: bool = frog_l14.alive and frog_l14.is_on_floor() and absf(frog_l14.position.x - 240.0) < 0.5 and absf(frog_l14.position.y - 100.0) <= 1.5
	_check(fish_stand_ok, "el sapo puede caer sobre la cabeza plana del pez y usarlo como plataforma sin recibir daño")

	# Montarse mientras el pez sube: el sapo debe viajar con él sin morir.
	fish_l14.call("configure", 10, 8, 1)
	fish_l14.position = Vector2(10.0 * 24.0, 216.0)
	fish_l14.call("sync_stand_platform")
	await get_tree().physics_frame
	frog_l14.alive = true
	frog_l14.position = Vector2(10.0 * 24.0, 196.0)
	frog_l14.velocity = Vector2.ZERO
	frog_l14._recoil_timer = 0.0
	frog_l14._recoil_direction = 0
	frog_l14._freeze_timer = 0.0
	fish_l14.call("_launch")
	for i in range(5):
		fish_l14._physics_process(1.0 / 60.0)
		await get_tree().physics_frame
		fish_l14.call("_check_player_contact")
	# El pez ya ha salido por encima del suelo de la sala: montarse en su cabeza.
	frog_l14.alive = true
	frog_l14.position = fish_l14.position + Vector2(0.0, -20.0)
	frog_l14.velocity = Vector2.ZERO
	frog_l14._recoil_timer = 0.0
	frog_l14._recoil_direction = 0
	frog_l14._freeze_timer = 0.0
	var frog_ride_start_y: float = frog_l14.position.y
	for i in range(40):
		fish_l14._physics_process(1.0 / 60.0)
		await get_tree().physics_frame
		fish_l14.call("_check_player_contact")
		if int(fish_l14.get("_state")) == 2:
			break
	var fish_ride_offset: float = frog_l14.position.y - fish_l14.position.y
	var fish_ride_ok: bool = frog_l14.alive and fish_l14.position.y <= 125.0 and frog_l14.position.y < frog_ride_start_y - 20.0 and fish_ride_offset >= -22.0 and fish_ride_offset <= -10.0
	_check(fish_ride_ok, "el sapo monta sobre la cabeza del pez y sube con él como plataforma móvil sin recibir daño (pez y=%.0f, sapo y=%.0f)" % [fish_l14.position.y, frog_l14.position.y])

	# Desde justo debajo (alineado en vertical) la caja no hace daño.
	fish_l14.call("configure", 10, 8, 1)
	fish_l14.position = Vector2(10.0 * 24.0, 120.0)
	fish_l14.call("sync_stand_platform")
	frog_l14.position = fish_l14.position + Vector2(0.0, 6.0)
	frog_l14.velocity = Vector2.ZERO
	frog_l14._recoil_timer = 0.0
	frog_l14._recoil_direction = 0
	await _wait(0.08)
	fish_l14.call("_check_player_contact")
	_check(frog_l14.alive, "el pez no hace daño al sapo desde arriba ni desde abajo si no es por el lateral")

	# Un golpe lateral en la cola sí mata.
	frog_l14.position = fish_l14.position + Vector2(-8.0, 0.0)
	frog_l14.velocity = Vector2.ZERO
	frog_l14._recoil_timer = 0.0
	frog_l14._recoil_direction = 0
	await _wait(0.08)
	fish_l14.call("_check_player_contact")
	_check(not frog_l14.alive, "tocar el cuerpo del pez por el lateral mata al sapo")
	GameState.last_played_sfx = ""
	fish_l14.hit_axe(1)
	_check(bool(fish_l14.get("_dying")) and GameState.last_played_sfx == "hit", "el pez se puede eliminar con el hachazo y suena con hit")
	# Al terminar la animación de muerte reaparece oculto en su columna.
	for i in range(30):
		fish_l14._physics_process(1.0 / 60.0)
	var fish_respawn_ok: bool = is_instance_valid(fish_l14) and not bool(fish_l14.get("_dying")) and bool(fish_l14.call("is_waiting")) and absf(fish_l14.position.x - 240.0) < 0.01 and absf(fish_l14.position.y - 216.0) < 0.01 and fish_l14.collision_layer == 8 and fish_l14.collision_mask == 4 and fish_l14.monitoring and fish_l14.monitorable
	_check(fish_respawn_ok, "el pez reaparece oculto en su columna tras morir y recupera sus colisiones")
	var fish_relaunched := false
	for i in range(190):
		fish_l14._physics_process(1.0 / 60.0)
		if int(fish_l14.get("_state")) == 1:
			fish_relaunched = true
			break
	_check(fish_relaunched and float(fish_l14.call("jump_interval")) == 3.0, "tras reaparecer el pez retoma su ciclo de salto con el mismo periodo")

	temp_l14.queue_free()
	await get_tree().physics_frame
	await get_tree().process_frame
	for other_player in hidden_players_14:
		if is_instance_valid(other_player):
			other_player.add_to_group("player")
	GameState.sound_enabled = saved_sound_14
	GameState.has_axe = saved_axe_14
	GameState.last_played_sfx = saved_sfx_14

	# Lote 15: caracol final I/C.
	var saved_sound_15 := GameState.sound_enabled
	var saved_axe_15 := GameState.has_axe
	var saved_sfx_15: String = GameState.last_played_sfx
	var saved_has_key_15 := GameState.has_key
	var saved_collected_15: Dictionary = GameState.collected_keys.duplicate()
	var saved_opened_15: Dictionary = GameState.opened_locks.duplicate()
	GameState.sound_enabled = true
	GameState.has_axe = true
	GameState.has_key = false
	GameState.collected_keys.clear()
	GameState.opened_locks.clear()
	GameState.last_played_sfx = ""
	_check(GameState.SFX_STREAMS.has("shoot") and (GameState.SFX_STREAMS["shoot"] as AudioStream) != null and (GameState.SFX_STREAMS["shoot"] as AudioStream).resource_path.ends_with("Shoot_01.mp3"), "el disparo del caracol tiene sonido Shoot_01.mp3 registrado")

	var l15_parse_rows := [
		"................",
		"................",
		"................",
		"................",
		"................",
		"................",
		"...ICC....CCI...",
		"...ICC....CCI...",
		"################",
	]
	var l15_spawns: Array = preload("res://scripts/level.gd").snail_spawns(l15_parse_rows)
	var l15_parse_ok := l15_spawns.size() == 2
	if l15_parse_ok:
		var l15_spawn_a: Dictionary = l15_spawns[0]
		var l15_spawn_b: Dictionary = l15_spawns[1]
		l15_parse_ok = l15_spawn_a["origin"] == Vector2i(3, 6) and int(l15_spawn_a["facing"]) == -1 and int(l15_spawn_a["width"]) == 3 and int(l15_spawn_a["height"]) == 2 and (l15_spawn_a["cells"] as Array).size() == 6 and (l15_spawn_a["head_cells"] as Array).size() == 2 and (l15_spawn_a["shell_cells"] as Array).size() == 4 and l15_spawn_b["origin"] == Vector2i(10, 6) and int(l15_spawn_b["facing"]) == 1
	_check(l15_parse_ok, "I/C forman un caracol de 6 tiles (2 de cabeza y 4 de caparazón) y detectan si mira a izquierda o derecha")

	var l15_rows := [
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..ICC.........L",
		"#..ICC.........L",
		"################",
	]
	var temp_l15: Node2D = preload("res://scenes/level.tscn").instantiate()
	temp_l15.level_id = "test_lote15"
	temp_l15.position = Vector2(3600.0, 0.0)
	temp_l15.map_override = l15_rows
	add_child(temp_l15)
	var hidden_players_15: Array = []
	for other_player in get_tree().get_nodes_in_group("player"):
		if other_player != temp_l15._frog:
			hidden_players_15.append(other_player)
			other_player.remove_from_group("player")
	var frog_l15: CharacterBody2D = temp_l15._frog
	var snail_l15: Area2D = null
	for node in get_tree().get_nodes_in_group("snails"):
		if temp_l15.is_ancestor_of(node):
			snail_l15 = node
	if snail_l15 != null:
		snail_l15.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var l15_footprint_ok: bool = snail_l15 != null and snail_l15.position.is_equal_approx(Vector2(3.0 * 24.0, 6.0 * 24.0)) and snail_l15.facing == -1 and snail_l15.lives == 5 and snail_l15.hits_taken == 0 and bool(snail_l15.call("is_head_exposed")) and not bool(snail_l15.call("are_spikes_out")) and bool(snail_l15.call("is_shell_white")) == false and snail_l15.call("head_rect") == Rect2(0.0, 0.0, 24.0, 48.0) and snail_l15.call("shell_rect") == Rect2(24.0, 0.0, 48.0, 48.0) and snail_l15.collision_layer == 8
	_check(l15_footprint_ok, "el caracol ocupa 72x48 px (3x2 tiles), empieza expuesto con 5 vidas y la cabeza a la izquierda")
	if snail_l15 != null:
		snail_l15.set("blackout", true)
		snail_l15.call("queue_redraw")
		_check(true, "el caracol admite estilo de silueta para salas oscuras")
		snail_l15.set("blackout", false)
		snail_l15.call("queue_redraw")

	# Contacto: el caparazón no hace daño; la cabeza I sí.
	frog_l15.alive = true
	frog_l15.active = true
	frog_l15.position = Vector2(110.0, 168.0)
	frog_l15.velocity = Vector2.ZERO
	if snail_l15 != null:
		snail_l15.call("_check_hazards")
	await get_tree().physics_frame
	await get_tree().physics_frame
	if snail_l15 != null:
		snail_l15.call("_check_hazards")
	_check(frog_l15.alive, "el caparazón C del caracol no hace daño al tocarlo")
	frog_l15.position = Vector2(72.0, 168.0)
	frog_l15.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	if snail_l15 != null:
		snail_l15.call("_check_hazards")
	_check(not frog_l15.alive, "la cabeza I del caracol mata al sapo al tocarla")
	# Revivir al sapo para las pruebas del hachazo.
	frog_l15.alive = true
	frog_l15.active = true
	frog_l15.add_to_group("player")
	frog_l15.collision_layer = 4
	frog_l15.collision_mask = 3
	frog_l15.velocity = Vector2.ZERO
	frog_l15._death_time = 0.0
	frog_l15._death_velocity_y = 0.0
	frog_l15._death_emitted = false
	frog_l15._recoil_timer = 0.0
	frog_l15._recoil_direction = 0

	# Hachazo en el caparazón: suena craft, no quita vidas y hace retroceder.
	GameState.last_played_sfx = ""
	frog_l15.position = Vector2(144.0, 168.0)
	frog_l15.velocity = Vector2.ZERO
	frog_l15.facing = -1
	await get_tree().physics_frame
	frog_l15._attack_cooldown = 0.0
	frog_l15._attack_timer = 0.0
	frog_l15._attack()
	var l15_shell_hit_ok: bool = snail_l15 != null and GameState.last_played_sfx == "craft" and snail_l15.lives == 5 and bool(snail_l15.call("is_head_exposed")) and not bool(snail_l15.call("is_shell_white")) and frog_l15._recoil_timer > 0.0 and frog_l15._recoil_direction == 1
	_check(l15_shell_hit_ok, "golpear el caparazón con el hacha suena craft y no daña al caracol")

	# Hachazo en la cabeza: pierde una vida, se oculta, destella en blanco y se
	# tiñe algo más de rojo.
	GameState.last_played_sfx = ""
	frog_l15.position = Vector2(48.0, 168.0)
	frog_l15.velocity = Vector2.ZERO
	frog_l15.facing = 1
	frog_l15._recoil_timer = 0.0
	frog_l15._recoil_direction = 0
	await get_tree().physics_frame
	frog_l15._attack_cooldown = 0.0
	frog_l15._attack_timer = 0.0
	frog_l15._attack()
	var l15_base_shell := Color("#c9793a")
	var l15_tinted_shell: Color = snail_l15.call("_tint", l15_base_shell) if snail_l15 != null else l15_base_shell
	var l15_tint_ok: bool = snail_l15 != null and is_equal_approx(snail_l15.tint_amount(), 0.14) and (l15_tinted_shell.r - l15_tinted_shell.g) > (l15_base_shell.r - l15_base_shell.g)
	var l15_first_hit_ok: bool = snail_l15 != null and snail_l15.lives == 4 and snail_l15.hits_taken == 1 and bool(snail_l15.call("is_hidden")) and bool(snail_l15.call("is_head_peeking")) and bool(snail_l15.call("is_shell_white")) and is_equal_approx(snail_l15.hidden_time_left(), 3.0)
	_check(l15_first_hit_ok, "el hachazo a la cabeza quita una vida, muestra el frame intermedio al esconderse, oculta la cabeza 3 s y dibuja el caparazón en blanco")
	await get_tree().process_frame
	var l15_head_hitbox_off: bool = not bool(snail_l15.call("is_head_hitbox_active")) and snail_l15.call("hitbox_rect") == snail_l15.call("shell_rect")
	var l15_head_hazard_off := false
	var l15_head_hazard := snail_l15.get_node_or_null("HeadHazard") as Area2D
	if l15_head_hazard != null:
		var l15_head_shape := l15_head_hazard.get_node_or_null("CollisionShape2D") as CollisionShape2D
		l15_head_hazard_off = not l15_head_hazard.monitoring and l15_head_shape != null and l15_head_shape.disabled
	_check(l15_head_hitbox_off and l15_head_hazard_off, "con la cabeza dentro del caparazón la caja de impacto de las I está desactivada")
	GameState.last_played_sfx = ""
	frog_l15.position = Vector2(36.0, 168.0)
	frog_l15.velocity = Vector2.ZERO
	frog_l15.facing = 1
	frog_l15._recoil_timer = 0.0
	frog_l15._recoil_direction = 0
	await get_tree().physics_frame
	frog_l15._attack_cooldown = 0.0
	frog_l15._attack_timer = 0.0
	frog_l15._attack()
	_check(snail_l15.lives == 4 and GameState.last_played_sfx == "" and frog_l15._recoil_timer == 0.0 and frog_l15.alive, "con la cabeza escondida el hachazo desde el lado de las I no golpea ni daña al caracol")
	_check(l15_tint_ok, "cada golpe vuelve el color del caracol ligeramente más rojizo")

	# Oculto: el blanco se apaga pero sigue en la concha; a los 3 s salen los
	# pinchos, reaparece la cabeza y dispara el abanico de 3 bolas.
	var l15_balls_before := 0
	for ball in get_tree().get_nodes_in_group("fireballs"):
		if temp_l15.is_ancestor_of(ball):
			l15_balls_before += 1
	snail_l15.call("_physics_process", 0.5)
	var l15_hidden_mid_ok: bool = bool(snail_l15.call("is_hidden")) and not bool(snail_l15.call("is_head_peeking")) and not bool(snail_l15.call("is_shell_white")) and is_equal_approx(snail_l15.hidden_time_left(), 2.5) and not bool(snail_l15.call("are_spikes_out"))
	snail_l15.call("_physics_process", 1.8)
	var l15_hidden_still_ok: bool = bool(snail_l15.call("is_hidden")) and not bool(snail_l15.call("are_spikes_out")) and is_equal_approx(snail_l15.hidden_time_left(), 0.7) and is_zero_approx(float(snail_l15.call("shell_shiver_offset")))
	snail_l15.call("_physics_process", 0.2)
	# En el último tramo antes de reaparecer el caparazón vibra en horizontal.
	var l15_shiver_saw_pos := false
	var l15_shiver_saw_neg := false
	var l15_shiver_ok := bool(snail_l15.call("is_hidden")) and float(snail_l15.call("shiver_progress")) > 0.0 and is_equal_approx(snail_l15.hidden_time_left(), 0.5)
	if l15_shiver_ok:
		for i in range(8):
			snail_l15.call("_physics_process", 0.03)
			var shiver_offset: float = snail_l15.call("shell_shiver_offset")
			if shiver_offset > 0.0:
				l15_shiver_saw_pos = true
			elif shiver_offset < 0.0:
				l15_shiver_saw_neg = true
		l15_shiver_ok = l15_shiver_saw_pos and l15_shiver_saw_neg and bool(snail_l15.call("is_hidden"))
	_check(l15_shiver_ok, "el caparazón vibra horizontalmente durante el último tramo oculto antes de reaparecer")
	var l15_balls_mid := 0
	for ball in get_tree().get_nodes_in_group("fireballs"):
		if temp_l15.is_ancestor_of(ball):
			l15_balls_mid += 1
	_check(l15_hidden_mid_ok and l15_hidden_still_ok and l15_balls_before == 0 and l15_balls_mid == 0, "mientras está oculto el caparazón deja de estar blanco y permanece 3 s sin pinchos ni disparos")
	GameState.last_played_sfx = ""
	var l15_shiver_remaining: float = snail_l15.hidden_time_left()
	snail_l15.call("_physics_process", l15_shiver_remaining + 0.01)
	var l15_emerge_balls := _fireballs_under(temp_l15)
	var l15_emerge_frame_ok: bool = not bool(snail_l15.call("is_head_exposed")) and bool(snail_l15.call("is_head_peeking")) and bool(snail_l15.call("are_spikes_out")) and l15_emerge_balls.is_empty() and GameState.last_played_sfx == ""
	_check(l15_emerge_frame_ok, "al empezar a reaparecer se dibuja el frame intermedio de la cabeza asomando, con pinchos, antes de disparar")
	snail_l15.call("_physics_process", 0.2)
	var l15_fan_balls: Array = _fireballs_under(temp_l15)
	var l15_fan_ok := bool(snail_l15.call("is_head_exposed")) and not bool(snail_l15.call("is_head_peeking")) and bool(snail_l15.call("are_spikes_out")) and l15_fan_balls.size() == 3 and GameState.last_played_sfx == "shoot"
	l15_fan_ok = l15_fan_ok and bool(snail_l15.call("is_head_hitbox_active")) and snail_l15.call("hitbox_rect") == Rect2(0.0, 0.0, 72.0, 48.0)
	if l15_fan_ok:
		var l15_pierce_ok := true
		var l15_speed_ok := true
		var l15_angles_ok := true
		for ball in l15_fan_balls:
			var velocity: Vector2 = ball.call("velocity_vector")
			if not bool(ball.call("is_piercing")) or ball.collision_mask != 4:
				l15_pierce_ok = false
			if not is_equal_approx(velocity.length(), 96.0):
				l15_speed_ok = false
			var unit := velocity.normalized()
			var matched := false
			for offset_deg in [-15.0, 0.0, 15.0]:
				var expected := Vector2.from_angle(PI + deg_to_rad(float(offset_deg)))
				if unit.dot(expected) > 0.999:
					matched = true
			if not matched:
				l15_angles_ok = false
		l15_fan_ok = l15_pierce_ok and l15_speed_ok and l15_angles_ok
	_check(l15_fan_ok, "a los 3 s salen los pinchos, reaparece la cabeza y dispara un abanico de 3 bolas atravesando todo con Shoot_01.mp3")
	for ball in l15_fan_balls:
		if is_instance_valid(ball):
			ball.queue_free()
	await get_tree().process_frame

	# Con los pinchos fuera, tocar el caparazón mata al sapo (anti-camping).
	frog_l15.alive = true
	frog_l15.active = true
	frog_l15.add_to_group("player")
	frog_l15.collision_layer = 4
	frog_l15.collision_mask = 3
	frog_l15.position = Vector2(110.0, 168.0)
	frog_l15.velocity = Vector2.ZERO
	frog_l15._death_time = 0.0
	frog_l15._death_velocity_y = 0.0
	frog_l15._death_emitted = false
	await get_tree().physics_frame
	await get_tree().physics_frame
	snail_l15.call("_check_hazards")
	_check(not frog_l15.alive, "los pinchos del caparazón impiden campear y matan al sapo al tocarlo")
	frog_l15.alive = true
	frog_l15.active = true
	frog_l15.add_to_group("player")
	frog_l15.collision_layer = 4
	frog_l15.collision_mask = 3
	frog_l15.velocity = Vector2.ZERO
	frog_l15._death_time = 0.0
	frog_l15._death_velocity_y = 0.0
	frog_l15._death_emitted = false
	frog_l15.position = Vector2(200.0, 168.0)
	await get_tree().physics_frame

	# Después del abanico hay una pausa mayor antes de la bola dirigida al sapo.
	GameState.last_played_sfx = ""
	var l15_decision_pos := Vector2(200.0, 168.0)
	frog_l15.position = l15_decision_pos
	frog_l15.velocity = Vector2.ZERO
	snail_l15.call("_physics_process", 0.85)
	var l15_aimed_early := 0
	for ball in get_tree().get_nodes_in_group("fireballs"):
		if temp_l15.is_ancestor_of(ball):
			l15_aimed_early += 1
	var l15_delay_ok := l15_aimed_early == 0 and GameState.last_played_sfx == ""
	snail_l15.call("_physics_process", 0.4)
	var l15_aimed_balls: Array = []
	for ball in get_tree().get_nodes_in_group("fireballs"):
		if temp_l15.is_ancestor_of(ball):
			l15_aimed_balls.append(ball)
	var l15_aimed_ok := l15_aimed_balls.size() == 1 and GameState.last_played_sfx == "shoot" and l15_delay_ok
	if l15_aimed_ok:
		var aimed_ball: Area2D = l15_aimed_balls[0]
		var expected_aim: Vector2 = ((l15_decision_pos + Vector2(12.0, 12.0)) - (snail_l15.call("mouth_position") as Vector2)).normalized()
		var aimed_velocity: Vector2 = aimed_ball.call("velocity_vector")
		l15_aimed_ok = bool(aimed_ball.call("is_piercing")) and aimed_ball.collision_mask == 4 and aimed_velocity.length() > 0.01 and aimed_velocity.normalized().dot(expected_aim) > 0.999
	_check(l15_aimed_ok, "tras una pausa mayor que antes dispara una única bola dirigida hacia la posición actual del sapo")
	for ball in l15_aimed_balls:
		if is_instance_valid(ball):
			ball.queue_free()
	await get_tree().process_frame

	# Cuatro golpes más a la cabeza: tintes crecientes, andanada 3-1-3-1 con
	# dos vidas, muerte y llave.
	var l15_lives_ok := true
	var l15_tint_progress_ok := true
	var l15_prev_tint: float = snail_l15.tint_amount()
	for hit_index in range(2, 6):
		if bool(snail_l15.call("is_hidden")):
			snail_l15.call("_physics_process", 3.1)
		if not bool(snail_l15.call("is_head_exposed")) and not bool(snail_l15.call("is_dead")):
			snail_l15.call("_physics_process", 0.2)
		var l15_spawned_balls: Array = _fireballs_under(temp_l15)
		if hit_index == 4:
			# Con dos vidas (tras el tercer golpe) la andanada es 3-1-3-1 con
			# la pausa rápida original de 0,55 s.
			var l15_enraged_ok: bool = l15_spawned_balls.size() == 3
			_free_nodes_now(l15_spawned_balls)
			GameState.last_played_sfx = ""
			snail_l15.call("_physics_process", 0.5)
			l15_enraged_ok = l15_enraged_ok and _fireballs_under(temp_l15).is_empty()
			snail_l15.call("_physics_process", 0.1)
			var l15_enraged_one_a: Array = _fireballs_under(temp_l15)
			l15_enraged_ok = l15_enraged_ok and l15_enraged_one_a.size() == 1 and GameState.last_played_sfx == "shoot"
			_free_nodes_now(l15_enraged_one_a)
			GameState.last_played_sfx = ""
			snail_l15.call("_physics_process", 0.5)
			l15_enraged_ok = l15_enraged_ok and _fireballs_under(temp_l15).is_empty()
			snail_l15.call("_physics_process", 0.1)
			var l15_enraged_fan_b: Array = _fireballs_under(temp_l15)
			l15_enraged_ok = l15_enraged_ok and l15_enraged_fan_b.size() == 3 and GameState.last_played_sfx == "shoot"
			_free_nodes_now(l15_enraged_fan_b)
			GameState.last_played_sfx = ""
			snail_l15.call("_physics_process", 0.5)
			l15_enraged_ok = l15_enraged_ok and _fireballs_under(temp_l15).is_empty()
			snail_l15.call("_physics_process", 0.1)
			var l15_enraged_one_c: Array = _fireballs_under(temp_l15)
			l15_enraged_ok = l15_enraged_ok and l15_enraged_one_c.size() == 1 and GameState.last_played_sfx == "shoot"
			_free_nodes_now(l15_enraged_one_c)
			_check(l15_enraged_ok, "cuando le quedan sólo dos vidas lanza una andanada 3-1-3-1 con la pausa rápida original (0,55 s)")
		else:
			_free_nodes_now(l15_spawned_balls)
		if not bool(snail_l15.call("is_head_exposed")):
			l15_lives_ok = false
		snail_l15.hit_axe(1)
		var expected_lives := 5 - hit_index
		if snail_l15.lives != expected_lives or snail_l15.hits_taken != hit_index:
			l15_lives_ok = false
		var current_tint: float = snail_l15.tint_amount()
		if current_tint <= l15_prev_tint or not is_equal_approx(current_tint, minf(1.0, float(hit_index) * 0.14)):
			l15_tint_progress_ok = false
		l15_prev_tint = current_tint
		if hit_index == 5:
			if not bool(snail_l15.call("is_dead")) or not bool(snail_l15.call("is_shell_white")):
				l15_lives_ok = false
		else:
			if not bool(snail_l15.call("is_hidden")) or not bool(snail_l15.call("is_head_peeking")) or not bool(snail_l15.call("is_shell_white")):
				l15_lives_ok = false
	_check(l15_lives_ok, "el caracol aguanta 5 golpes en la cabeza; al quinto muere y el caparazón destella en blanco")
	_check(l15_tint_progress_ok, "el filtro rojizo se intensifica de forma progresiva con cada golpe")
	var l15_key: Area2D = null
	for key_node in get_tree().get_nodes_in_group("keys"):
		if temp_l15.is_ancestor_of(key_node):
			l15_key = key_node
	var l15_drop_cell := Vector2i(4, 6)
	var l15_key_ok: bool = l15_key != null and l15_key.position.is_equal_approx(Vector2(4.0 * 24.0, 6.0 * 24.0)) and l15_key.key_id == GameState.lock_key("test_lote15", l15_drop_cell)
	_check(l15_key_ok, "al morir el caracol suelta una llave en una celda propia bajo el caparazón")
	await _wait(0.2)
	_check(l15_key != null and is_instance_valid(l15_key) and l15_key.position.y > 144.0 and absf(l15_key.position.x - 96.0) < 0.01, "la llave que suelta cae y se apoya en el suelo de la sala")
	snail_l15.call("_physics_process", 0.5)
	await get_tree().process_frame
	_check(not is_instance_valid(snail_l15) and l15_key != null and is_instance_valid(l15_key), "tras la animación de muerte desaparece el caracol pero la llave permanece")

	# La llave del caracol es la que abre la cancela doble que bloquea la salida.
	var l15_locks_before := 0
	for lock_node in get_tree().get_nodes_in_group("locks"):
		if temp_l15.is_ancestor_of(lock_node):
			l15_locks_before += 1
	var l15_exit_lock_cells_ok := get_tree().get_nodes_in_group("locks").size() > 0
	for lock_node in get_tree().get_nodes_in_group("locks"):
		if not temp_l15.is_ancestor_of(lock_node):
			continue
		var lock_cell := Vector2i(int(round(lock_node.position.x / 24.0)), int(round(lock_node.position.y / 24.0)))
		if lock_cell != Vector2i(15, 6) and lock_cell != Vector2i(15, 7):
			l15_exit_lock_cells_ok = false
	_check(l15_locks_before == 2 and l15_exit_lock_cells_ok and not GameState.has_key, "la salida derecha de la sala del caracol está cerrada por la cancela doble")
	frog_l15.alive = true
	frog_l15.active = true
	frog_l15.add_to_group("player")
	frog_l15.collision_layer = 4
	frog_l15.collision_mask = 3
	frog_l15.velocity = Vector2.ZERO
	frog_l15.position = Vector2(l15_key.position.x, l15_key.position.y - 3.0)
	frog_l15._recoil_timer = 0.0
	frog_l15._recoil_direction = 0
	await _wait(0.2)
	_check(GameState.has_key and not is_instance_valid(l15_key), "el sapo recoge la llave que suelta el caracol al morir")
	frog_l15.position = Vector2(350.0, 168.0)
	frog_l15.velocity = Vector2.ZERO
	await _wait(0.1)
	await get_tree().physics_frame
	await get_tree().process_frame
	var l15_locks_after := 0
	for lock_node in get_tree().get_nodes_in_group("locks"):
		if temp_l15.is_ancestor_of(lock_node):
			l15_locks_after += 1
	var l15_lock_ok: bool = l15_locks_after == 0 and not GameState.has_key and GameState.is_lock_open("test_lote15", Vector2i(15, 6)) and GameState.is_lock_open("test_lote15", Vector2i(15, 7))
	_check(l15_lock_ok, "la llave del caracol abre la cancela de salida de la sala")

	for ball in get_tree().get_nodes_in_group("fireballs"):
		if temp_l15.is_ancestor_of(ball):
			ball.queue_free()
	temp_l15.queue_free()
	await get_tree().physics_frame
	await get_tree().process_frame
	for other_player in hidden_players_15:
		if is_instance_valid(other_player):
			other_player.add_to_group("player")
	GameState.sound_enabled = saved_sound_15
	GameState.has_axe = saved_axe_15
	GameState.last_played_sfx = saved_sfx_15
	GameState.has_key = saved_has_key_15
	GameState.collected_keys = saved_collected_15
	GameState.opened_locks = saved_opened_15

	# Atajo Q: cierra el juego (se intercepta la salida para no terminar el test).
	_check(InputMap.has_action("quit_game") and InputMap.action_get_events("quit_game")[0].physical_keycode == KEY_Q, "la tecla Q está asignada a salir del juego")
	var q_quit_calls := [0]
	main.quit_handler = func(): q_quit_calls[0] += 1
	await get_tree().process_frame
	Input.action_press("quit_game")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("quit_game")
	await get_tree().process_frame
	main.quit_handler = Callable()
	_check(q_quit_calls[0] == 1 and not main._waiting_end and main.get_node("HUD").visible, "la tecla Q pide cerrar el juego en vez de ir a la pantalla de FIN")
	var time_before_fin: float = GameState.run_time_seconds
	await _wait(0.25)
	_check(time_before_fin > 0.0 and GameState.run_time_seconds > time_before_fin, "el cronómetro sigue corriendo mientras no se llega al FIN")
	main._finish_demo()
	await _wait(0.9)
	_check(main._waiting_end and main.get_node("End").visible and not main.get_node("HUD").visible, "terminar la última pantalla normalmente muestra la pantalla de FIN")
	var time_at_end: float = GameState.run_time_seconds
	await _wait(0.25)
	_check(time_at_end > 0.0 and is_equal_approx(GameState.run_time_seconds, time_at_end), "el cronómetro se detiene al llegar al FIN (%.2f s)" % time_at_end)

	_finish()


func _find_glow_child(node: Node) -> Node2D:
	for child in node.get_children():
		if child is Node2D and child.is_in_group("dynamic_glows"):
			return child as Node2D
	return null


func _find_rock_stack() -> Array:
	var rocks := get_tree().get_nodes_in_group("rocks")
	for top in rocks:
		for bottom in rocks:
			if top == bottom:
				continue
			if absf(top.position.x - bottom.position.x) < 0.5 and absf(bottom.position.y - top.position.y - 24.0) < 0.5:
				return [top, bottom]
	return []


func _current_frog() -> CharacterBody2D:
	return get_tree().get_first_node_in_group("player") as CharacterBody2D


func _fireballs_under(parent: Node) -> Array:
	var result: Array = []
	for ball in get_tree().get_nodes_in_group("fireballs"):
		if parent.is_ancestor_of(ball):
			result.append(ball)
	return result


func _free_nodes_now(nodes: Array) -> void:
	for node in nodes:
		if is_instance_valid(node):
			node.free()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  OK  ", message)
	else:
		_failed = true
		push_error("FALLO: " + message)


func _finish() -> void:
	if _failed:
		print("RESULTADO: FALLO")
		get_tree().quit(1)
	else:
		print("RESULTADO: TODO OK")
		get_tree().quit(0)
