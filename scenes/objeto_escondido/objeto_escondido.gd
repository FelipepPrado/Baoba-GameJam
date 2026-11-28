class_name ObjetoEscondido
extends Area2D

var problema: ProblemaData
var opcao: OpcaoData
var em_conversa := false

func _ready() -> void:
	position = opcao.posicao
	$Visual.texture = opcao.textura
	Events.opcao_escolhida.connect(_ativar)
	Events.objeto_encontrado.connect(hide)
	Events.conversa_iniciada.connect(func(_p: ProblemaData) -> void: em_conversa = true)
	Events.conversa_terminada.connect(func() -> void: em_conversa = false)
	## Partida continuada no meio de uma busca: o objeto da escolha volta a aparecer.
	if GameState.etapa == GameState.Etapa.BUSCANDO:
		_ativar(GameState.ativo, GameState.escolhida)

func _ativar(iniciado: ProblemaData, escolha: OpcaoData) -> void:
	visible = problema == iniciado and opcao == escolha

func _input_event(viewport: Viewport, event: InputEvent, _forma: int) -> void:
	if visible and not em_conversa and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			viewport.set_input_as_handled()
			GameState.recolher(problema, opcao)
