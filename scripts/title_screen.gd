extends Control
## Pantalla de título: rincón de mazmorra con antorchas, polvo flotante, el
## sapo saltarín, el rótulo SAPO y los controles básicos.

const W := 384.0
const H := 216.0
const PixelFont := preload("res://scripts/pixel_font.gd")
const FrogArt := preload("res://scripts/frog_art.gd")
## Tipografía pixelada para los textos de controles y avisos (no para el
## rótulo SAPO, que mantiene su fuente de bloques propia). El recurso se
## importa sin antialias ni subpíxel para que los píxeles queden nítidos.
const PixelifyFont := preload("res://assets/font/PixelifySans-Regular.ttf")
const TEXT_SIZE := 12
const NOTICE_SIZE := 12
const TAGLINE_SIZE := 11
const TAGLINE := "ESCAPE DE LA MAZMORRA"
const CONTROLS := [
	["CURSORES", "MOVER"],
	["Z", "SALTAR"],
	["X", "HACHAZO"],
	["S", "ACTIVAR O SILENCIAR SONIDO"],
]
# El rótulo SAPO sube y baja unos píxeles en bucle para dar vida al título.
const LOGO_BOB_AMPLITUDE := 4.0
const LOGO_BOB_SPEED := 2.2
const GLOW_PULSE_SPEED := 1.8
const ROWS_TOP_Y := 125.0
const ROW_SPACING := 19.0
const KEYCAP_HEIGHT := 16.0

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

const COL_WALL := Color("#161d30")
const COL_WALL_LIGHT := Color("#222c45")
const COL_WALL_DARK := Color("#0b1020")
const COL_BEAM := Color("#1c2540")
const COL_BEAM_LIGHT := Color("#2d3a5c")
const COL_FLOOR := Color("#1a2238")
const COL_FLOOR_LIGHT := Color("#2c3855")
const COL_FLOOR_DARK := Color("#0f1424")
const COL_MOSS := Color("#3f7f4b")
const COL_MOSS_LIGHT := Color("#65a862")
const COL_GOLD := Color("#ffe6a0")
const COL_TEXT := Color("#e7edf8")
const COL_SHADOW := Color(0.01, 0.015, 0.03, 0.85)

var _time: float = 0.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = PixelifyFont
	visibility_changed.connect(_on_visibility_changed)
	queue_redraw()


func _on_visibility_changed() -> void:
	if visible:
		_time = 0.0
		queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Desplazamiento vertical del rótulo SAPO en píxeles enteros (-4 a 4).
func logo_offset() -> float:
	return roundf(sin(_time * LOGO_BOB_SPEED) * LOGO_BOB_AMPLITUDE)


## Pulso cálido del resplandor tras el rótulo (0.0 a 1.0).
func glow_pulse() -> float:
	return 0.5 + 0.5 * sin(_time * GLOW_PULSE_SPEED)


## Flicker de una antorcha: 0.0 (tenue) a 1.0 (brillante).
func torch_flicker(phase: float) -> float:
	var value := 0.55 + 0.25 * sin(_time * 11.0 + phase) + 0.12 * sin(_time * 17.3 + phase * 2.1)
	return clampf(value, 0.25, 1.0)


func _draw() -> void:
	_draw_background()
	_draw_pillars_and_beam()
	_draw_torches()
	_draw_floor()
	_draw_particles()
	_draw_frog()
	_draw_logo()
	_draw_controls()
	_draw_notice()


func _draw_text(text: String, pos: Vector2, align: int, width: float, size: int, color: Color, shadow: Color = COL_SHADOW) -> void:
	draw_string(_font, pos + Vector2(1.0, 1.0), text, align, width, size, shadow)
	draw_string(_font, pos, text, align, width, size, color)


func _draw_background() -> void:
	# Degradado en bandas.
	var bands := 14
	for i in range(bands):
		var t := float(i) / float(bands - 1)
		var color := Color("#17223c").lerp(Color("#060810"), t)
		draw_rect(Rect2(0.0, i * H / bands, W, H / bands + 1.0), color)

	# Resplandor cálido detrás del rótulo.
	var glow_alpha := 0.012 + 0.018 * glow_pulse()
	for i in range(6, 0, -1):
		draw_circle(Vector2(W * 0.5, 78.0), 34.0 + float(i) * 17.0, Color(1.0, 0.78, 0.34, glow_alpha))

	# Arcos lejanos de la mazmorra, muy tenues para dar profundidad.
	for i in range(3):
		var cx := 96.0 + float(i) * 96.0
		_draw_arch(cx, 34.0, 58.0, 158.0, Color(0.10, 0.14, 0.24, 0.42))
		_draw_arch(cx, 44.0, 40.0, 148.0, Color(0.035, 0.05, 0.09, 0.55))

	# Haces de luz diagonales desde la claraboya superior izquierda.
	var ray_color := Color(1.0, 0.93, 0.72, 0.022 + 0.008 * glow_pulse())
	_draw_light_ray(Vector2(58.0, 0.0), Vector2(112.0, 0.0), Vector2(214.0, 192.0), Vector2(142.0, 192.0), ray_color)
	_draw_light_ray(Vector2(128.0, 0.0), Vector2(156.0, 0.0), Vector2(268.0, 192.0), Vector2(230.0, 192.0), ray_color * Color(1.0, 1.0, 1.0, 0.7))

	# Líneas de exploración tipo Game Boy.
	for y in range(0, int(H), 4):
		draw_rect(Rect2(0.0, float(y), W, 1.0), Color(0.0, 0.0, 0.0, 0.09))


func _draw_arch(cx: float, top: float, width: float, bottom: float, color: Color) -> void:
	# Arco escalonado en bloques de 4 px (aspecto pixel-art).
	var half := width * 0.5
	var steps := 5
	for i in range(steps):
		var inset := float(i * i) * 1.5
		draw_rect(Rect2(cx - half + inset, top + float(i) * 4.0, width - inset * 2.0, 4.5), color)
	draw_rect(Rect2(cx - half, top + float(steps) * 4.0, width, bottom - top - float(steps) * 4.0), color)


func _draw_light_ray(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c, d]), color)


func _draw_pillars_and_beam() -> void:
	# Viga superior de piedra.
	draw_rect(Rect2(0.0, 0.0, W, 12.0), COL_BEAM)
	draw_rect(Rect2(0.0, 10.0, W, 2.0), COL_WALL_DARK)
	for x in range(0, 384, 24):
		draw_rect(Rect2(float(x), 0.0, 1.0, 10.0), Color("#101728"))
		if (x / 24) % 2 == 0:
			draw_rect(Rect2(float(x) + 2.0, 2.0, 12.0, 1.0), COL_BEAM_LIGHT)

	# Pilares laterales con bloques alternos.
	_draw_pillar(0.0)
	_draw_pillar(W - 30.0)

	# Telarañas pixeladas en las esquinas superiores.
	_draw_corner_web(Vector2(30.0, 12.0), 1.0, 1.0, 11.0)
	_draw_corner_web(Vector2(W - 30.0, 12.0), -1.0, 1.0, 11.0)


func _draw_pillar(x: float) -> void:
	var width := 30.0
	# Capitel y basa.
	draw_rect(Rect2(x - (2.0 if x <= 0.0 else 0.0), 12.0, width + 2.0, 8.0), COL_WALL_LIGHT)
	draw_rect(Rect2(x - (2.0 if x <= 0.0 else 0.0), 18.0, width + 2.0, 2.0), COL_WALL_DARK)
	draw_rect(Rect2(x, 176.0, width, 6.0), COL_WALL_LIGHT)
	draw_rect(Rect2(x, 182.0, width, 10.0), COL_WALL_DARK)
	# Fuste.
	draw_rect(Rect2(x, 20.0, width, 156.0), COL_WALL)
	for row in range(20, 176, 12):
		var odd := ((row - 20) / 12) % 2 == 1
		var seam_x := x + (15.0 if odd else 7.0)
		draw_rect(Rect2(x, float(row), width, 1.0), COL_WALL_DARK)
		draw_rect(Rect2(seam_x, float(row), 1.0, 12.0), COL_WALL_DARK)
		if not odd:
			draw_rect(Rect2(x + 2.0, float(row) + 2.0, 4.0, 1.0), COL_WALL_LIGHT)
	# Sombra interior junto al muro.
	if x <= 0.0:
		draw_rect(Rect2(28.0, 20.0, 2.0, 156.0), COL_WALL_DARK)
	else:
		draw_rect(Rect2(x, 20.0, 2.0, 156.0), COL_WALL_DARK)


func _draw_corner_web(anchor: Vector2, sx: float, sy: float, size: float) -> void:
	var color := Color(0.72, 0.80, 0.94, 0.30)
	var rays := [Vector2(1.0, 0.16), Vector2(0.62, 0.62), Vector2(0.16, 1.0)]
	var ends: Array = []
	for ray_value in rays:
		var ray: Vector2 = ray_value
		var end := anchor + Vector2(ray.x * sx, ray.y * sy) * size
		ends.append(end)
		_draw_pixel_line(anchor, end, color)
	for factor in [0.55, 0.86]:
		for i in range(ends.size() - 1):
			var ray_a: Vector2 = rays[i]
			var ray_b: Vector2 = rays[i + 1]
			var r1 := size * float(factor)
			var p1 := anchor + Vector2(ray_a.x * sx, ray_a.y * sy) * r1
			var p2 := anchor + Vector2(ray_b.x * sx, ray_b.y * sy) * r1
			var mid := (p1 + p2) * 0.5
			mid = mid.lerp(anchor, 0.14)
			_draw_pixel_line(p1, mid, color)
			_draw_pixel_line(mid, p2, color)


func _draw_pixel_line(from: Vector2, to: Vector2, color: Color) -> void:
	var delta := to - from
	var steps := maxi(1, int(ceil(maxf(absf(delta.x), absf(delta.y)))))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var p := from + delta * t
		draw_rect(Rect2(roundf(p.x), roundf(p.y), 1.0, 1.0), color)


func _draw_torches() -> void:
	_draw_torch(Vector2(15.0, 92.0), 0.0)
	_draw_torch(Vector2(W - 15.0, 92.0), 2.3)


func _draw_torch(pos: Vector2, phase: float) -> void:
	var flicker := torch_flicker(phase)
	# Resplandor cálido sobre el muro.
	for i in range(3, 0, -1):
		draw_circle(pos + Vector2(0.0, -6.0), 14.0 + float(i) * 9.0, Color(1.0, 0.62, 0.24, 0.018 * flicker))
	# Soporte de hierro.
	draw_rect(Rect2(pos.x - 4.0, pos.y + 2.0, 8.0, 2.0), Color("#0c1020"))
	draw_rect(Rect2(pos.x - 2.0, pos.y + 4.0, 4.0, 6.0), Color("#1b2338"))
	draw_rect(Rect2(pos.x - 5.0, pos.y, 10.0, 2.0), Color("#2a3550"))
	# Llama en bloques de 2 px con parpadeo.
	var top := pos.y - 5.0 - roundf(flicker * 3.0)
	draw_rect(Rect2(pos.x - 3.0, top + 3.0, 6.0, 5.0), Color("#e8641e"))
	draw_rect(Rect2(pos.x - 2.0, top + 1.0, 4.0, 7.0), Color("#ff9d3a"))
	draw_rect(Rect2(pos.x - 1.0, top, 2.0, 5.0), Color("#ffd166"))
	draw_rect(Rect2(pos.x - 1.0, top + 3.0, 2.0, 3.0), Color("#fff3c4"))
	# Chispa que sube de vez en cuando.
	var spark := fmod(_time * 0.7 + phase, 1.6)
	if spark < 0.7:
		var sy := pos.y - 9.0 - spark * 14.0
		var sx := pos.x + sin(spark * 9.0 + phase) * 3.0
		draw_rect(Rect2(roundf(sx), roundf(sy), 1.0, 1.0), Color(1.0, 0.78, 0.35, 1.0 - spark / 0.7))


func _draw_floor() -> void:
	# Suelo de bloques al pie de la pantalla.
	for c in range(16):
		var x := float(c) * 24.0
		draw_rect(Rect2(x, 192.0, 24.0, 24.0), COL_FLOOR if c % 2 == 0 else Color("#171f33"))
		draw_rect(Rect2(x, 192.0, 24.0, 3.0), COL_FLOOR_LIGHT)
		draw_rect(Rect2(x, 210.0, 24.0, 6.0), COL_FLOOR_DARK)
		draw_rect(Rect2(x + 1.0, 195.0, 1.0, 15.0), Color("#0d1220"))
		draw_rect(Rect2(x + 12.0, 198.0, 1.0, 12.0), Color("#131a2b"))
	# Musgo y hierbecillas en algunos bordes.
	for patch in [[38.0, 22.0], [278.0, 30.0], [340.0, 18.0]]:
		var px: float = float(patch[0])
		var pw: float = float(patch[1])
		draw_rect(Rect2(px, 191.0, pw, 2.0), COL_MOSS)
		draw_rect(Rect2(px + 3.0, 192.0, pw * 0.45, 1.0), COL_MOSS_LIGHT)
	for tuft_x in [44.0, 61.0, 286.0, 300.0, 346.0]:
		draw_rect(Rect2(tuft_x, 188.0, 1.0, 3.0), COL_MOSS_LIGHT)
		draw_rect(Rect2(tuft_x + 2.0, 189.0, 1.0, 2.0), COL_MOSS)
		draw_rect(Rect2(tuft_x - 2.0, 190.0, 1.0, 2.0), COL_MOSS)


func _draw_particles() -> void:
	# Polvo flotante y un par de luciérnagas verdes.
	for i in range(18):
		var seed_x := fmod(float(i) * 79.0 + 23.0, W)
		var seed_y := fmod(float(i) * 47.0 + 19.0, 176.0)
		var x := seed_x + sin(_time * (0.35 + float(i % 3) * 0.12) + float(i)) * 7.0
		var y := 14.0 + fmod(seed_y - _time * (2.0 + float(i % 4) * 0.7) + 1600.0, 176.0)
		var twinkle := 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * (1.1 + float(i % 5) * 0.25) + float(i) * 1.3))
		var alpha := (0.34 if i % 3 == 0 else 0.20) * twinkle
		var size := 2.0 if i % 4 == 0 else 1.0
		draw_rect(Rect2(roundf(x), roundf(y), size, size), Color(0.82, 0.90, 1.0, alpha))
	for j in range(2):
		var cx := 92.0 + float(j) * 198.0 + sin(_time * 0.55 + float(j) * 2.0) * 16.0
		var cy := 132.0 + float(j) * 14.0 + sin(_time * 0.83 + float(j)) * 9.0
		var pulse := 0.55 + 0.45 * sin(_time * 2.6 + float(j) * 1.7)
		draw_rect(Rect2(roundf(cx) - 2.0, roundf(cy) - 2.0, 5.0, 5.0), Color(0.62, 0.95, 0.48, 0.10 * pulse))
		draw_rect(Rect2(roundf(cx), roundf(cy), 2.0, 2.0), Color(0.80, 1.0, 0.62, 0.75 * pulse))


func _draw_logo() -> void:
	var title_scale := 8.0
	var title_spacing := 10.0
	var title_w := PixelFont.word_width("SAPO", title_scale, title_spacing)
	var title_x := (W - title_w) * 0.5
	var title_y := 30.0 + logo_offset()
	PixelFont.draw_word(self, "SAPO", Vector2(title_x, title_y), title_scale, Color("#f2c94c"), Color("#6b5720"), title_spacing)

	# Destellos pixelados a los lados del rótulo.
	for spark in [[title_x - 14.0, title_y + 12.0, 0.0], [title_x + title_w + 12.0, title_y + 34.0, 1.7]]:
		var sx: float = float(spark[0])
		var sy: float = float(spark[1])
		var pulse := 0.5 + 0.5 * sin(_time * 2.4 + float(spark[2]))
		if pulse > 0.35:
			var size := 4.0 if pulse > 0.7 else 2.0
			var color := Color(1.0, 0.94, 0.68, 0.55 + 0.4 * pulse)
			draw_rect(Rect2(sx - size * 0.5, sy, size, 1.0), color)
			draw_rect(Rect2(sx, sy - size * 0.5, 1.0, size), color)

	# Subrayado verde fijo bajo el rótulo, con remates.
	var under_y := 30.0 + 7.0 * title_scale + 9.0
	draw_rect(Rect2(title_x, under_y, title_w, 2.0), Color("#54b95a"))
	draw_rect(Rect2(title_x, under_y, 3.0, 4.0), Color("#3f9648"))
	draw_rect(Rect2(title_x + title_w - 3.0, under_y, 3.0, 4.0), Color("#3f9648"))
	draw_rect(Rect2(W * 0.5 - 2.0, under_y + 2.0, 4.0, 2.0), Color("#f2c94c"))

	# Lema bajo el subrayado.
	_draw_text(TAGLINE, Vector2(0.0, 112.0), HORIZONTAL_ALIGNMENT_CENTER, W, TAGLINE_SIZE, Color("#9fb3d1"))


func _draw_panel(rect: Rect2, fill: Color, border: Color, light: Color = Color.TRANSPARENT) -> void:
	# Panel con esquinas pixeladas (sin curvas).
	draw_rect(Rect2(rect.position + Vector2(1.0, 0.0), Vector2(rect.size.x - 2.0, rect.size.y)), border)
	draw_rect(Rect2(rect.position + Vector2(0.0, 1.0), Vector2(rect.size.x, rect.size.y - 2.0)), border)
	draw_rect(Rect2(rect.position + Vector2(2.0, 2.0), Vector2(rect.size.x - 4.0, rect.size.y - 4.0)), fill)
	if light.a > 0.0:
		draw_rect(Rect2(rect.position + Vector2(3.0, 2.0), Vector2(rect.size.x - 6.0, 1.0)), light)


func _draw_controls() -> void:
	if _font == null:
		return
	# Columna de teclas con ancho común para que las acciones queden alineadas.
	var key_col_w := 0.0
	var action_col_w := 0.0
	for row in CONTROLS:
		key_col_w = maxf(key_col_w, _font.get_string_size(String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x)
		action_col_w = maxf(action_col_w, _font.get_string_size(String(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x)
	key_col_w += 16.0
	var gap := 12.0
	var total := key_col_w + gap + action_col_w
	var x0 := (W - total) * 0.5

	for i in range(CONTROLS.size()):
		var key: String = CONTROLS[i][0]
		var action: String = CONTROLS[i][1]
		var center_y := ROWS_TOP_Y + float(i) * ROW_SPACING
		var rect := Rect2(x0, center_y - KEYCAP_HEIGHT * 0.5, key_col_w, KEYCAP_HEIGHT)
		# Sombra y tecla.
		draw_rect(Rect2(rect.position + Vector2(1.0, 2.0), rect.size), Color(0.0, 0.0, 0.0, 0.45))
		_draw_panel(rect, Color("#131a2b"), Color("#d9aa4a"), Color("#3b4a6b"))
		var key_w := _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x
		var key_pos := Vector2(x0 + (key_col_w - key_w) * 0.5, center_y + 4.0)
		_draw_text(key, key_pos, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, COL_GOLD)
		var action_pos := Vector2(x0 + key_col_w + gap, center_y + 4.0)
		_draw_text(action, action_pos, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, COL_TEXT)


func _draw_notice() -> void:
	if _font == null:
		return
	var text := "PULSA Z O X PARA EMPEZAR"
	var text_w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTICE_SIZE).x
	var plaque := Rect2((W - text_w - 38.0) * 0.5, 190.0, text_w + 38.0, 20.0)
	_draw_panel(plaque, Color(0.045, 0.065, 0.11, 0.94), Color("#3f8f4f"), Color("#274d33"))
	# Latido suave en lugar de ocultarse: el aviso siempre se lee.
	var pulse := 0.5 + 0.5 * sin(_time * 3.4)
	var text_color := Color(0.61, 0.88, 0.48, 0.72 + 0.28 * pulse)
	_draw_text(text, Vector2(0.0, 204.0), HORIZONTAL_ALIGNMENT_CENTER, W, NOTICE_SIZE, text_color)
	# Pequeños chevrones a los lados, que avanzan con el latido.
	var chev_color := text_color
	var left_x := plaque.position.x + 7.0 + roundf(pulse * 1.5)
	var right_x := plaque.position.x + plaque.size.x - 9.0 - roundf(pulse * 1.5)
	draw_rect(Rect2(left_x, 198.0, 4.0, 1.0), chev_color)
	draw_rect(Rect2(left_x + 1.0, 199.0, 3.0, 1.0), chev_color)
	draw_rect(Rect2(left_x, 200.0, 4.0, 1.0), chev_color)
	draw_rect(Rect2(right_x, 198.0, 4.0, 1.0), chev_color)
	draw_rect(Rect2(right_x, 199.0, 3.0, 1.0), chev_color)
	draw_rect(Rect2(right_x, 200.0, 4.0, 1.0), chev_color)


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
