extends CanvasLayer

var aviso := ""
@onready var painel: PanelContainer = $MargemDialogo/DialogueBox
@onready var fala: Label = $MargemDialogo/DialogueBox/Coluna/Fala
@onready var acoes: VBoxContainer = $MargemDialogo/DialogueBox/Coluna/DecisionOverlay

func _ready() -> void:
	Events.conversa_iniciada.connect(_abrir)
	Events.conversa_terminada.connect(_fechar)
	Events.dica_pedida.connect(func(texto: String) -> void: fala.text = texto)
	Events.opcao_escolhida.connect(func(_p: ProblemaData, _o: OpcaoData) -> void: Events.conversa_terminada.emit())
	Events.construcao_iniciada.connect(func(_p: ProblemaData, _o: OpcaoData) -> void: Events.conversa_terminada.emit())
	Events.objeto_encontrado.connect(_atualizar)
	Events.parametros_mudaram.connect(_atualizar)
	Events.aviso_mudou.connect(func(texto: String) -> void: aviso = texto; _atualizar())
	_atualizar()

func _atualizar() -> void:
	$Faixa/Linhas/ParamsHUD.text = "Satisfação %d   ·   Equilíbrio %+d   ·   Problemas %d/3" % [GameState.satisfacao, GameState.equilibrio, GameState.resolvidos.size()]
	var objetivo := "Converse com um morador e escolha um problema."
	match GameState.etapa:
		GameState.Etapa.BUSCANDO: objetivo = "Procure %s. Os moradores têm pistas." % GameState.escolhida.objeto
		GameState.Etapa.RETORNANDO: objetivo = "Leve %s de volta para %s." % [GameState.escolhida.objeto, GameState.ativo.morador]
		GameState.Etapa.CONSTRUINDO: objetivo = "A aldeia está construindo a solução."
	$Faixa/Linhas/Objetivo.text = objetivo
	$Rodape/InteractPrompt.text = aviso if aviso else "← →   Andar     ·     E   Conversar     ·     Clique no objeto para recolher"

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
				fala.text = "Olhe o que construímos juntos. Obrigado pela ajuda!"
			else:
				fala.text = morador.relato
				for opcao in morador.opcoes:
					_botao(opcao.descricao, Events.escolha_pedida.emit.bind(opcao))
		GameState.Etapa.BUSCANDO: fala.text = ""
		GameState.Etapa.RETORNANDO:
			if morador == GameState.ativo:
				fala.text = "Você encontrou! Vamos começar a construção?"
				_botao("Entregar " + GameState.escolhida.objeto, Events.entrega_pedida.emit)
			else:
				fala.text = "%s está esperando. Leve o objeto até lá." % GameState.ativo.morador
	_botao("Continuar andando", Events.conversa_terminada.emit)
	acoes.get_child(0).grab_focus()

func _fechar() -> void:
	painel.hide()
	$Rodape.show()
	_atualizar()
