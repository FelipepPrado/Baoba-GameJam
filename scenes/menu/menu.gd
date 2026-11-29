extends Control

## Tela inicial. O botao vira "Continuar" quando existe progresso salvo.

const INTRO := "res://scenes/intro/intro.tscn"
const VILA := "res://scenes/vila/vila.tscn"
const CREDITOS := "res://scenes/creditos/creditos.tscn"
const CONFIGURACOES := "res://scenes/configuracoes/configuracoes.tscn"
const TEXTO_CONFIRMAR := "Apagar o progresso e recomeçar?"

func _ready() -> void:
	## Primeira cena do jogo: carrega as opções salvas (som, letra) antes de qualquer tela.
	Opcoes.iniciar(get_tree())
	EfeitosSonoros.garantir(get_tree())
	var continuar := GameState.tem_progresso()
	%Jogar.text = "Continuar" if continuar else "Jogar"
	%Jogar.pressed.connect(_jogar.bind(continuar))
	%NovoJogo.pressed.connect(_novo_jogo)
	%NovoJogo.visible = continuar
	%Configuracoes.pressed.connect(func() -> void: Transicao.ir_para(get_tree(), CONFIGURACOES))
	%Creditos.pressed.connect(func() -> void: Transicao.ir_para(get_tree(), CREDITOS))
	if continuar:
		var feitos := GameState.resolvidos_salvos()
		%Progresso.text = "%d de 3 problemas resolvidos" % feitos if feitos else "partida em andamento"
		%Progresso.show()
	%Jogar.grab_focus()

## Recomeça do zero, apagando o progresso salvo. Pede um segundo clique para confirmar.
func _novo_jogo() -> void:
	if %NovoJogo.text != TEXTO_CONFIRMAR:
		%NovoJogo.text = TEXTO_CONFIRMAR
		return
	_jogar(false)

func _jogar(continuar: bool) -> void:
	if continuar and GameState.carregar():
		Transicao.ir_para(get_tree(), VILA)
		return
	GameState.reiniciar()
	GameState.limpar_progresso()
	Transicao.ir_para(get_tree(), INTRO)
