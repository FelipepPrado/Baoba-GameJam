class_name Puzzle
extends Control

## Mini puzzle da entrega, desenhado na prancheta do aparelho (PuzzleOverlay).
## Cada problema aponta para o seu em ProblemaData.puzzle.
## O overlay chama comecar(opcao) e espera resolvido, que sai uma vez só.
## O puzzle não muda satisfação nem equilíbrio: é só a montagem da planta.

signal resolvido
## Texto curto de progresso, mostrado no rodapé da prancheta.
signal status_mudou(texto: String)

@export var titulo := ""
@export_multiline var instrucao := ""
@export_group("Cores da prancheta")
@export var cor_linha := Color(0.55, 0.85, 1.0)
@export var cor_papel := Color(0.06, 0.2, 0.38)

var opcao: OpcaoData
var terminado := false


func _ready() -> void:
	# Rodando a cena sozinha (F6): começa sem opção, com as cores padrão.
	if get_parent() == get_tree().root:
		comecar(null)


func comecar(escolhida: OpcaoData) -> void:
	opcao = escolhida
	terminado = false
	_montar()
	queue_redraw()


## Botão "Recomeçar" da prancheta. Por padrão, sorteia tudo de novo.
func recomecar() -> void:
	comecar(opcao)


## Botão "Pular" da prancheta. Cada puzzle pode mostrar a solução antes de terminar.
func resolver_sozinho() -> void:
	_vencer()


## Monta o tabuleiro. Cada puzzle implementa o seu.
func _montar() -> void:
	pass


func _vencer() -> void:
	if terminado:
		return
	terminado = true
	queue_redraw()
	resolvido.emit()


## Destaque da opção escolhida: palha (cultural), folha (equilibrada), azul do aparelho (extremista).
func _cor_da_opcao() -> Color:
	match opcao.id if opcao else "":
		"cultural": return Color(0.94, 0.84, 0.52)
		"extremista": return Color(0.45, 0.88, 1.0)
	return Color(0.62, 0.96, 0.62)


func _som(metodo: String) -> void:
	get_tree().call_group("sfx", metodo)


func _texto(posicao: Vector2, texto: String, tamanho: int, cor: Color, largura := -1.0, alinhamento := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var fonte := get_theme_font("font")
	draw_string(fonte if fonte else get_theme_default_font(), posicao, texto, alinhamento, largura, Opcoes.tamanho_da_letra(tamanho), cor)
