extends Control
## Pantalla final: rótulo FIN, inventario conseguido y aviso para volver al título.

const W := 384.0
const H := 216.0
const FRAME := Vector2(26.0, 26.0)
const PixelFont := preload("res://scripts/pixel_font.gd")
const Icons := preload("res://scripts/icons.gd")

var _time: float = 0.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	_draw_background()

	var scale := 9.0
	var spacing := 12.0
	var word_w := PixelFont.word_width("FIN", scale, spacing)
	var x := (W - word_w) * 0.5
	PixelFont.draw_word(self, "FIN", Vector2(x, 32.0), scale, Color("#f2c94c"), Color("#6b5720"), spacing)

	draw_string(_font, Vector2(0.0, 132.0), "HAS ESCAPADO DE LA MAZMORRA", HORIZONTAL_ALIGNMENT_CENTER, W, 10, Color("#dfe6f2"))

	# Marcos del inventario, como recuerdo de lo conseguido.
	var total := FRAME.x * 2.0 + 8.0
	var frames_x := (W - total) * 0.5
	_draw_frame(Vector2(frames_x, 144.0), GameState.has_axe, "axe")
	_draw_frame(Vector2(frames_x + FRAME.x + 8.0, 144.0), GameState.has_key, "key")

	if fmod(_time, 1.0) < 0.65:
		draw_string(_font, Vector2(0.0, 202.0), "PULSA X PARA VOLVER AL TÍTULO", HORIZONTAL_ALIGNMENT_CENTER, W, 10, Color("#8fd36a"))


func _draw_background() -> void:
	var bands := 14
	for i in range(bands):
		var t := float(i) / float(bands - 1)
		var color := Color("#122236").lerp(Color("#05070c"), t)
		draw_rect(Rect2(0.0, i * H / bands, W, H / bands + 1.0), color)

	# Resplandor cálido tras el rótulo.
	for i in range(7, 0, -1):
		draw_circle(Vector2(W * 0.5, 86.0), 34.0 + i * 16.0, Color(1.0, 0.78, 0.30, 0.012))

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
