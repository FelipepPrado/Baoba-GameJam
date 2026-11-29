extends Sprite2D

## Nuvem que atravessa o céu. A arte é um dos quadros de nuvens.png; a cada
## volta ela sorteia outro quadro, o lado e a altura.
## A posição é relativa à camada (Nuvens ou NuvensFrente), que já cuida da paralaxe.

@export_range(0.0, 30.0, 0.1) var velocidade := 6.0
@export var largura_ceu := 1440.0
## Faixa de altura (y local) onde a nuvem pode aparecer a cada volta.
@export var altura_minima := -100.0
@export var altura_maxima := -85.0

var _x := 0.0


func _ready() -> void:
	_x = position.x


# No passo da física, junto com a câmera (que segue o jogador). Andando a cada
# quadro, a nuvem ia para um lado e a câmera para o outro em quadros alternados
# nas telas de 120 Hz, e a nuvem tremia quando o jogador andava.
func _physics_process(delta: float) -> void:
	_x += velocidade * delta
	var meia_largura := texture.get_width() / float(hframes) * 0.5
	if _x - meia_largura > largura_ceu * 0.5:
		_x = -largura_ceu * 0.5 - meia_largura
		frame = randi() % (hframes * vframes)
		flip_h = randf() < 0.5
		position.y = roundf(randf_range(altura_minima, altura_maxima))
	position.x = _x
