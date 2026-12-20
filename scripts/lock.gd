extends Node2D
## Cancelín andaluz: reja de hierro que bloquea el paso hasta tocarla con la
## llave. El área que la abre es sólo el propio tile (con 1 px de margen a cada
## lado), no un pasillo entero: hay que llegar hasta la reja para abrirla.
## Si ocupa la fila superior del mapa, su colisión se prolonga hacia
## arriba para que el sapo no pueda saltarla por encima de la pantalla.
## Dibujo muy simple, a bloques gordos, como el resto de la mazmorra.

const TILE := 24.0

const IRON := Color("#2b3247")
const IRON_LIGHT := Color("#4a5470")
const GOLD := Color("#f2c94c")
const GOLD_DARK := Color("#9a7a22")
const SHADOW := Color("#12151f")

## Vecinos verticales de la reja en el mapa (para dibujar el cancelín entero).
var has_above: bool = false
var has_below: bool = false
## Si ocupa la fila 0, sella también el espacio por encima de la pantalla.
var seal_top: bool = false
## Pantalla a la que pertenece (para guardar la cancela abierta en GameState).
var level_id: String = ""


func _ready() -> void:
	add_to_group("locks")
	$Area.body_entered.connect(_on_body_entered)
	if seal_top:
		var collision := $Body/CollisionShape2D as CollisionShape2D
		var box := RectangleShape2D.new()
		box.size = Vector2(24.0, 264.0)
		collision.shape = box
		collision.position = Vector2(12.0, -108.0)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and GameState.has_key:
		GameState.use_key()
		_open()


func _open() -> void:
	# Al abrir un tile de la reja se abre también el cancelín apilado entero.
	var to_open: Array = [self]
	var i := 0
	while i < to_open.size():
		var current: Node2D = to_open[i]
		i += 1
		for other in get_tree().get_nodes_in_group("locks"):
			if other in to_open:
				continue
			if absf(other.position.x - current.position.x) < 1.0 and absf(other.position.y - current.position.y) <= TILE + 0.5:
				to_open.append(other)
	for node in to_open:
		if is_instance_valid(node):
			# La cancela abierta persiste al salir y volver a entrar en la sala;
			# se marca cada celda de la reja apilada para no recrearla después.
			if node.level_id != "":
				var cell := Vector2i(int(round(node.position.x / TILE)), int(round(node.position.y / TILE)))
				GameState.mark_lock_open(node.level_id, cell)
			node.queue_free()


func _draw() -> void:
	# Postes laterales y dos barrotes gruesos.
	draw_rect(Rect2(0.0, 0.0, 4.0, TILE), IRON)
	draw_rect(Rect2(20.0, 0.0, 4.0, TILE), IRON)
	draw_rect(Rect2(7.0, 0.0, 4.0, TILE), IRON)
	draw_rect(Rect2(13.0, 0.0, 4.0, TILE), IRON)

	# Un único travesaño claro.
	draw_rect(Rect2(0.0, 10.0, TILE, 3.0), IRON_LIGHT)

	if not has_above:
		# Remate superior: banda dorada de dos tonos.
		draw_rect(Rect2(0.0, 0.0, TILE, 4.0), GOLD_DARK)
		draw_rect(Rect2(0.0, 0.0, TILE, 2.0), GOLD)

	if not has_below:
		# Escudo de cerradura sencillo con ojo oscuro.
		draw_rect(Rect2(8.0, 11.0, 8.0, 11.0), GOLD)
		draw_rect(Rect2(10.0, 10.0, 4.0, 1.0), GOLD)
		draw_rect(Rect2(11.0, 14.0, 2.0, 2.0), SHADOW)
		draw_rect(Rect2(11.0, 16.0, 2.0, 3.0), SHADOW)
		# Zócalo inferior.
		draw_rect(Rect2(0.0, 21.0, TILE, 3.0), SHADOW)
