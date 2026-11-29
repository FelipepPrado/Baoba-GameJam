extends Node2D

const OBJETO := preload("res://scenes/objeto_escondido/objeto_escondido.tscn")
const Neto = preload("res://scenes/player/player.gd")
@export var alcance_conversa := 58.0
var _aviso := ""
var proximo: Morador
var interlocutor: Morador
var moradores: Array[Node]
@onready var player: Neto = $Player
## O avô conversa, mas não pede obra: fica fora do grupo "moradores".
@onready var avo: Morador = $Avo
## O avô puxa a primeira conversa uma vez por jogo aberto.
static var avo_apresentou := false

func _ready() -> void:
	EfeitosSonoros.garantir(get_tree())
	moradores = get_tree().get_nodes_in_group("moradores")
	for morador: Morador in moradores:
		for opcao in morador.problema.opcoes:
			var objeto: ObjetoEscondido = OBJETO.instantiate()
			objeto.problema = morador.problema
			objeto.opcao = opcao
			add_child(objeto)
	Events.escolha_pedida.connect(_escolher)
	Events.entrega_pedida.connect(_entregar)
	# Métodos da vila (e não GameState.construir ou lambdas): o Godot desfaz essas
	# conexões quando a vila sai da cena. Ligado direto no GameState, voltar para a
	# vila acusava "already connected".
	Events.puzzle_resolvido.connect(_construir)
	Events.conversa_terminada.connect(_soltar_interlocutor)
	Events.construcao_concluida.connect(_concluir)
	GameState.salvar()
	# Primeira conversa obrigatória: no começo da partida o avô dá a iniciativa.
	if not avo_apresentou and GameState.resolvidos.is_empty() and GameState.etapa == GameState.Etapa.LIVRE:
		avo_apresentou = true
		_iniciar_conversa.call_deferred(avo)

func _physics_process(_delta: float) -> void:
	var perto: Morador = null
	var menor_dist := alcance_conversa + 1.0
	for morador: Morador in moradores + [avo]:
		var dist := absf(player.position.x - morador.position.x)
		if dist <= alcance_conversa and dist < menor_dist:
			menor_dist = dist
			perto = morador
	proximo = perto
	_avisar(_aviso_do_lugar())

## Aviso de interação de quem está perto. "[E]" vira uma tecla desenhada na UI.
func _aviso_do_lugar() -> String:
	if proximo:
		return "[E] Conversar com %s" % proximo.problema.morador
	return ""

func _avisar(texto: String) -> void:
	if texto != _aviso:
		_aviso = texto
		Events.aviso_mudou.emit(texto)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interagir") and proximo and not interlocutor and GameState.etapa not in [GameState.Etapa.MONTANDO, GameState.Etapa.CONSTRUINDO]:
		get_viewport().set_input_as_handled()
		await _iniciar_conversa(proximo)

func _iniciar_conversa(morador: Morador) -> void:
	interlocutor = morador
	await player.aproximar_para_conversa(morador.position.x)
	Events.conversa_iniciada.emit(morador.problema)
	if GameState.etapa == GameState.Etapa.BUSCANDO and morador != avo:
		Events.dica_pedida.emit(morador.dica(GameState.escolhida), morador.pista(GameState.escolhida))

func _escolher(opcao: OpcaoData) -> void:
	if interlocutor:
		GameState.escolher(interlocutor.problema, opcao)

func _entregar() -> void:
	if interlocutor:
		GameState.entregar(interlocutor.problema)

func _construir() -> void:
	GameState.construir()

func _soltar_interlocutor() -> void:
	interlocutor = null

## Logo depois da obra, quem pediu comenta o impacto (a UI mostra o retorno).
## Na última obra, o final só começa quando essa conversa termina.
func _concluir(problema: ProblemaData) -> void:
	for morador: Morador in moradores:
		if morador.problema == problema:
			await _iniciar_conversa(morador)
			break
	if GameState.resolvidos.size() == moradores.size():
		if interlocutor:
			await Events.conversa_terminada
		Transicao.ir_para(get_tree(), "res://scenes/final/final.tscn", 1.2)
