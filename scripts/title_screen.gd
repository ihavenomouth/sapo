extends Control
## Pantalla de título: fondo de mazmorra, rótulo SAPO y controles básicos.

const W := 384.0
const H := 216.0
const PixelFont := preload("res://scripts/pixel_font.gd")
const FrogArt := preload("res://scripts/frog_art.gd")
const CONTROLS := [
	["CURSORES", "MOVER"],
	["Z", "SALTAR"],
	["X", "HACHAZO"],
	["S", "ACTIVAR O SILENCIAR SONIDO"],
]

# Sapo de la portada: salta cada 5 s y, tras 25 s sin empezar, se va por la izquierda.
const FROG_X := 312.0
const FROG_GROUND_Y := 168.0
const FROG_JUMP_INTERVAL := 5.0
const FROG_JUMP_DURATION := 0.65
const FROG_JUMP_HEIGHT := 44.0
const FROG_LEAVE_DELAY := 25.0
const FROG_LEAVE_SPEED := 110.0
const FROG_WALK_BOB_SPEED := 12.0
const FROG_WALK_BOB_HEIGHT := 5.0

var _time: float = 0.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	visibility_changed.connect(_on_visibility_changed)
	queue_redraw()


func _on_visibility_changed() -> void:
	if visible:
		_time = 0.0
		queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	_draw_background()
	_draw_frog()

	var title_scale := 8.0
	var title_spacing := 10.0
	var title_w := PixelFont.word_width("SAPO", title_scale, title_spacing)
	var title_x := (W - title_w) * 0.5
	PixelFont.draw_word(self, "SAPO", Vector2(title_x, 30.0), title_scale, Color("#f2c94c"), Color("#6b5720"), title_spacing)

	# Subrayado verde.
	draw_rect(Rect2(title_x, 30.0 + 7.0 * title_scale + 9.0, title_w, 2.0), Color("#54b95a"))

	# Controles.
	var y := 118.0
	for row in CONTROLS:
		var key: String = row[0]
		var action: String = row[1]
		var key_w := _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var action_w := _font.get_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var gap := 12.0
		var total := key_w + gap + action_w
		var x := (W - total) * 0.5
		draw_string(_font, Vector2(x, y), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f2c94c"))
		draw_string(_font, Vector2(x + key_w + gap, y), action, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#dfe6f2"))
		y += 18.0

	# Aviso intermitente.
	if fmod(_time, 1.0) < 0.65:
		draw_string(_font, Vector2(0.0, 188.0), "PULSA Z O X PARA EMPEZAR", HORIZONTAL_ALIGNMENT_CENTER, W, 10, Color("#8fd36a"))


func _draw_frog() -> void:
	var x := FROG_X
	var y := FROG_GROUND_Y
	var facing := 1
	var shadow_alpha := 0.30

	if _time >= FROG_LEAVE_DELAY:
		# Se marcha corriendo hacia la izquierda con pequeños saltitos.
		var leaving := _time - FROG_LEAVE_DELAY
		x -= leaving * FROG_LEAVE_SPEED
		facing = -1
		y -= absf(sin(leaving * FROG_WALK_BOB_SPEED)) * FROG_WALK_BOB_HEIGHT
	else:
		# Salto parabólico dentro de cada intervalo.
		var phase := fmod(_time, FROG_JUMP_INTERVAL)
		if phase < FROG_JUMP_DURATION:
			var p := phase / FROG_JUMP_DURATION
			var height := 4.0 * FROG_JUMP_HEIGHT * p * (1.0 - p)
			y -= height
			shadow_alpha *= 1.0 - 0.5 * (height / FROG_JUMP_HEIGHT)

	if x < -24.0:
		return

	# Sombra en el suelo.
	draw_rect(Rect2(x + 6.0, 192.0, 12.0, 2.0), Color(0.0, 0.0, 0.0, shadow_alpha))
	draw_set_transform(Vector2(x, y), 0.0, Vector2.ONE)
	FrogArt.draw_frog(self, facing)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_background() -> void:
	# Degradado en bandas.
	var bands := 12
	for i in range(bands):
		var t := float(i) / float(bands - 1)
		var color := Color("#141a2e").lerp(Color("#070810"), t)
		draw_rect(Rect2(0.0, i * H / bands, W, H / bands + 1.0), color)

	# Líneas de exploración tipo Game Boy.
	for y in range(0, int(H), 4):
		draw_rect(Rect2(0.0, float(y), W, 1.0), Color(0.0, 0.0, 0.0, 0.10))

	# Suelo de bloques al pie de la pantalla.
	for c in range(16):
		var pos := Vector2(c * 24.0, 192.0)
		draw_rect(Rect2(pos, Vector2(24.0, 24.0)), Color("#1a2136"))
		draw_rect(Rect2(pos, Vector2(24.0, 3.0)), Color("#2a3552"))
		draw_rect(Rect2(pos + Vector2(0.0, 21.0), Vector2(24.0, 3.0)), Color("#0f1422"))
