extends Node

func _ready() -> void:
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().create_timer(0.5).timeout
	await main._start_game()
	await get_tree().create_timer(0.8).timeout
	var frog: CharacterBody2D = get_tree().get_first_node_in_group("player")
	frog.position = Vector2(360.0, 168.0); frog.velocity = Vector2.ZERO
	await get_tree().create_timer(0.9).timeout
	frog = get_tree().get_first_node_in_group("player")
	frog.position = Vector2(-1.0, 168.0); frog.velocity = Vector2.ZERO
	for i in range(120):
		await get_tree().physics_frame
		if i >= 24 and i <= 34:
			var info := []
			for r in get_tree().get_nodes_in_group("rocks"):
				if r.position.x < 130.0 and r.position.y > 100.0:
					var q := PhysicsShapeQueryParameters2D.new()
					var shape := RectangleShape2D.new(); shape.size = Vector2(22.0, 1.0)
					q.shape = shape
					q.transform = Transform2D(0.0, r.global_position + Vector2(12.0, 25.0))
					q.collide_with_bodies = true; q.collide_with_areas = false; q.collision_mask = 3
					q.exclude = [r.get_rid()]
					var hits := r.get_world_2d().direct_space_state.intersect_shape(q, 8)
					var hitids := hits.map(func(h): return [h.collider.name, h.collider.collision_layer, h.collider.get_parent().name])
					info.append([r.position, r.collision_layer, r.process_mode, r._has_support(), hitids])
			print(i, " id=", main._current_id, " busy=", main._busy, " ", info)
	get_tree().quit()
