extends RefCounted
## Fuente de píxeles mínima (glifos 5x7) para los rótulos grandes.
## Solo contiene las letras usadas por el título y la pantalla final.

const GLYPHS := {
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"P": ["01110", "10001", "10001", "11110", "10000", "10000", "10000"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
	"F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
	"I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
	"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
}


static func word_width(word: String, scale: float, spacing: float) -> float:
	if word.is_empty():
		return 0.0
	return word.length() * 5.0 * scale + (word.length() - 1) * spacing


static func draw_word(canvas: CanvasItem, word: String, pos: Vector2, scale: float, color: Color, shadow_color: Color, spacing: float = -1.0) -> void:
	if spacing < 0.0:
		spacing = scale
	var offset := maxf(1.0, roundf(scale * 0.3))
	var x := pos.x

	for letter in word:
		var glyph: Array = GLYPHS.get(letter, [])
		if not glyph.is_empty():
			# Sombra desplazada.
			for row in range(7):
				for col in range(5):
					if glyph[row][col] == "1":
						canvas.draw_rect(Rect2(x + col * scale + offset, pos.y + row * scale + offset, scale, scale), shadow_color)
			# Cuerpo de la letra.
			for row in range(7):
				for col in range(5):
					if glyph[row][col] == "1":
						canvas.draw_rect(Rect2(x + col * scale, pos.y + row * scale, scale, scale), color)
		x += 5.0 * scale + spacing
