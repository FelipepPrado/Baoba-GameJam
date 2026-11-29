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
	for botao: Button in %Botoes.get_children():
		## Mouse e teclado mostram o mesmo destaque: passar o mouse já dá o foco.
		botao.mouse_entered.connect(botao.grab_focus)
	%Jogar.grab_focus()

## Põe uma folhinha de cada lado do botão em foco. Roda todo frame para acompanhar
## mudanças de layout (janela redimensionada, texto do "Novo jogo" trocado).
func _process(_delta: float) -> void:
	var botao := get_viewport().gui_get_focus_owner() as Button
	var esquerdo: Control = %MarcadorEsquerdo
	var direito: Control = %MarcadorDireito
	var visivel := botao != null and botao.get_parent() == %Botoes
	esquerdo.visible = visivel
	direito.visible = visivel
	if not visivel:
		return
	var area := botao.get_global_rect()
	var meio := area.get_center().y
	esquerdo.global_position = Vector2(area.position.x - esquerdo.size.x - 4.0, meio - esquerdo.size.y / 2.0).round()
	direito.global_position = Vector2(area.end.x + 4.0, meio - direito.size.y / 2.0).round()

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
