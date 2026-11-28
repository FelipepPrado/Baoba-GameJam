class_name ParamsHud
extends Control

## Satisfação em % e equilíbrio numa barra que parte do meio (0):
## para a esquerda, tradição; para a direita, tecnologia.
## Desenhado em blocos, sem cantos arredondados, para combinar com a pixel art.

@export_group("Layout")
@export var largura_rotulo := 64.0
@export var largura_valor := 58.0
@export var altura_barra := 8.0
@export var espaco_linhas := 16.0
@export var tamanho_fonte := 11
@export var duracao_animacao := 0.6

@export_group("Cores")
@export var cor_texto := Color(0.97, 0.95, 0.87)
@export var cor_legenda := Color(0.9, 0.79, 0.57)
@export var cor_contorno := Color(0.03, 0.04, 0.04)
@export var cor_fundo := Color(0.12, 0.17, 0.15)
@export var cor_satisfacao := Color(0.6, 0.86, 0.4)
@export var cor_tradicao := Color(0.9, 0.66, 0.3)
@export var cor_tecnologia := Color(0.36, 0.78, 1.0)

## 0 a 1.
var satisfacao := 0.0
## -1 (só tradição) a 1 (só tecnologia).
var equilibrio := 0.0
var _tween: Tween

func _ready() -> void:
	custom_minimum_size.y = espaco_linhas * 2.0 + 2.0

## Atualiza os valores; anima, a não ser na primeira vez.
func mostrar(nova_satisfacao: float, novo_equilibrio: float, imediato := false) -> void:
	if _tween:
		_tween.kill()
	if imediato:
		satisfacao = nova_satisfacao
		equilibrio = novo_equilibrio
		queue_redraw()
		return
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "satisfacao", nova_satisfacao, duracao_animacao)
	_tween.tween_property(self, "equilibrio", novo_equilibrio, duracao_animacao)
	_tween.tween_method(func(_t: float) -> void: queue_redraw(), 0.0, 1.0, duracao_animacao)

func _draw() -> void:
	var fonte := get_theme_default_font()
	var inicio := largura_rotulo
	var fim := size.x - largura_valor
	# Linha 1: satisfação.
	_texto(fonte, "Satisfação", Vector2(0.0, 0.0), cor_legenda)
	var barra := _caixa(inicio, fim, 0.0)
	_preencher(Rect2(barra.position, Vector2(roundf(barra.size.x * clampf(satisfacao, 0.0, 1.0)), barra.size.y)), cor_satisfacao)
	_texto(fonte, "%d%%" % roundi(satisfacao * 100.0), Vector2(fim + 6.0, 0.0), cor_texto)
	# Linha 2: equilíbrio, a partir do meio.
	_texto(fonte, "Tradição", Vector2(0.0, espaco_linhas), cor_tradicao)
	barra = _caixa(inicio, fim, espaco_linhas)
	var meio := roundf(barra.position.x + barra.size.x * 0.5)
	var ate := roundf(barra.size.x * 0.5 * clampf(equilibrio, -1.0, 1.0))
	if ate < 0.0:
		_preencher(Rect2(meio + ate, barra.position.y, -ate, barra.size.y), cor_tradicao)
	elif ate > 0.0:
		_preencher(Rect2(meio, barra.position.y, ate, barra.size.y), cor_tecnologia)
	# Marca do ponto de equilíbrio (0) e do valor atual.
	draw_rect(Rect2(meio - 1.0, barra.position.y - 2.0, 2.0, barra.size.y + 4.0), cor_texto)
	draw_rect(Rect2(meio + ate - 1.0, barra.position.y - 1.0, 2.0, barra.size.y + 2.0), cor_contorno)
	_texto(fonte, "Tecnologia", Vector2(fim + 6.0, espaco_linhas), cor_tecnologia)

func _texto(fonte: Font, texto: String, posicao: Vector2, cor: Color) -> void:
	draw_string(fonte, posicao + Vector2(0.0, tamanho_fonte), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte, cor)

## Moldura da barra: contorno escuro e fundo; devolve a área interna.
func _caixa(inicio: float, fim: float, y: float) -> Rect2:
	var topo := roundf(y + (espaco_linhas - altura_barra) * 0.5)
	var fora := Rect2(roundf(inicio), topo, roundf(fim - inicio), altura_barra)
	draw_rect(fora, cor_contorno)
	var dentro := fora.grow(-1.0)
	draw_rect(dentro, cor_fundo)
	return dentro

## Preenchimento com uma linha mais clara em cima, como brilho de pixel art.
func _preencher(area: Rect2, cor: Color) -> void:
	if area.size.x <= 0.0:
		return
	draw_rect(area, cor)
	draw_rect(Rect2(area.position, Vector2(area.size.x, 1.0)), cor.lightened(0.35))
	draw_rect(Rect2(area.position.x, area.end.y - 1.0, area.size.x, 1.0), cor.darkened(0.3))
