extends Node2D

const OBJETO := preload("res://scenes/objeto_escondido/objeto_escondido.tscn")
@export var alcance_conversa := 58.0
var proximo: Morador
var interlocutor: Morador
var moradores: Array[Node]
@onready var player: CharacterBody2D = $Player

func _ready() -> void:
	moradores = get_tree().get_nodes_in_group("moradores")
	for morador: Morador in moradores:
		for opcao in morador.problema.opcoes:
			var objeto: ObjetoEscondido = OBJETO.instantiate()
			objeto.problema = morador.problema
			objeto.opcao = opcao
			add_child(objeto)
	Events.escolha_pedida.connect(_escolher)
	Events.entrega_pedida.connect(_entregar)
	Events.puzzle_resolvido.connect(GameState.construir)
	Events.conversa_terminada.connect(func() -> void: interlocutor = null)
	Events.construcao_concluida.connect(_concluir)
	GameState.salvar()

func _physics_process(_delta: float) -> void:
	var perto: Morador = null
	for morador: Morador in moradores:
		if absf(player.position.x - morador.position.x) <= alcance_conversa:
			perto = morador
			break
	if proximo != perto:
		proximo = perto
		Events.aviso_mudou.emit("E   Conversar com %s" % perto.problema.morador if perto else "")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interagir") and proximo and not interlocutor and GameState.etapa not in [GameState.Etapa.MONTANDO, GameState.Etapa.CONSTRUINDO]:
		get_viewport().set_input_as_handled()
		interlocutor = proximo
		Events.conversa_iniciada.emit(interlocutor.problema)
		if GameState.etapa == GameState.Etapa.BUSCANDO:
			Events.dica_pedida.emit(interlocutor.dica(GameState.escolhida), interlocutor.pista(GameState.escolhida))

func _escolher(opcao: OpcaoData) -> void:
	if interlocutor:
		GameState.escolher(interlocutor.problema, opcao)

func _entregar() -> void:
	if interlocutor:
		GameState.entregar(interlocutor.problema)

## Logo depois da obra, quem pediu comenta o impacto (a UI mostra o retorno).
## Na última obra, o final só começa quando essa conversa termina.
func _concluir(problema: ProblemaData) -> void:
	for morador: Morador in moradores:
		if morador.problema == problema:
			interlocutor = morador
			Events.conversa_iniciada.emit(problema)
			break
	if GameState.resolvidos.size() == moradores.size():
		if interlocutor:
			await Events.conversa_terminada
		Transicao.ir_para(get_tree(), "res://scenes/final/final.tscn", 1.2)
