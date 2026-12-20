extends Node2D
## Resplandor aditivo y pulsante para objetos que deben llamar la atención
## (hacha, llave, bolas de fuego y burbujas). Es un nodo hijo que se dibuja
## justo detrás del objeto padre en z (z_index local -1), así el brillo no
## tapa el pixel-art pero lo envuelve.
##
## El halo son tres círculos concéntricos con alfa bajo y mezcla aditiva:
## el núcleo es más intenso y el borde se funde con el fondo. La intensidad
## (y por tanto el radio percibido) late suavemente con `pulse_speed`.

const Z_OFFSET := -1
## z absoluto (z_as_relative = false) para halos que deben brillar por encima
## del velo oscuro (z=50) pero por debajo de la iluminación (z=60), como el fuego.
const ABOVE_OVERLAY_Z := 55
const ZONE_RATIOS := [1.0, 0.66, 0.36]
const ZONE_ALPHAS := [0.10, 0.14, 0.20]
const DEFAULT_PULSE_SPEED := 4.0
const DEFAULT_PULSE_AMOUNT := 0.12

var radius: float = 16.0
var color: Color = Color("#ffd166")
var pulse_speed: float = DEFAULT_PULSE_SPEED
var pulse_amount: float = DEFAULT_PULSE_AMOUNT
var phase: float = 0.0
## Multiplicador de intensidad: 1.0 es el halo normal; el fuego usa bastante más.
var intensity: float = 1.0
## Si es true, el halo se dibuja por encima de toda la escena (z absoluto 55),
## de modo que también ilumina las salas oscuras.
var above_overlay: bool = false
## Escala extra que puede modular el padre (por ejemplo, el rebote de la burbuja).
var base_scale: float = 1.0
var _time: float = 0.0


func configure(glow_radius: float, glow_color: Color, speed: float = DEFAULT_PULSE_SPEED, amount: float = DEFAULT_PULSE_AMOUNT, glow_phase: float = 0.0, glow_intensity: float = 1.0, glow_above_overlay: bool = false) -> void:
	radius = maxf(1.0, glow_radius)
	color = glow_color
	pulse_speed = speed
	pulse_amount = amount
	phase = glow_phase
	intensity = maxf(0.0, glow_intensity)
	above_overlay = glow_above_overlay
	queue_redraw()


func _ready() -> void:
	add_to_group("dynamic_glows")
	if above_overlay:
		z_as_relative = false
		z_index = ABOVE_OVERLAY_Z
	else:
		z_index = Z_OFFSET
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Multiplicador de intensidad actual: 1.0 ± pulse_amount.
func pulse_strength() -> float:
	return maxf(0.0, 1.0 + sin(_time * pulse_speed + phase) * pulse_amount)


## Radio exterior actual en píxeles (incluye pulso y base_scale).
func current_radius() -> float:
	return radius * pulse_strength() * base_scale


func _draw() -> void:
	var strength := pulse_strength() * base_scale * intensity
	for i in range(ZONE_RATIOS.size()):
		var zone_radius: float = radius * float(ZONE_RATIOS[i])
		var alpha: float = minf(1.0, float(ZONE_ALPHAS[i]) * strength)
		draw_circle(Vector2.ZERO, zone_radius, Color(color.r, color.g, color.b, alpha))
