extends Control

## Tela inicial. O botao vira "Continuar" quando existe progresso salvo.

const INTRO := "res://scenes/intro/intro.tscn"
const VILA := "res://scenes/vila/vila.tscn"
const CREDITOS := "res://scenes/creditos/creditos.tscn"

func _ready() -> void:
	var continuar := GameState.tem_progresso()
	%Jogar.text = "Continuar" if continuar else "Jogar"
	%Jogar.pressed.connect(_jogar.bind(continuar))
	%Creditos.pressed.connect(func() -> void: get_tree().change_scene_to_file(CREDITOS))
	if continuar:
		var feitos := GameState.resolvidos_salvos()
		%Progresso.text = "%d de 3 problemas resolvidos" % feitos if feitos else "partida em andamento"
		%Progresso.show()
	%Jogar.grab_focus()

func _jogar(continuar: bool) -> void:
	if continuar and GameState.carregar():
		get_tree().change_scene_to_file(VILA)
		return
	GameState.reiniciar()
	GameState.limpar_progresso()
	get_tree().change_scene_to_file(INTRO)
