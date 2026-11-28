extends Node2D

## Ajustes da árvore em Vila > GrandeArvore, no Inspector.
@export_group("Paralaxe")
@export_range(0.0, 1.0) var paralaxe := 0.12
@export_group("Enquadramento")
@export var centro_da_aldeia := 668.0
@export var altura_do_solo := 380.0
@export_range(0.8, 2.5) var largura_copa_na_tela := 1.5
@onready var player: Node2D = $"../Player"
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
	var mundo_para_tela := get_canvas_transform()
	var tela_para_mundo := mundo_para_tela.affine_inverse()
	var centro := tela_para_mundo * (tela * 0.5)
	var zoom_base := mundo_para_tela.get_scale().x / float(player.get("aproximacao"))
	var largura_base := tela.x * largura_copa_na_tela
	var largura_textura: float = float(copa.texture.get_width())
	var escala_mundo: float = largura_base / largura_textura / zoom_base
	var x := tela.x * 0.5 + (centro_da_aldeia - centro.x) * paralaxe * mundo_para_tela.get_scale().x
	position = Vector2((tela_para_mundo * Vector2(x, 0.0)).x, altura_do_solo)
	scale = Vector2.ONE * escala_mundo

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
