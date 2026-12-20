extends Control
## Pantalla final: rótulo FIN, inventario conseguido y aviso para volver al título.

const W := 384.0
const H := 216.0
const FRAME := Vector2(26.0, 26.0)
const PixelFont := preload("res://scripts/pixel_font.gd")
const Icons := preload("res://scripts/icons.gd")
## Tipografía pixelada para el subtítulo y el aviso de la pantalla final.
const PixelifyFont := preload("res://assets/font/PixelifySans-Regular.ttf")
const SUBTITLE_SIZE := 14
const NOTICE_SIZE := 12
const DEATH_TEXT_Y := 188.0
# El rótulo FIN sube y baja unos píxeles y el resplandor cálido pulsa.
const LOGO_BOB_AMPLITUDE := 4.0
const LOGO_BOB_SPEED := 2.4
const GLOW_PULSE_SPEED := 2.0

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


## Desplazamiento vertical del rótulo FIN en píxeles enteros (-4 a 4).
func logo_offset() -> float:
	return roundf(sin(_time * LOGO_BOB_SPEED) * LOGO_BOB_AMPLITUDE)


## Pulso del resplandor cálido: 0.0 (mínimo) a 1.0 (máximo).
func glow_pulse() -> float:
	return 0.5 + 0.5 * sin(_time * GLOW_PULSE_SPEED)


func _draw() -> void:
	_draw_background()

	var scale := 9.0
	var spacing := 12.0
	var word_w := PixelFont.word_width("FIN", scale, spacing)
	var x := (W - word_w) * 0.5
	var logo_y := 32.0 + logo_offset()
	PixelFont.draw_word(self, "FIN", Vector2(x, logo_y), scale, Color("#f2c94c"), Color("#6b5720"), spacing)

	draw_string(_font, Vector2(0.0, 131.0), "HAS ESCAPADO DE LA MAZMORRA", HORIZONTAL_ALIGNMENT_CENTER, W, SUBTITLE_SIZE, Color("#dfe6f2"))

	# Marcos del inventario, como recuerdo de lo conseguido.
	var total := FRAME.x * 2.0 + 8.0
	var frames_x := (W - total) * 0.5
	_draw_frame(Vector2(frames_x, 144.0), GameState.has_axe, "axe")
	_draw_frame(Vector2(frames_x + FRAME.x + 8.0, 144.0), GameState.has_key, "key")

	draw_string(_font, Vector2(0.0, DEATH_TEXT_Y), stats_text(), HORIZONTAL_ALIGNMENT_CENTER, W, NOTICE_SIZE, Color("#c7d2e4"))

	if fmod(_time, 1.0) < 0.65:
		draw_string(_font, Vector2(0.0, 202.0), "PULSA X PARA VOLVER AL TÍTULO", HORIZONTAL_ALIGNMENT_CENTER, W, NOTICE_SIZE, Color("#8fd36a"))


## Texto del contador de muertes que se muestra en la pantalla final.
static func death_text_for(count: int) -> String:
	return "MUERTES: %d" % maxi(0, count)


func death_text() -> String:
	return death_text_for(GameState.deaths)


## Texto del tiempo total de partida en formato mm:ss (minutos totales).
static func time_text_for(seconds: float) -> String:
	var total := maxi(0, int(floor(seconds)))
	return "TIEMPO: %02d:%02d" % [total / 60, total % 60]


func time_text() -> String:
	return time_text_for(GameState.run_time_seconds)


## Línea de estadísticas bajo el inventario: tiempo total y muertes.
static func stats_text_for(seconds: float, count: int) -> String:
	return "%s    %s" % [time_text_for(seconds), death_text_for(count)]


func stats_text() -> String:
	return stats_text_for(GameState.run_time_seconds, GameState.deaths)


func _draw_background() -> void:
	var bands := 14
	for i in range(bands):
		var t := float(i) / float(bands - 1)
		var color := Color("#122236").lerp(Color("#05070c"), t)
		draw_rect(Rect2(0.0, i * H / bands, W, H / bands + 1.0), color)

	# Resplandor cálido tras el rótulo, con pulso suave.
	var glow_alpha := 0.008 + 0.014 * glow_pulse()
	for i in range(7, 0, -1):
		draw_circle(Vector2(W * 0.5, 86.0), 34.0 + i * 16.0, Color(1.0, 0.78, 0.30, glow_alpha))

	for y in range(0, int(H), 4):
		draw_rect(Rect2(0.0, float(y), W, 1.0), Color(0.0, 0.0, 0.0, 0.12))


func _draw_frame(pos: Vector2, filled: bool, kind: String) -> void:
	draw_rect(Rect2(pos, FRAME), Color("#f2c94c"))
	draw_rect(Rect2(pos + Vector2(2.0, 2.0), FRAME - Vector2(4.0, 4.0)), Color("#14121a"))
	if not filled:
		return

	var center := pos + FRAME * 0.5
	if kind == "axe":
		draw_rect(Rect2(center + Vector2(-1.0, -5.0), Vector2(3.0, 12.0)), Color("#8b5a2b"))
		draw_rect(Rect2(center + Vector2(-6.0, -7.0), Vector2(12.0, 5.0)), Color("#c4cbd3"))
		draw_rect(Rect2(center + Vector2(-6.0, -2.0), Vector2(3.0, 3.0)), Color("#7f8994"))
	else:
		Icons.draw_key(self, center - Vector2(8.0, 8.0))
