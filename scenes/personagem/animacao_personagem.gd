extends Sprite2D

## Animação procedural em pixels inteiros para personagens de um quadro só.
## Quando a arte tiver quadros de animação, troque o Visual por um AnimatedSprite2D
## e mantenha a mesma interface (andando, pular()).
@export var base_y := -16.0
@export_group("Andar")
@export var altura_passo := 2.0
@export var passos_por_segundo := 5.0
@export_group("Parado")
@export var periodo_respiracao := 1.4
@export_group("Salto")
@export var altura_salto := 5.0
@export var duracao_salto := 0.22

var andando := false
var _tempo := randf() * 10.0
var _salto := 0.0


func _process(delta: float) -> void:
	_tempo += delta
	var balanco := 0.0
	if andando:
		balanco = roundf(absf(sin(_tempo * passos_por_segundo * PI)) * altura_passo)
	elif fmod(_tempo, periodo_respiracao) < periodo_respiracao * 0.5:
		balanco = 1.0
	position.y = base_y - balanco - roundf(_salto)


func pular() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_salto", altura_salto, duracao_salto * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "_salto", 0.0, duracao_salto * 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
