extends CanvasLayer

## As falas que mudam conforme as escolhas ficam em cada OpcaoData
## (resources/problemas/*.tres, grupo "Falas depois da escolha").
const AGRADECIMENTO_PADRAO := "Olhe o que construímos juntos. Obrigado pela ajuda!"
const PREFIXO_NETO := "Neto: "
## Nome que aparece no balão e que afina a voz (efeitos_sonoros.gd); o prefixo acima só marca a linha.
const NOME_NETO := "João"
const PREFIXO_APARELHO := "Aparelho: "
const PROBLEMAS: Array[String] = ["irrigacao", "adubo", "praga"]
const MADEIRA := preload("res://scenes/ui/madeira.tres")
## Amarelo dos títulos e destaques dos menus de madeira.
const COR_ICONE_PAUSA := Color(1.0, 0.84, 0.5)
const TEXTO_CONTINUAR := "Enter · Continuar  »"
const TutorialMovimento := preload("res://scenes/ui/tutorial_movimento.gd")

## Aviso de interação vindo da vila, como "[E] Conversar com Lina":
## cada [..] vira uma tecla desenhada.
var aviso := ""
## Quantas falas o jogador já avançou; depois de algumas, o "continuar" vira só a seta.
static var _avancos := 0
var _em_conversa := false
## Falas da conversa aberta, mostradas uma por vez.
var _falas: Array[String] = []
## Moradores que já contaram o problema: na volta, só repetem o pedido.
var _conversas_ouvidas: Array[String] = []
## Morador que acabou de ter a obra pronta: a próxima conversa com ele é o retorno do impacto.
var _retorno_de := ""
## Somas das melhores opções, para mostrar a satisfação em % e o equilíbrio de -1 a 1.
var _satisfacao_maxima := 1
var _equilibrio_maximo := 1
var _hud_iniciado := false
## No retorno do impacto o HUD fica à mostra, para o jogador ver as barras mudarem.
var _hud_na_conversa := false
@onready var painel: PanelContainer = $MargemDialogo/DialogueBox
@onready var nome_falante: Label = $MargemDialogo/DialogueBox/Coluna/Nome
@onready var fala: Label = $MargemDialogo/DialogueBox/Coluna/Fala
@onready var acoes: VBoxContainer = $MargemDialogo/DialogueBox/Coluna/DecisionOverlay
@onready var params_hud: ParamsHud = $Faixa/Linhas/ParamsHUD
@onready var rodape: HBoxContainer = $Rodape
@onready var prompt: Label = $Rodape/InteractPrompt

@export_group("Diálogo")
## Falas avançadas até o aviso de continuar virar só a seta.
@export var avancos_para_aprender := 3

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
@onready var puzzle_overlay: PuzzleOverlay = $PuzzleOverlay
var _pausa: PausaOverlay
var _botao_pausa: Button
var _cartao_objetivo: PanelContainer
var _painel_objetivo: VBoxContainer
var _ultimo_char_voz := -1
var _problema_aberto: ProblemaData
## Cada conversa nova invalida a sequência anterior.
var _sequencia := 0
var _tween_atual: Tween
var _aguardando := false
signal _avancou

func _ready() -> void:
	_calcular_maximos()
	_montar_botao_pausa()
	_montar_objetivo_hud()
	_montar_tutorial()
	_pausa = PausaOverlay.new()
	add_child(_pausa)
	Events.conversa_iniciada.connect(_abrir)
	blueprint.escolhida.connect(func(opcao: OpcaoData) -> void: Events.escolha_pedida.emit(opcao))
	blueprint.adiada.connect(Events.conversa_terminada.emit)
	Events.conversa_terminada.connect(_fechar)
	Events.dica_pedida.connect(_registrar_dica)
	Events.opcao_escolhida.connect(_on_opcao_escolhida)
	Events.objeto_encontrado.connect(_on_objeto_encontrado)
	Events.puzzle_iniciado.connect(_abrir_puzzle)
	puzzle_overlay.resolvido.connect(Events.puzzle_resolvido.emit)
	Events.construcao_iniciada.connect(func(_p: ProblemaData, _o: OpcaoData) -> void: Events.conversa_terminada.emit())
	Events.construcao_concluida.connect(_on_construcao_concluida)
	Events.parametros_mudaram.connect(_atualizar)
	Events.aviso_mudou.connect(func(texto: String) -> void: aviso = texto; _atualizar_aviso())
	_atualizar()

func _on_opcao_escolhida(_p: ProblemaData, _o: OpcaoData) -> void:
	Events.conversa_terminada.emit()
	params_hud.queue_redraw()
	_atualizar_objetivo()

func _on_objeto_encontrado() -> void:
	params_hud.queue_redraw()
	_atualizar_objetivo()

## Depois da entrega a conversa continua aberta (faixas e zoom) e o aparelho
## mostra o mini puzzle. A obra só começa quando ele termina.
func _abrir_puzzle(problema: ProblemaData, opcao: OpcaoData) -> void:
	_sequencia += 1
	painel.hide()
	puzzle_overlay.mostrar(problema, opcao)

func _on_construcao_concluida(problema: ProblemaData) -> void:
	_retorno_de = problema.id
	_atualizar()

func _registrar_dica(texto: String, pista: String) -> void:
	_falas.assign([texto])
	GameState.registrar_pista(pista)
	_atualizar_objetivo()


func _montar_botao_pausa() -> void:
	_botao_pausa = Button.new()
	_botao_pausa.name = "BotaoPausa"
	_botao_pausa.theme = MADEIRA
	_botao_pausa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_botao_pausa.focus_mode = Control.FOCUS_NONE
	_botao_pausa.anchor_left = 1.0
	_botao_pausa.anchor_right = 1.0
	_botao_pausa.anchor_top = 0.0
	_botao_pausa.anchor_bottom = 0.0
	_botao_pausa.offset_left = -46.0
	_botao_pausa.offset_right = -12.0
	_botao_pausa.offset_top = 10.0
	_botao_pausa.offset_bottom = 36.0
	_botao_pausa.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	for lado in [-4.0, 1.0]:
		var barra := ColorRect.new()
		barra.color = COR_ICONE_PAUSA
		barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		barra.set_anchors_preset(Control.PRESET_CENTER)
		barra.offset_left = lado
		barra.offset_right = lado + 3.0
		barra.offset_top = -5.0
		barra.offset_bottom = 5.0
		_botao_pausa.add_child(barra)
	_botao_pausa.pressed.connect(func() -> void:
		if _pode_pausar() and not _pausa.visible:
			_pausa.abrir()
	)
	add_child(_botao_pausa)


func _montar_objetivo_hud() -> void:
	_cartao_objetivo = PanelContainer.new()
	_cartao_objetivo.name = "CartaoAparelho"
	_cartao_objetivo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_objetivo.theme = ($Faixa as Control).theme
	_cartao_objetivo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_cartao_objetivo.anchor_left = 1.0
	_cartao_objetivo.anchor_right = 1.0
	_cartao_objetivo.anchor_top = 0.0
	_cartao_objetivo.anchor_bottom = 0.0
	_cartao_objetivo.offset_left = -236.0
	_cartao_objetivo.offset_right = -12.0
	_cartao_objetivo.offset_top = 38.0
	_cartao_objetivo.offset_bottom = 38.0
	_cartao_objetivo.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_cartao_objetivo.grow_vertical = Control.GROW_DIRECTION_END

	var estilo := StyleBoxEmpty.new()
	_cartao_objetivo.add_theme_stylebox_override("panel", estilo)
	_cartao_objetivo.hide()
	add_child(_cartao_objetivo)

	_painel_objetivo = VBoxContainer.new()
	_painel_objetivo.name = "ObjetivoHUD"
	_painel_objetivo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel_objetivo.add_theme_constant_override("separation", 2)
	_cartao_objetivo.add_child(_painel_objetivo)


## Mini tutorial de andar, só no começo de uma partida nova e uma vez por jogo aberto.
func _montar_tutorial() -> void:
	if TutorialMovimento.concluido or not GameState.resolvidos.is_empty() or GameState.etapa != GameState.Etapa.LIVRE:
		return
	var tutorial := TutorialMovimento.new()
	tutorial.name = "TutorialMovimento"
	tutorial.theme = rodape.theme
	tutorial.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tutorial.configurar(prompt)
	add_child(tutorial)

func _atualizar_objetivo() -> void:
	if not _painel_objetivo or not _cartao_objetivo:
		return
	for filho in _painel_objetivo.get_children():
		_painel_objetivo.remove_child(filho)
		filho.queue_free()

	match GameState.etapa:
		GameState.Etapa.BUSCANDO:
			if not GameState.escolhida:
				_cartao_objetivo.hide()
				return
			_linha_objetivo(GameState.escolhida.objeto.capitalize(), Color(0.75, 0.93, 1.0), 10, false)
			for p in GameState.pistas:
				_linha_objetivo(p, Color(0.95, 0.94, 0.88), 12, true)
			_cartao_objetivo.show()
		GameState.Etapa.RETORNANDO:
			if not GameState.escolhida or not GameState.ativo:
				_cartao_objetivo.hide()
				return
			_linha_objetivo("%s  »  %s" % [GameState.escolhida.objeto.capitalize(), GameState.ativo.morador], Color(0.66, 0.96, 0.64), 10, false)
			_cartao_objetivo.show()
		_:
			_cartao_objetivo.hide()


func _linha_objetivo(texto: String, cor: Color, tamanho: int, narrativa := false) -> void:
	_painel_objetivo.add_child(_criar_label_objetivo(texto, cor, tamanho, narrativa))


func _criar_label_objetivo(texto: String, cor: Color, tamanho: int, narrativa := false) -> Label:
	var l := Label.new()
	if narrativa:
		l.theme_type_variation = &"Narrativa"
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size = Vector2(216.0, 0.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.06, 0.95))
	l.add_theme_constant_override("outline_size", 3)
	return l

## Comentário sobre a obra pronta mais recente, dito por quem não a construiu.
func _comentario_cruzado(morador_id: String) -> String:
	if GameState.resolvidos.is_empty():
		return ""
	var ultimo: String = GameState.resolvidos.keys().back()
	if ultimo == morador_id:
		return ""
	return GameState.resolvidos[ultimo].comentario_pronto

## Comentário sobre a solução em andamento, dito por quem não pediu a obra.
func _comentario_em_andamento(morador: ProblemaData) -> String:
	if not GameState.escolhida or morador == GameState.ativo:
		return ""
	return GameState.escolhida.comentario_em_andamento

## Junta um comentário antes da fala, separado por uma linha em branco.
func _com_comentario(comentario: String, texto: String) -> String:
	if comentario.is_empty():
		return texto
	return comentario if texto.is_empty() else "%s\n\n%s" % [comentario, texto]

func _calcular_maximos() -> void:
	var satisfacao := 0
	var tecnologia := 0
	var tradicao := 0
	for id in PROBLEMAS:
		var problema := GameState.problema_por_id(id)
		if not problema or problema.opcoes.is_empty():
			continue
		var melhor := -1000
		var mais_tecnologia := 0
		var mais_tradicao := 0
		for opcao in problema.opcoes:
			melhor = maxi(melhor, opcao.satisfacao)
			mais_tecnologia = maxi(mais_tecnologia, opcao.equilibrio)
			mais_tradicao = mini(mais_tradicao, opcao.equilibrio)
		satisfacao += melhor
		tecnologia += mais_tecnologia
		tradicao -= mais_tradicao
	_satisfacao_maxima = maxi(1, satisfacao)
	_equilibrio_maximo = maxi(1, maxi(tecnologia, tradicao))

func _satisfacao_percentual(valor: int) -> int:
	return roundi(100.0 * valor / _satisfacao_maxima)

## Retorno do aparelho sobre o que a obra mudou na aldeia.
func _texto_impacto(opcao: OpcaoData) -> String:
	var balanca := "O equilíbrio entre tradição e tecnologia não mudou."
	var leve := "um pouco " if absi(opcao.equilibrio) <= 4 else ""
	if opcao.equilibrio < 0:
		balanca = "A aldeia pendeu %spara a tradição." % leve
	elif opcao.equilibrio > 0:
		balanca = "A aldeia pendeu %spara a tecnologia." % leve
	return "Impacto na aldeia: satisfação %+d%% (agora %d%%). %s" % [
		_satisfacao_percentual(opcao.satisfacao),
		_satisfacao_percentual(GameState.satisfacao),
		balanca,
	]

func _atualizar() -> void:
	params_hud.mostrar(
		GameState.satisfacao / float(_satisfacao_maxima),
		GameState.equilibrio / float(_equilibrio_maximo),
		not _hud_iniciado,
	)
	_hud_iniciado = true
	_atualizar_objetivo()
	_atualizar_aviso()

## Rodapé: o aviso da vila com as teclas desenhadas no meio do texto.
func _atualizar_aviso() -> void:
	for filho in rodape.get_children():
		if filho != prompt:
			rodape.remove_child(filho)
			filho.queue_free()
	var resto := aviso
	while not resto.is_empty():
		var abre := resto.find("[")
		var fecha := resto.find("]", abre)
		if abre == -1 or fecha == -1:
			_parte_do_aviso(resto, false)
			break
		_parte_do_aviso(resto.left(abre), false)
		_parte_do_aviso(resto.substr(abre + 1, fecha - abre - 1), true)
		resto = resto.substr(fecha + 1)
	rodape.visible = not _em_conversa and not aviso.is_empty()

func _parte_do_aviso(texto: String, tecla: bool) -> void:
	texto = texto.strip_edges()
	if texto.is_empty():
		return
	var parte: Label
	if tecla:
		parte = Label.new()
		parte.theme_type_variation = &"Tecla"
	else:
		parte = prompt.duplicate() as Label
		parte.show()
	parte.text = texto
	rodape.add_child(parte)

func _botao(texto: String, acao: Callable) -> void:
	var botao := Button.new()
	botao.text = texto
	botao.size_flags_horizontal = Control.SIZE_SHRINK_END
	botao.pressed.connect(acao)
	acoes.add_child(botao)

func _abrir(morador: ProblemaData) -> void:
	for filho in acoes.get_children():
		acoes.remove_child(filho)
		filho.queue_free()
	painel.show()
	_em_conversa = true
	rodape.hide()
	_problema_aberto = morador
	_falas.clear()
	# Sem opções é o avô: só conversa e indica o próximo passo.
	if morador.opcoes.is_empty():
		if not _conversas_ouvidas.has(morador.id) and not morador.conversa.is_empty():
			_conversas_ouvidas.append(morador.id)
			_falas.assign(morador.conversa)
		else:
			_falas.append(_conselho_do_avo())
		_hud_na_conversa = false
		_mostrar_fala(_falas[0])
		_botao("Continuar andando", Events.conversa_terminada.emit)
		_tocar_cinematica.call_deferred(false)
		return
	match GameState.etapa:
		GameState.Etapa.LIVRE:
			if GameState.resolvidos.has(morador.id):
				var resolvida: OpcaoData = GameState.resolvidos[morador.id]
				_falas.append(resolvida.agradecimento if not resolvida.agradecimento.is_empty() else AGRADECIMENTO_PADRAO)
				if _retorno_de == morador.id:
					_falas.append(PREFIXO_APARELHO + _texto_impacto(resolvida))
			elif not _conversas_ouvidas.has(morador.id) and not morador.conversa.is_empty():
				_conversas_ouvidas.append(morador.id)
				_falas.assign(morador.conversa)
			else:
				var pedido: String = morador.conversa.back() if not morador.conversa.is_empty() else morador.relato
				_falas.append(_com_comentario(_comentario_cruzado(morador.id), pedido))
		GameState.Etapa.BUSCANDO: _falas.append("")
		GameState.Etapa.RETORNANDO:
			if morador == GameState.ativo:
				_falas.append("Você encontrou! Vamos começar a construção?")
				_botao("Entregar " + GameState.escolhida.objeto, Events.entrega_pedida.emit)
			else:
				_falas.append(_com_comentario(_comentario_em_andamento(morador), "%s está esperando. Leve o objeto até lá." % GameState.ativo.morador))
	_hud_na_conversa = _retorno_de == morador.id
	_retorno_de = ""
	_mostrar_fala(_falas[0])
	var com_aparelho := GameState.etapa == GameState.Etapa.LIVRE and not GameState.resolvidos.has(morador.id)
	if not com_aparelho:
		_botao("Continuar andando", Events.conversa_terminada.emit)
	# Adiado para a dica (emitida logo depois) já estar no texto.
	_tocar_cinematica.call_deferred(com_aparelho)

## O que o avô sugere fazer agora, conforme o andamento da partida.
func _conselho_do_avo() -> String:
	match GameState.etapa:
		GameState.Etapa.BUSCANDO:
			if GameState.escolhida:
				return "Procure o %s pela aldeia. Pergunte aos outros moradores, eles sempre viram alguma coisa. Quando achar, é só clicar nele." % GameState.escolhida.objeto
		GameState.Etapa.RETORNANDO:
			if GameState.ativo:
				return "Você já achou o que precisava. Agora leve até %s." % GameState.ativo.morador
	if GameState.resolvidos.size() >= PROBLEMAS.size():
		return "Você fez tudo o que eu pedi. Estou orgulhoso, meu neto."
	if GameState.resolvidos.is_empty():
		return "Ande pela aldeia e converse com o povo. Quem tem um balão sobre a cabeça precisa de ajuda. Comece por quem você quiser."
	return "Ainda tem gente precisando de você. Procure quem tem um balão sobre a cabeça."

## Mostra uma fala no balão de diálogo. Linhas que começam com "Neto: " são do neto.
func _mostrar_fala(linha: String) -> void:
	if linha.begins_with(PREFIXO_NETO):
		nome_falante.text = NOME_NETO
		fala.text = linha.trim_prefix(PREFIXO_NETO)
	elif linha.begins_with(PREFIXO_APARELHO):
		nome_falante.text = "Aparelho"
		fala.text = linha.trim_prefix(PREFIXO_APARELHO)
	else:
		nome_falante.text = _problema_aberto.morador
		fala.text = linha
	fala.visible_ratio = 0.0

func _fechar() -> void:
	_sequencia += 1
	if _aguardando:
		_aguardando = false
		_avancou.emit()
	painel.hide()
	blueprint.esconder()
	_em_conversa = false
	_atualizar()
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(faixa_topo, "offset_bottom", 0.0, duracao_faixas)
	tween.tween_property(faixa_base, "offset_top", 0.0, duracao_faixas)
	tween.tween_property($Faixa, "modulate:a", 1.0, duracao_faixas)
	if _cartao_objetivo:
		tween.tween_property(_cartao_objetivo, "modulate:a", 1.0, duracao_faixas)
	if _botao_pausa:
		_botao_pausa.mouse_filter = Control.MOUSE_FILTER_STOP
		tween.tween_property(_botao_pausa, "modulate:a", 1.0, duracao_faixas)
	tween.tween_property(aparelho, "modulate:a", 0.0, duracao_faixas)

func _pode_pausar() -> bool:
	return (not _em_conversa and not blueprint.visible and GameState.etapa != GameState.Etapa.CONSTRUINDO) \
		or (puzzle_overlay.visible and GameState.etapa == GameState.Etapa.MONTANDO)

func _eh_atalho_pausa(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		return true
	var tecla := event as InputEventKey
	return tecla != null and tecla.pressed and not tecla.echo and tecla.physical_keycode == KEY_P

func _unhandled_input(event: InputEvent) -> void:
	if _eh_atalho_pausa(event) and _pode_pausar() and not _pausa.visible:
		get_viewport().set_input_as_handled()
		_pausa.abrir()
		return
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
	avancar_dica.modulate.a = 1.0
	var pulso := create_tween().set_loops()
	pulso.tween_property(avancar_dica, "modulate:a", 0.65, 0.6)
	pulso.tween_property(avancar_dica, "modulate:a", 1.0, 0.6)
	_aguardando = true
	await _avancou
	_avancos += 1
	pulso.kill()
	avancar_dica.modulate.a = 0.0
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
	avancar_dica.text = "»" if _avancos >= avancos_para_aprender else TEXTO_CONTINUAR
	avancar_dica.show()

	# 1. Faixas de cinema entram e o HUD sai.
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var altura := _altura_das_faixas()
	tween.tween_property(faixa_topo, "offset_bottom", altura, duracao_faixas)
	tween.tween_property(faixa_base, "offset_top", -altura, duracao_faixas)
	tween.tween_property($Faixa, "modulate:a", 1.0 if _hud_na_conversa else 0.0, duracao_faixas)
	if _cartao_objetivo:
		tween.tween_property(_cartao_objetivo, "modulate:a", 0.0, duracao_faixas)
	if _botao_pausa:
		_botao_pausa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tween.tween_property(_botao_pausa, "modulate:a", 0.0, duracao_faixas)
	if not await _passo(tween, sequencia):
		return

	# 2. O morador explica o problema, letra a letra, uma fala por vez.
	for i in _falas.size():
		_mostrar_fala(_falas[i])
		_ultimo_char_voz = -1
		tween = create_tween()
		tween.tween_method(_revelar_fala, 0.0, 1.0, maxf(0.05, fala.text.length() / letras_por_segundo))
		if not await _passo(tween, sequencia):
			return
		if i < _falas.size() - 1 and not await _esperar_jogador(sequencia):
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

	# 4b. Nas outras conversas, os botões aparecem uma por vez (no lugar do "continuar").
	if not botoes.is_empty():
		avancar_dica.hide()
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

## As faixas de cinema crescem junto com a letra, para o texto do aparelho caber nelas.
func _altura_das_faixas() -> float:
	return maxf(altura_faixas, aparelho.get_combined_minimum_size().y + aparelho.offset_top * 2.0)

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


func _revelar_fala(proporcao: float) -> void:
	fala.visible_ratio = proporcao
	var total := fala.text.length()
	var atual := int(proporcao * total)
	if atual - _ultimo_char_voz >= 4 and atual < total:
		_ultimo_char_voz = atual
		var c := fala.text[atual]
		if c != " " and c != "\n":
			get_tree().call_group("sfx", "tocar_voz", nome_falante.text)
