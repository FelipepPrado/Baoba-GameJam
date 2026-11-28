extends Node2D

## A Grande Árvore vive no mundo, como em Kingdom: o zoom da câmera a aumenta
## junto com o resto da vila. Só a posição horizontal tem paralaxe, com a mesma
## convenção de camada_paralaxe.gd (0 = presa à câmera, 1 = presa ao mundo).
## Ajustes em Vila > GrandeArvore, no Inspector.
@export_group("Paralaxe")
@export_range(0.0, 1.0) var paralaxe := 0.35
@export_group("Enquadramento")
@export var centro_da_aldeia := 720.0
@export var altura_do_solo := 230.0
## Escala fixa em unidades do mundo (não depende da tela nem do zoom).
@export_range(0.3, 4.0) var escala := 0.9
@onready var copa: Sprite2D = $Copa
@onready var tronco: Sprite2D = $Tronco

var _tempo := 0.0
var _balanco_forca := 1.0
var _tween_cor: Tween

func _ready() -> void:
	Events.parametros_mudaram.connect(_atualizar_arvore)
	_atualizar_arvore(true)

func _process(delta: float) -> void:
	_tempo += delta
	copa.rotation = sin(_tempo * 1.1) * 0.012 * _balanco_forca
	var tela := get_viewport_rect().size
	var centro: Vector2 = get_canvas_transform().affine_inverse() * (tela * 0.5)
	position = Vector2(centro.x * (1.0 - paralaxe) + centro_da_aldeia * paralaxe, altura_do_solo)
	scale = Vector2.ONE * escala

func _atualizar_arvore(imediato := false) -> void:
	var t := clampf(float(GameState.equilibrio) / 24.0, -1.0, 1.0)
	var cor_copa := Color.WHITE
	var cor_tronco := Color.WHITE
	if t > 0.0:
		# Pende para tecnologia: copa esfria e perde um pouco do viço.
		cor_copa = Color.WHITE.lerp(Color(0.76, 0.87, 0.96, 1.0), t)
		cor_tronco = Color.WHITE.lerp(Color(0.84, 0.88, 0.94, 1.0), t)
		_balanco_forca = lerpf(1.0, 0.35, t)
	elif t < 0.0:
		# Pende para tradição: copa mais dourada e viva.
		cor_copa = Color.WHITE.lerp(Color(1.06, 1.02, 0.86, 1.0), -t)
		cor_tronco = Color.WHITE.lerp(Color(1.04, 0.98, 0.90, 1.0), -t)
		_balanco_forca = lerpf(1.0, 1.35, -t)
	else:
		if not GameState.resolvidos.is_empty():
			cor_copa = Color(1.02, 1.06, 0.97, 1.0)
		_balanco_forca = 1.0
	if imediato:
		copa.modulate = cor_copa
		tronco.modulate = cor_tronco
		return
	if _tween_cor:
		_tween_cor.kill()
	_tween_cor = create_tween().set_parallel(true)
	_tween_cor.tween_property(copa, "modulate", cor_copa, 0.9)
	_tween_cor.tween_property(tronco, "modulate", cor_tronco, 0.9)
