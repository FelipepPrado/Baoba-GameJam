extends Node

enum Etapa { LIVRE, BUSCANDO, RETORNANDO, CONSTRUINDO }

var etapa := Etapa.LIVRE
var ativo: ProblemaData
var escolhida: OpcaoData
var resolvidos: Dictionary[String, OpcaoData] = {}
var satisfacao := 0
var equilibrio := 0

func reiniciar() -> void:
	etapa = Etapa.LIVRE
	ativo = null
	escolhida = null
	resolvidos.clear()
	satisfacao = 0
	equilibrio = 0

func escolher(problema: ProblemaData, opcao: OpcaoData) -> void:
	if etapa != Etapa.LIVRE or resolvidos.has(problema.id) or not problema.opcoes.has(opcao):
		return
	ativo = problema
	escolhida = opcao
	etapa = Etapa.BUSCANDO
	Events.opcao_escolhida.emit(ativo, escolhida)

func recolher(problema: ProblemaData, opcao: OpcaoData) -> void:
	if etapa == Etapa.BUSCANDO and problema == ativo and opcao == escolhida:
		etapa = Etapa.RETORNANDO
		Events.objeto_encontrado.emit()

func entregar(morador: ProblemaData) -> void:
	if etapa == Etapa.RETORNANDO and morador == ativo:
		etapa = Etapa.CONSTRUINDO
		Events.construcao_iniciada.emit(ativo, escolhida)

func aplicar_resultado(problema: ProblemaData) -> void:
	if etapa != Etapa.CONSTRUINDO or problema != ativo:
		return
	resolvidos[problema.id] = escolhida
	satisfacao += escolhida.satisfacao
	equilibrio += escolhida.equilibrio
	ativo = null
	escolhida = null
	etapa = Etapa.LIVRE
	Events.parametros_mudaram.emit()
	Events.construcao_concluida.emit(problema)
