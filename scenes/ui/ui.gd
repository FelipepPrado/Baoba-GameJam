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

func _ready() -> void:
	Events.conversa_iniciada.connect(_abrir)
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

func _atualizar() -> void:
	$Faixa/Linhas/ParamsHUD.text = "Satisfação %d   ·   Equilíbrio %+d   ·   Problemas %d/3" % [GameState.satisfacao, GameState.equilibrio, GameState.resolvidos.size()]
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
	_atualizar()
