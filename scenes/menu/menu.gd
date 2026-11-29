extends Control

## Tela inicial. O botao vira "Continuar" quando existe progresso salvo.
## Ao abrir o jogo, a própria tela faz a abertura: "Game Jam Cuca apresenta"
## sobre a vila escurecida, depois a vila clareia e o título e os botões aparecem.
## Enter, Espaço ou Esc (ou os botões equivalentes do controle) pulam.
## Voltando de outra tela, o menu já aparece pronto.

const INTRO := "res://scenes/intro/intro.tscn"
const VILA := "res://scenes/vila/vila.tscn"
const CREDITOS := "res://scenes/creditos/creditos.tscn"
const CONFIGURACOES := "res://scenes/configuracoes/configuracoes.tscn"
const TEXTO_CONFIRMAR := "Apagar o progresso e recomeçar?"

@export_group("Abertura")
@export var apresentador := "Game Jam Cuca"
@export var legenda_apresentacao := "apresenta"
## Quão escura a vila fica enquanto o apresentador aparece (0 a 1).
@export_range(0.0, 1.0) var veu_escuro: float = 0.85
## Tempo com a vila escura antes do apresentador começar a aparecer.
@export_range(0.0, 3.0, 0.05) var atraso_inicial: float = 0.9
@export_range(0.0, 3.0, 0.05) var duracao_entrada: float = 0.8
@export_range(0.0, 6.0, 0.05) var duracao_espera: float = 1.4
@export_range(0.0, 3.0, 0.05) var duracao_saida: float = 0.6
@export_range(0.0, 3.0, 0.05) var duracao_clarear: float = 1.2
@export_range(0.0, 3.0, 0.05) var duracao_titulo: float = 0.7
## Intervalo entre um botão e o próximo ao aparecerem.
@export_range(0.0, 1.0, 0.01) var intervalo_botoes: float = 0.12

## A abertura só toca uma vez por partida aberta, não ao voltar para o menu.
static var _abertura_tocada := false
var _abrindo := false
var _veu_normal := 0.0
var _tween: Tween

var _botao_focado: Button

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
		botao.focus_entered.connect(_trocar_botao.bind(botao))
	_veu_normal = %Veu.color.a
	if _abertura_tocada:
		%Jogar.grab_focus()
		return
	_abertura_tocada = true
	_tocar_abertura()

## Tic leve ao passar de um botão do menu para outro. O primeiro foco, ao abrir, fica mudo.
func _trocar_botao(botao: Button) -> void:
	if _botao_focado and _botao_focado != botao:
		get_tree().call_group("sfx", "tocar_foco")
	_botao_focado = botao

func _tocar_abertura() -> void:
	_abrindo = true
	%Apresentador.text = apresentador
	%ApresentaLegenda.text = legenda_apresentacao
	%ApresentaLegenda.visible = not legenda_apresentacao.is_empty()
	%Apresentador.modulate.a = 0.0
	%ApresentaLegenda.modulate.a = 0.0
	%Apresentacao.modulate.a = 1.0
	%Apresentacao.show()
	%Veu.color.a = veu_escuro
	%Titulo.modulate.a = 0.0
	var botoes := _botoes_visiveis()
	for botao in botoes:
		botao.modulate.a = 0.0
		## Invisível ainda: o mouse não pode dar foco nem clicar.
		botao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# O título cresce a partir do centro; o tamanho só existe depois do layout.
	await get_tree().process_frame
	if not _abrindo:
		return
	%Titulo.pivot_offset = %Titulo.size / 2.0

	_tween = create_tween()
	# 1. Um respiro com a vila escura, depois o apresentador.
	_tween.tween_interval(atraso_inicial)
	_tween.tween_property(%Apresentador, "modulate:a", 1.0, duracao_entrada)
	_tween.parallel().tween_property(%ApresentaLegenda, "modulate:a", 1.0, duracao_entrada).set_delay(0.35)
	_tween.tween_interval(duracao_espera)
	_tween.tween_property(%Apresentacao, "modulate:a", 0.0, duracao_saida)
	# 2. A vila clareia e o título assenta, com um leve impulso.
	_tween.tween_property(%Veu, "color:a", _veu_normal, duracao_clarear).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(%Titulo, "modulate:a", 1.0, duracao_titulo).set_delay(0.2)
	_tween.parallel().tween_property(%Titulo, "scale", Vector2.ONE, duracao_titulo) \
		.from(Vector2(0.92, 0.92)).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 3. Os botões entram um a um.
	for i in botoes.size():
		_tween.parallel().tween_property(botoes[i], "modulate:a", 1.0, 0.3) \
			.set_delay(0.2 + duracao_titulo * 0.6 + intervalo_botoes * i)
	_tween.finished.connect(_concluir_abertura)

## Deixa o menu no estado final. Também é o que acontece ao pular a abertura.
func _concluir_abertura() -> void:
	if not _abrindo:
		return
	_abrindo = false
	if _tween:
		_tween.kill()
	%Apresentacao.hide()
	%Veu.color.a = _veu_normal
	%Titulo.modulate.a = 1.0
	%Titulo.scale = Vector2.ONE
	for botao in _botoes_visiveis():
		botao.modulate.a = 1.0
		botao.mouse_filter = Control.MOUSE_FILTER_STOP
	%Jogar.grab_focus()

func _botoes_visiveis() -> Array[Button]:
	var botoes: Array[Button] = []
	for botao: Button in %Botoes.get_children():
		if botao.visible:
			botoes.append(botao)
	return botoes

## Durante a abertura, as teclas padrão de confirmar e voltar (Enter, Espaço, Esc e os
## botões equivalentes do controle) pulam para o menu pronto, sem acionar nenhum botão.
func _input(event: InputEvent) -> void:
	if not _abrindo:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_concluir_abertura()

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
