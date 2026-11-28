class_name ParamsHud
extends Control

## Satisfação em % e equilíbrio numa barra que parte do meio (0):
## para a esquerda, tradição (folha); para a direita, tecnologia (engrenagem).
## O equilíbrio não tem texto de estado: um ponteiro embaixo da barra mostra o valor
## e uma faixa mais clara no meio marca a zona de harmonia.
## Sem painel de fundo: o texto tem contorno e as barras têm moldura própria.

@export_group("Layout")
@export var largura := 168.0
## Ímpar, para os ícones de 7 px ficarem centrados na barra.
@export var altura_barra := 9.0
## Espaço de cada ícone, contando o contorno e a folga até a barra.
@export var largura_icone := 12.0
@export var tamanho_fonte := 11
@export var contorno_texto := 3
@export var espaco_blocos := 8.0
@export var duracao_animacao := 0.6
## Metade da largura da zona de harmonia no meio da barra (de 0 a 1).
@export_range(0.0, 1.0) var zona_harmonia := 0.15

@export_group("Cores")
@export var cor_texto := Color(0.97, 0.95, 0.87)
@export var cor_rotulo := Color(0.95, 0.82, 0.55)
@export var cor_contorno := Color(0.05, 0.07, 0.06)
@export var cor_fundo := Color(0.1, 0.14, 0.12, 0.85)
@export var cor_zona := Color(0.24, 0.32, 0.22, 0.95)
@export var cor_satisfacao := Color(0.6, 0.86, 0.4)
@export var cor_tradicao := Color(0.92, 0.66, 0.3)
@export var cor_tecnologia := Color(0.4, 0.8, 1.0)

## Folha e engrenagem 7×7 ("#" = pixel aceso).
const FOLHA: Array[String] = [
	"....##.",
	"..####.",
	".#####.",
	"#####..",
	"####...",
	".#.....",
	"#......",
]
const ENGRENAGEM: Array[String] = [
	"..#.#..",
	".#####.",
	"###.###",
	"##...##",
	"###.###",
	".#####.",
	"..#.#..",
]
## Ponteiro 5×3 apontando para cima.
const PONTEIRO: Array[String] = [
	"..#..",
	".###.",
	"#####",
]

## 0 a 1.
var satisfacao := 0.0
## -1 (só tradição) a 1 (só tecnologia).
var equilibrio := 0.0
var _fonte_escalada: int
var _tween: Tween

func _ready() -> void:
	_fonte_escalada = Opcoes.tamanho_da_letra(tamanho_fonte)
	custom_minimum_size = Vector2(largura, (_altura_linha() + altura_barra) * 2.0 + espaco_blocos + 5.0)

## Atualiza os valores; anima, a não ser quando `imediato`.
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
	var linha := _altura_linha()
	var w := minf(largura, size.x)

	# Satisfação: nome à esquerda, % à direita, barra embaixo.
	_texto(fonte, "Satisfação", 0.0, w, HORIZONTAL_ALIGNMENT_LEFT, cor_rotulo)
	_texto(fonte, "%d%%" % roundi(satisfacao * 100.0), 0.0, w, HORIZONTAL_ALIGNMENT_RIGHT, cor_texto)
	var barra := _caixa(0.0, w, linha)
	_preencher(Rect2(barra.position, Vector2(roundf(barra.size.x * clampf(satisfacao, 0.0, 1.0)), barra.size.y)), cor_satisfacao)

	# Equilíbrio: só o nome; a barra parte do meio, com a folha e a engrenagem nas pontas.
	var y := linha + altura_barra + espaco_blocos
	_texto(fonte, "Equilíbrio", y, w, HORIZONTAL_ALIGNMENT_LEFT, cor_rotulo)
	var topo := y + linha
	barra = _caixa(largura_icone, w - largura_icone, topo)
	# Ícones de 7 px centrados na barra (altura ímpar) e no espaço de cada ponta.
	var icone_y := topo + floorf((altura_barra - 7.0) * 0.5)
	var folga := floorf((largura_icone - 7.0) * 0.5)
	_icone(FOLHA, Vector2(folga, icone_y), cor_tradicao)
	_icone(ENGRENAGEM, Vector2(w - folga - 7.0, icone_y), cor_tecnologia)
	var meio := roundf(barra.position.x + barra.size.x * 0.5)
	var metade := barra.size.x * 0.5
	# Zona de harmonia: fundo um pouco mais claro em volta do meio.
	var zona := roundf(metade * zona_harmonia)
	draw_rect(Rect2(meio - zona, barra.position.y, zona * 2.0, barra.size.y), cor_zona)
	var ate := roundf(metade * clampf(equilibrio, -1.0, 1.0))
	if ate < 0.0:
		_preencher(Rect2(meio + ate, barra.position.y, -ate, barra.size.y), cor_tradicao)
	elif ate > 0.0:
		_preencher(Rect2(meio, barra.position.y, ate, barra.size.y), cor_tecnologia)
	# Marca do meio e ponteiro do valor atual, embaixo da barra.
	draw_rect(Rect2(meio - 1.0, barra.position.y, 2.0, barra.size.y), cor_texto.darkened(0.25))
	var cor_ponteiro := cor_texto
	if absf(equilibrio) > zona_harmonia:
		cor_ponteiro = cor_tecnologia if equilibrio > 0.0 else cor_tradicao
	_icone(PONTEIRO, Vector2(meio + ate - 2.0, topo + altura_barra + 1.0), cor_ponteiro)

## Altura do texto acima de cada barra, com folga para o contorno.
func _altura_linha() -> float:
	return _fonte_escalada + contorno_texto + 3.0

func _texto(fonte: Font, texto: String, y: float, w: float, alinhamento: HorizontalAlignment, cor: Color) -> void:
	var base := Vector2(0.0, y + _fonte_escalada)
	draw_string_outline(fonte, base, texto, alinhamento, w, _fonte_escalada, contorno_texto, cor_contorno)
	draw_string(fonte, base, texto, alinhamento, w, _fonte_escalada, cor)

## Moldura da barra (contorno escuro e fundo); devolve a área interna.
func _caixa(inicio: float, fim: float, y: float) -> Rect2:
	var fora := Rect2(roundf(inicio), roundf(y), roundf(fim - inicio), altura_barra)
	draw_rect(fora, cor_contorno)
	var dentro := fora.grow(-1.0)
	draw_rect(dentro, cor_fundo)
	return dentro

## Preenchimento com uma linha mais clara em cima e uma mais escura embaixo.
func _preencher(area: Rect2, cor: Color) -> void:
	if area.size.x <= 0.0:
		return
	draw_rect(area, cor)
	draw_rect(Rect2(area.position, Vector2(area.size.x, 1.0)), cor.lightened(0.35))
	draw_rect(Rect2(area.position.x, area.end.y - 1.0, area.size.x, 1.0), cor.darkened(0.3))

## Desenho de pixel com contorno de 1 px; `canto` é o pixel do topo à esquerda.
func _icone(desenho: Array[String], canto: Vector2, cor: Color) -> void:
	for y in desenho.size():
		for x in desenho[y].length():
			if desenho[y][x] == "#":
				draw_rect(Rect2(canto.x + x - 1.0, canto.y + y - 1.0, 3.0, 3.0), cor_contorno)
	for y in desenho.size():
		for x in desenho[y].length():
			if desenho[y][x] == "#":
				draw_rect(Rect2(canto.x + x, canto.y + y, 1.0, 1.0), cor)
