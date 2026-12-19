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
	var frog := get_tree().get_first_node_in_group("player") as CharacterBody2D
	_check(frog != null, "el sapo existe")
	if frog == null:
		_finish()
		return

	var p0_spawn := frog.position
	_check(main._current_id == "p0" and frog.alive, "empieza en P0 y el sapo aparece en su S (%.1f,%.1f)" % [p0_spawn.x, p0_spawn.y])
	_check(not GameState.has_axe, "el inventario empieza sin hacha")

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
	frog._idle_bob_clock = 0.0
	frog._idle_blink_clock = 0.0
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
	frog._attack()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(GameState.last_played_sfx == "hit", "golpear un helecho suena con hit")
	var others_intact := other_ferns.size() > 0
	for fern in other_ferns:
		if not is_instance_valid(fern) or fern.health != 2:
			others_intact = false
	var shake_cam := get_tree().get_first_node_in_group("screen_shake") as Camera2D
	_check(shake_cam != null and shake_cam._strength > 0.0, "el hachazo a un helecho sacude la cámara")
	if shake_cam != null:
		shake_cam._strength = 0.0
		shake_cam.shake(3.75)
		_check(absf(shake_cam._strength - 3.75) < 0.01, "la fuerza de sacudida no se recorta por debajo de 3.75 (%.2f)" % shake_cam._strength)
		shake_cam._strength = 0.0
	_check(target_fern != null and is_instance_valid(target_fern) and target_fern.health == 1 and get_tree().get_nodes_in_group("ferns").size() == ferns_before and others_intact, "el primer hachazo debilita sólo el helecho golpeado, sin eliminar ni tocar a los demás")
	frog._attack()
	await get_tree().physics_frame
	await get_tree().physics_frame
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
		generous_bat.set_physics_process(false)
		await get_tree().physics_frame
		GameState.has_axe = true
		frog3.facing = 1
		frog3._attack()
		await get_tree().process_frame
		_check(not is_instance_valid(generous_bat), "el hachazo mata a un murciélago fuera del tile estricto pero dentro del alcance generoso")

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
	frog6.position = Vector2(300.0, 24.0)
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
	_check(main._current_id == "p4" and frog6.position.x < 330.0 and get_tree().get_nodes_in_group("locks").size() == 2, "la cerradura de P4 no se puede saltar (x=%.1f)" % frog6.position.x)
	# La cerradura de P4 se abre con la llave (acercándose desde fuera del área).
	GameState.has_key = true
	# Salir del área de la cerradura antes de volver a entrar con la llave.
	frog6.position = Vector2(270.0, 24.0)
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
	_check(GameState.is_lock_open("p4", Vector2i(14, 0)) and GameState.is_lock_open("p4", Vector2i(14, 1)), "la cerradura apilada queda marcada como abierta")

	# Reset de sala: se vuelve al estado al entrar en P4 (con la llave que se
	# traía y la cerradura cerrada de nuevo), no a "sin llave y cancelada".
	await main._reset_room()
	frog6 = _current_frog()
	_check(main._current_id == "p4" and GameState.has_key and get_tree().get_nodes_in_group("locks").size() == 2, "resetear P4 devuelve la llave de la entrada y cierra la cerradura")
	if frog6 != null:
		frog6.position = Vector2(270.0, 24.0)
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

	# P7 derecha (filas 6-7) -> FIN de la demo.
	frog9.position = Vector2(360.0, 168.0)
	frog9.velocity = Vector2.ZERO
	await _wait(0.9)
	_check(main._waiting_end, "la salida de P7 termina la demo")
	_check(main.get_node("End").visible and not main.get_node("HUD").visible, "se muestra el final con el HUD oculto")

	await _wait(0.5)
	await main._restart_game()
	_check(main._waiting_title and main.get_node("Title").visible, "desde el final se vuelve al título")

	# Muerte: sube con cara de sorpresa, cae, fundido y reinicio del nivel.
	await main._start_game()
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

	# Atajo Q: termina la demo y muestra la pantalla de FIN.
	await get_tree().process_frame
	Input.action_press("debug_finish_game")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("debug_finish_game")
	await _wait(0.9)
	_check(main._waiting_end and main.get_node("End").visible and not main.get_node("HUD").visible, "la tecla Q termina la demo y muestra FIN")
	_check(InputMap.has_action("debug_finish_game") and InputMap.action_get_events("debug_finish_game")[0].physical_keycode == KEY_Q, "la tecla Q está asignada a terminar la partida")

	_finish()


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
