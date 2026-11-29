extends Control

## Tela de abertura antes do menu. O conteúdo aparece, fica um tempo e o jogo segue
## para o menu com a Transicao. Qualquer tecla ou clique pula a espera.
## Textos e logo são @export: troque no Inspector, em Splash, sem mexer no código.

const MENU := "res://scenes/menu/menu.tscn"

@export var logo: Texture2D
@export var nome := "Game Jam Cuca"
@export var legenda := "apresenta"

@export_group("Tempo")
@export_range(0.0, 3.0, 0.05) var duracao_entrada: float = 0.8
@export_range(0.0, 6.0, 0.05) var duracao_espera: float = 1.8

var _saindo := false


func _ready() -> void:
	## Agora é a primeira cena: aplica som e tamanho de letra salvos antes de mostrar algo.
	Opcoes.iniciar(get_tree())
	%Logo.texture = logo
	%Logo.visible = logo != null
	%Nome.text = nome
	%Legenda.text = legenda
	%Legenda.visible = not legenda.is_empty()
	%Conteudo.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(%Conteudo, "modulate:a", 1.0, duracao_entrada)
	tween.tween_interval(duracao_espera)
	tween.finished.connect(_ir_para_menu)


func _input(event: InputEvent) -> void:
	var pulou := event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	if pulou and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_ir_para_menu()


func _ir_para_menu() -> void:
	if _saindo:
		return
	_saindo = true
	Transicao.ir_para(get_tree(), MENU)
