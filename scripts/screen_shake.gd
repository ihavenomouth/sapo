extends Camera2D
## Sacudida sutil de pantalla con ruido (estilo ScreenShake de Godot).
## La cámara está centrada en la pantalla (192,108) y sólo se desplaza con
## `offset`; el HUD, el título y el fundido viven en CanvasLayer y no se mueven.

# --- Ajustes globales de la sacudida -------------------------------------
## Multiplicador general (0 = sin sacudida, 1 = valores por defecto).
const MASTER_STRENGTH := 1.0
## Desplazamiento máximo en píxeles con fuerza 1.0.
#const MAX_OFFSET := Vector2(2.5, 2.0)
const MAX_OFFSET := Vector2(7.5, 5.0)
## Velocidad con la que se va apagando la sacudida (unidades de fuerza/segundo).
#const SHAKE_DECAY := 5.5
const SHAKE_DECAY := 2.5
## Tope de fuerza acumulada para que varios golpes seguidos no la disparen.
## Las constantes de cada evento pueden subir hasta este valor.
const MAX_STRENGTH := 8.0
## Frecuencia del ruido de Simplex (más bajo = sacudida más suave y lenta).
#const NOISE_FREQUENCY := 0.08
const NOISE_FREQUENCY := 0.18
## Avance del ruido por segundo.
const NOISE_SPEED := 14.0

# --- Fuerza de cada evento ------------------------------------------------
const FERN_HIT_STRENGTH := 0.30
const ENEMY_DEATH_STRENGTH := 0.45
const PLAYER_DEATH_STRENGTH := 0.75
const HEAVY_LAND_STRENGTH := 0.35

var _noise := FastNoiseLite.new()
var _noise_y: float = 0.0
var _strength: float = 0.0


func _ready() -> void:
	add_to_group("screen_shake")
	_noise.seed = 1337
	_noise.frequency = NOISE_FREQUENCY
	_noise.fractal_octaves = 2
	offset = Vector2.ZERO


func shake(strength: float) -> void:
	_strength = minf(_strength + strength, MAX_STRENGTH)


func _process(delta: float) -> void:
	if _strength <= 0.001:
		_strength = 0.0
		if offset != Vector2.ZERO:
			offset = Vector2.ZERO
		return

	_noise_y += delta * NOISE_SPEED
	var amount := _strength * MASTER_STRENGTH
	offset.x = MAX_OFFSET.x * amount * _noise.get_noise_2d(101.0, _noise_y)
	offset.y = MAX_OFFSET.y * amount * _noise.get_noise_2d(202.0, _noise_y)
	_strength = move_toward(_strength, 0.0, SHAKE_DECAY * delta)
