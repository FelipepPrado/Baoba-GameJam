extends Control

## Tela inicial. O botao vira "Continuar" quando existe progresso salvo.

const INTRO := "res://scenes/intro/intro.tscn"
const VILA := "res://scenes/vila/vila.tscn"
const CREDITOS := "res://scenes/creditos/creditos.tscn"

func _ready() -> void:
	var continuar := GameState.tem_progresso()
	%Jogar.text = "Continuar" if continuar else "Jogar"
	%Jogar.pressed.connect(_jogar.bind(continuar))
	%Creditos.pressed.connect(func() -> void: Transicao.ir_para(get_tree(), CREDITOS))
	if continuar:
		var feitos := GameState.resolvidos_salvos()
		%Progresso.text = "%d de 3 problemas resolvidos" % feitos if feitos else "partida em andamento"
		%Progresso.show()
	%Jogar.grab_focus()

func _jogar(continuar: bool) -> void:
	if continuar and GameState.carregar():
		Transicao.ir_para(get_tree(), VILA)
		return
	GameState.reiniciar()
	GameState.limpar_progresso()
	Transicao.ir_para(get_tree(), INTRO)
