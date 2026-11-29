extends Node

enum Etapa { LIVRE, BUSCANDO, RETORNANDO, MONTANDO, CONSTRUINDO }

const SAVE := "user://progresso.cfg"
const PASTA_PROBLEMAS := "res://resources/problemas/"

var etapa := Etapa.LIVRE
var ativo: ProblemaData
var escolhida: OpcaoData
var resolvidos: Dictionary[String, OpcaoData] = {}
var pistas: Array[String] = []
var satisfacao := 0
var equilibrio := 0

func reiniciar() -> void:
	etapa = Etapa.LIVRE
	ativo = null
	escolhida = null
	resolvidos.clear()
	pistas.clear()
	satisfacao = 0
	equilibrio = 0

func registrar_pista(pista: String) -> void:
	var curta := pista.strip_edges()
	if curta.is_empty() or pistas.has(curta):
		return
	pistas.append(curta)
	salvar()

func escolher(problema: ProblemaData, opcao: OpcaoData) -> void:
	if etapa != Etapa.LIVRE or resolvidos.has(problema.id) or not problema.opcoes.has(opcao):
		return
	ativo = problema
	escolhida = opcao
	etapa = Etapa.BUSCANDO
	pistas.clear()
	salvar()
	Events.opcao_escolhida.emit(ativo, escolhida)

func recolher(problema: ProblemaData, opcao: OpcaoData) -> void:
	if etapa == Etapa.BUSCANDO and problema == ativo and opcao == escolhida:
		etapa = Etapa.RETORNANDO
		pistas.clear()
		salvar()
		Events.objeto_encontrado.emit()

func entregar(morador: ProblemaData) -> void:
	if etapa == Etapa.RETORNANDO and morador == ativo:
		etapa = Etapa.MONTANDO
		Events.puzzle_iniciado.emit(ativo, escolhida)

## Chamado quando o mini puzzle da entrega termina: a aldeia começa a obra.
func construir() -> void:
	if etapa == Etapa.MONTANDO:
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
	pistas.clear()
	salvar()
	Events.parametros_mudaram.emit()
	Events.construcao_concluida.emit(problema)

## ---- Progresso salvo (user://progresso.cfg) ----
## Salvo a cada passo do ciclo. A tela inicial le isto para virar "Continuar".

const NOME_DA_ETAPA := {
	Etapa.LIVRE: "livre",
	Etapa.BUSCANDO: "buscando",
	Etapa.RETORNANDO: "retornando",
	## Fechou o jogo no meio do puzzle ou da animacao: ao voltar, entrega de novo.
	Etapa.MONTANDO: "retornando",
	Etapa.CONSTRUINDO: "retornando",
}

func salvar() -> void:
	var mapa := {}
	for id_problema: String in resolvidos:
		mapa[id_problema] = resolvidos[id_problema].id
	var cfg := ConfigFile.new()
	cfg.set_value("progresso", "etapa", NOME_DA_ETAPA[etapa])
	cfg.set_value("progresso", "ativo", ativo.id if ativo else "")
	cfg.set_value("progresso", "escolhida", escolhida.id if escolhida else "")
	cfg.set_value("progresso", "resolvidos", mapa)
	cfg.set_value("progresso", "pistas", pistas)
	cfg.set_value("progresso", "satisfacao", satisfacao)
	cfg.set_value("progresso", "equilibrio", equilibrio)
	cfg.save(SAVE)

func carregar() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return false
	satisfacao = cfg.get_value("progresso", "satisfacao", 0)
	equilibrio = cfg.get_value("progresso", "equilibrio", 0)
	resolvidos.clear()
	var mapa: Dictionary = cfg.get_value("progresso", "resolvidos", {})
	for id_problema: String in mapa:
		var opcao := opcao_por_id(problema_por_id(id_problema), mapa[id_problema])
		if opcao:
			resolvidos[id_problema] = opcao
	ativo = problema_por_id(cfg.get_value("progresso", "ativo", ""))
	escolhida = opcao_por_id(ativo, cfg.get_value("progresso", "escolhida", ""))
	var nome: String = cfg.get_value("progresso", "etapa", "livre")
	if nome == "buscando":
		etapa = Etapa.BUSCANDO
	elif nome == "retornando":
		etapa = Etapa.RETORNANDO
	else:
		etapa = Etapa.LIVRE
	## Save incoerente (dado apagado, id trocado): comeca a volta do zero, sem travar o jogo.
	if not ativo or not escolhida:
		ativo = null
		escolhida = null
		etapa = Etapa.LIVRE
	pistas.clear()
	if etapa == Etapa.BUSCANDO:
		var salvas: Array = cfg.get_value("progresso", "pistas", [])
		for p in salvas:
			if p is String and not p.is_empty():
				pistas.append(p)
	return true

func tem_progresso() -> bool:
	return FileAccess.file_exists(SAVE)

func limpar_progresso() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))

## Quantos problemas o save tem resolvidos, sem tocar no estado da partida.
func resolvidos_salvos() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return 0
	return (cfg.get_value("progresso", "resolvidos", {}) as Dictionary).size()

func problema_por_id(id: String) -> ProblemaData:
	if id.is_empty():
		return null
	var caminho := PASTA_PROBLEMAS + id + ".tres"
	if not ResourceLoader.exists(caminho):
		return null
	return load(caminho) as ProblemaData

func opcao_por_id(problema: ProblemaData, id: String) -> OpcaoData:
	if problema:
		for opcao in problema.opcoes:
			if opcao.id == id:
				return opcao
	return null
