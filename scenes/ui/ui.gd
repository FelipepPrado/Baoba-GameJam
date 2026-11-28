extends CanvasLayer

const COMENTARIOS_CRUZADOS := {
	"irrigacao": {
		"cultural": "Vi o mutirão nos canais da Lina — a terra agradece, mas o pessoal voltou bem cansado.",
		"equilibrada": "As cisternas com gotejamento da Lina ficaram ótimas; água na medida certa.",
		"extremista": "Aquelas torres da Lina fazem um zumbido estranho... resolvem rápido, mas dão um arrepio.",
	},
	"adubo": {
		"cultural": "A compostagem do Bento trouxe vida de volta ao chão, mesmo levando mais tempo.",
		"equilibrada": "O biodigestor do Bento surpreendeu todo mundo — simples de cuidar e o solo já reagiu.",
		"extremista": "Aqueles nanorrobôs do Bento deixam a terra brilhando demais... não sei se confio nisso.",
	},
	"praga": {
		"cultural": "As ervas da Rosa deixaram a aldeia perfumada, embora dê trabalho catar tudo na mão.",
		"equilibrada": "As joaninhas e placas da Rosa deram conta da horta sem bagunçar o resto da vila.",
		"extremista": "Os insetos modificados da Rosa limparam tudo num instante, mas ninguém chega perto da horta agora.",
	},
}

const AGRADECIMENTOS := {
	"cultural": "Deu trabalho fazer tudo juntos, mas ficou com a cara da aldeia. Obrigado!",
	"equilibrada": "Ficou na medida certa — a técnica ajudou sem apagar o nosso jeito. Obrigado!",
	"extremista": "Funciona sozinho e bem rápido... só espero que a gente não esqueça como se faz.",
}

var aviso := ""
## O tutorial de controles some depois da primeira conversa.
var tutorial_visto := false
var _pistas: Array[String] = []
var _ultimo_problema_id := ""
var _ultima_opcao_id := ""
@onready var painel: PanelContainer = $MargemDialogo/DialogueBox
@onready var fala: Label = $MargemDialogo/DialogueBox/Coluna/Fala
@onready var acoes: VBoxContainer = $MargemDialogo/DialogueBox/Coluna/DecisionOverlay
@onready var pistas_hud: Label = $Faixa/Linhas/Pistas

## Cinemática da conversa: faixas de cinema, texto letra a letra e o aparelho
## ativando antes das opções. Todo o ritmo é ajustável no Inspector (UI).
@export_group("Cinemática")
@export var altura_faixas := 34.0
@export var duracao_faixas := 0.35
@export var letras_por_segundo := 55.0
## Quanto tempo o aparelho passa analisando antes de mostrar as opções.
@export var duracao_aparelho := 2.6
@export var texto_analisando := "APARELHO ATIVADO  ·  analisando soluções"
## %d vira o número de soluções.
@export var texto_resultado := "APARELHO  ·  %d soluções encontradas"
@export var atraso_entre_opcoes := 0.12
@onready var faixa_topo: ColorRect = $Cinematica/FaixaTopo
@onready var faixa_base: ColorRect = $Cinematica/FaixaBase
@onready var brilho: ColorRect = $Cinematica/Brilho
@onready var varredura: ColorRect = $Cinematica/Varredura
@onready var aparelho: Label = $Cinematica/Aparelho
@onready var avancar_dica: Label = $MargemDialogo/DialogueBox/Coluna/Avancar
@onready var blueprint: Blueprint = $Blueprint
var _problema_aberto: ProblemaData
## Cada conversa nova invalida a sequência anterior.
var _sequencia := 0
var _tween_atual: Tween
var _aguardando := false
signal _avancou

func _ready() -> void:
	Events.conversa_iniciada.connect(_abrir)
	blueprint.escolhida.connect(func(opcao: OpcaoData) -> void: Events.escolha_pedida.emit(opcao))
	blueprint.adiada.connect(Events.conversa_terminada.emit)
	Events.conversa_iniciada.connect(func(_p: ProblemaData) -> void: tutorial_visto = true)
	Events.conversa_terminada.connect(_fechar)
	Events.dica_pedida.connect(_registrar_dica)
	Events.opcao_escolhida.connect(_on_opcao_escolhida)
	Events.construcao_iniciada.connect(func(_p: ProblemaData, _o: OpcaoData) -> void: Events.conversa_terminada.emit())
	Events.construcao_concluida.connect(_on_construcao_concluida)
	Events.objeto_encontrado.connect(_on_objeto_encontrado)
	Events.parametros_mudaram.connect(_atualizar)
	Events.aviso_mudou.connect(func(texto: String) -> void: aviso = texto; _atualizar())
	_atualizar()

func _on_opcao_escolhida(_p: ProblemaData, _o: OpcaoData) -> void:
	_pistas.clear()
	Events.conversa_terminada.emit()

func _on_objeto_encontrado() -> void:
	_pistas.clear()
	_atualizar()

func _on_construcao_concluida(problema: ProblemaData) -> void:
	_pistas.clear()
	var opcao: OpcaoData = GameState.resolvidos.get(problema.id)
	if opcao:
		_ultimo_problema_id = problema.id
		_ultima_opcao_id = opcao.id
	_atualizar()

func _registrar_dica(texto: String) -> void:
	fala.text = texto
	if not texto.is_empty() and not _pistas.has(texto):
		_pistas.append(texto)
		_atualizar()

func _comentario_cruzado(morador_id: String) -> String:
	if _ultimo_problema_id.is_empty() or _ultimo_problema_id == morador_id:
		return ""
	var por_problema: Dictionary = COMENTARIOS_CRUZADOS.get(_ultimo_problema_id, {})
	return str(por_problema.get(_ultima_opcao_id, ""))

func _tendencia_equilibrio() -> String:
	if GameState.equilibrio <= -6:
		return "Tradição"
	if GameState.equilibrio >= 6:
		return "Tecnologia"
	return "Equilibrado"

func _atualizar() -> void:
	$Faixa/Linhas/ParamsHUD.text = "Satisfação %d   ·   Equilíbrio %+d (%s)   ·   Problemas %d/3" % [
		GameState.satisfacao,
		GameState.equilibrio,
		_tendencia_equilibrio(),
		GameState.resolvidos.size(),
	]
	var objetivo := "Converse com um morador e escolha um problema."
	match GameState.etapa:
		GameState.Etapa.BUSCANDO: objetivo = "Procure %s. Os moradores têm pistas." % GameState.escolhida.objeto
		GameState.Etapa.RETORNANDO: objetivo = "Leve %s de volta para %s." % [GameState.escolhida.objeto, GameState.ativo.morador]
		GameState.Etapa.CONSTRUINDO: objetivo = "A aldeia está construindo a solução."
	$Faixa/Linhas/Objetivo.text = objetivo
	var mostrar_pistas := GameState.etapa == GameState.Etapa.BUSCANDO and not _pistas.is_empty()
	pistas_hud.visible = mostrar_pistas
	if mostrar_pistas:
		pistas_hud.text = "Pistas (%d/3):\n• %s" % [_pistas.size(), "\n• ".join(_pistas)]
	var tutorial := "" if tutorial_visto else "A D / ← →  Andar   ·   W S / ↑ ↓  Olhar   ·   E  Conversar   ·   Clique para investigar"
	$Rodape/InteractPrompt.text = aviso if aviso else tutorial
	$Rodape.visible = not painel.visible and $Rodape/InteractPrompt.text != ""

func _botao(texto: String, acao: Callable) -> void:
	var botao := Button.new()
	botao.text = texto
	botao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
	botao.pressed.connect(acao)
	acoes.add_child(botao)

func _abrir(morador: ProblemaData) -> void:
	for filho in acoes.get_children():
		acoes.remove_child(filho)
		filho.queue_free()
	painel.show()
	$Rodape.hide()
	$MargemDialogo/DialogueBox/Coluna/Nome.text = "%s   ·   %s" % [morador.morador, morador.id.capitalize()]
	match GameState.etapa:
		GameState.Etapa.LIVRE:
			if GameState.resolvidos.has(morador.id):
				var resolvida: OpcaoData = GameState.resolvidos[morador.id]
				fala.text = str(AGRADECIMENTOS.get(resolvida.id, "Olhe o que construímos juntos. Obrigado pela ajuda!"))
			else:
				var comentario := _comentario_cruzado(morador.id)
				fala.text = ("%s\n\n%s" % [comentario, morador.relato]) if not comentario.is_empty() else morador.relato
		GameState.Etapa.BUSCANDO: fala.text = ""
		GameState.Etapa.RETORNANDO:
			if morador == GameState.ativo:
				fala.text = "Você encontrou! Vamos começar a construção?"
				_botao("Entregar " + GameState.escolhida.objeto, Events.entrega_pedida.emit)
			else:
				fala.text = "%s está esperando. Leve o objeto até lá." % GameState.ativo.morador
	_problema_aberto = morador
	var com_aparelho := GameState.etapa == GameState.Etapa.LIVRE and not GameState.resolvidos.has(morador.id)
	if not com_aparelho:
		_botao("Continuar andando", Events.conversa_terminada.emit)
	# Adiado para a dica (emitida logo depois) já estar no texto.
	_tocar_cinematica.call_deferred(com_aparelho)

func _fechar() -> void:
	_sequencia += 1
	if _aguardando:
		_aguardando = false
		_avancou.emit()
	painel.hide()
	blueprint.esconder()
	_atualizar()
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(faixa_topo, "offset_bottom", 0.0, duracao_faixas)
	tween.tween_property(faixa_base, "offset_top", 0.0, duracao_faixas)
	tween.tween_property($Faixa, "modulate:a", 1.0, duracao_faixas)
	tween.tween_property(aparelho, "modulate:a", 0.0, duracao_faixas)

func _unhandled_input(event: InputEvent) -> void:
	# Durante a cinemática, Enter, espaço, E ou clique adiantam a etapa atual.
	if not painel.visible:
		return
	var avancar: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("interagir") \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not avancar:
		return
	if _aguardando:
		get_viewport().set_input_as_handled()
		_aguardando = false
		_avancou.emit()
	elif _tween_atual and _tween_atual.is_running():
		get_viewport().set_input_as_handled()
		_tween_atual.custom_step(1000.0)

## Roda um tween e espera. Devolve false se a conversa foi fechada no meio.
func _passo(tween: Tween, sequencia: int) -> bool:
	_tween_atual = tween
	if tween.is_running():
		await tween.finished
	_tween_atual = null
	return sequencia == _sequencia

## Mostra "continuar" e espera o jogador. Devolve false se a conversa foi fechada.
func _esperar_jogador(sequencia: int) -> bool:
	avancar_dica.show()
	var pulso := create_tween().set_loops()
	pulso.tween_property(avancar_dica, "modulate:a", 0.35, 0.6)
	pulso.tween_property(avancar_dica, "modulate:a", 1.0, 0.6)
	_aguardando = true
	await _avancou
	pulso.kill()
	avancar_dica.hide()
	return sequencia == _sequencia

func _tocar_cinematica(com_aparelho: bool) -> void:
	_sequencia += 1
	var sequencia := _sequencia
	var botoes := acoes.get_children()
	for botao: Button in botoes:
		botao.hide()
		botao.disabled = true
	fala.visible_ratio = 0.0
	aparelho.modulate.a = 0.0

	# 1. Faixas de cinema entram e o HUD sai.
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(faixa_topo, "offset_bottom", altura_faixas, duracao_faixas)
	tween.tween_property(faixa_base, "offset_top", -altura_faixas, duracao_faixas)
	tween.tween_property($Faixa, "modulate:a", 0.0, duracao_faixas)
	if not await _passo(tween, sequencia):
		return

	# 2. O morador explica o problema, letra a letra.
	tween = create_tween()
	tween.tween_property(fala, "visible_ratio", 1.0, maxf(0.05, fala.text.length() / letras_por_segundo))
	if not await _passo(tween, sequencia):
		return

	# 3. Só depois do jogador ler, o aparelho entra em ação.
	if com_aparelho:
		if not await _esperar_jogador(sequencia):
			return
		if not await _ativar_aparelho(sequencia, _problema_aberto.opcoes.size()):
			return
		# 4a. As opções viram plantas na prancheta do aparelho.
		painel.hide()
		blueprint.mostrar(_problema_aberto)
		return

	# 4b. Nas outras conversas, os botões aparecem uma por vez.
	tween = create_tween()
	for botao: Button in botoes:
		botao.modulate.a = 0.0
		botao.show()
		tween.tween_property(botao, "modulate:a", 1.0, atraso_entre_opcoes)
	if not await _passo(tween, sequencia):
		return
	for botao: Button in botoes:
		botao.disabled = false
	if not botoes.is_empty():
		(botoes[0] as Button).grab_focus()

func _ativar_aparelho(sequencia: int, solucoes: int) -> bool:
	var largura := ($Cinematica as Control).size.x
	var d := duracao_aparelho
	varredura.position.x = 0.0
	varredura.show()
	var tween := create_tween().set_parallel(true)
	# Flash azul de ativação.
	tween.tween_property(brilho, "color:a", 0.3, d * 0.08)
	tween.tween_property(brilho, "color:a", 0.06, d * 0.3).set_delay(d * 0.08)
	tween.tween_property(brilho, "color:a", 0.0, d * 0.2).set_delay(d * 0.8)
	# Texto do aparelho com reticências animadas.
	tween.tween_property(aparelho, "modulate:a", 1.0, d * 0.1)
	tween.tween_method(_texto_analisando, 0.0, 9.0, d * 0.75)
	# Duas varreduras: ida e volta.
	tween.tween_property(varredura, "position:x", largura, d * 0.4).set_trans(Tween.TRANS_SINE).set_delay(d * 0.05)
	tween.tween_property(varredura, "position:x", 0.0, d * 0.35).set_trans(Tween.TRANS_SINE).set_delay(d * 0.45)
	tween.tween_callback(func() -> void:
		varredura.hide()
		aparelho.text = texto_resultado % solucoes).set_delay(d * 0.8)
	return await _passo(tween, sequencia)

func _texto_analisando(passo: float) -> void:
	aparelho.text = texto_analisando + ".".repeat(int(passo) % 3 + 1)
