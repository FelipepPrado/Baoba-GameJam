extends ConversaNaCabana

## Final: o avô reage às escolhas diante da cabana. A morte dele fica implícita.
## Rubricas como "(quase sem voz)" não aparecem: só deixam a fala mais lenta.

const CREDITOS := "res://scenes/creditos/creditos.tscn"
const INTRO := "res://scenes/intro/intro.tscn"
const TEMA := preload("res://scenes/ui/aldeia.tres")
const ARQUIVO_FINAIS := "user://finais.cfg"
const TOTAL_FINAIS := 4
const PROBLEMAS_ORDEM: Array[String] = ["irrigacao", "adubo", "praga"]

@export var limite_equilibrio := 13
@export var limite_cauteloso := 6
@export var satisfacao_minima := 30
@export var fase_final: FaseDoCeu = preload("res://resources/ceu/4_noite.tres")
@export var cor_personagens := Color(0.78, 0.82, 0.9, 1.0)

@export_group("Falas")
@export var falas_orgulhoso: Array[String] = [
	"Eu vi o que você fez, meu neto. A água corre, a terra respira e a aldeia está de pé.",
	"Você usou o novo sem soltar as raízes. Foi isso que eu quis te ensinar, e você aprendeu sozinho.",
	"Olhe a Grande Árvore. Ela só alcança o céu porque nunca largou a terra. A aldeia agora é assim.",
	"Agora posso descansar em paz. A Grande Árvore está em boas mãos, e a aldeia também.",
	"Estou orgulhoso de você. Vá, cuide dela.",
]
## Equilíbrio compensado perto de zero (um extremo de cada lado), mas com desgaste na satisfação.
@export var falas_cauteloso: Array[String] = [
	"Você segurou a balança de pé, meu neto, mas compensar um extremo com o outro deixou marcas.",
	"Onde faltou ferramenta, o povo cansou; onde sobrou máquina, o coração da aldeia teve medo.",
	"Uma árvore não cresce puxando para um lado e depois para o outro. Ela cresce para cima porque a raiz e o galho andam juntos.",
	"Continue ouvindo a terra, e deixe o novo crescer a partir dela.",
]
@export var falas_preocupado: Array[String] = [
	"(quase sem voz) Então foi isso... Você escolheu a máquina antes de ouvir a terra.",
	"Eu vi tudo isso uma vez, na história. Foi assim que o mundo antigo caiu.",
	"Uma árvore sem raiz até cresce rápido, meu neto. Mas cai no primeiro vento.",
	"Ainda dá tempo. Volte às raízes, antes que não sobre nada...",
]
@export var falas_decepcionado: Array[String] = [
	"(voz fraca) Você cuidou da aldeia com o coração, e isso não é pouco...",
	"Mas a aldeia ainda sofre. Sem usar o que o mundo antigo nos deixou, como vamos nos salvar dos problemas?",
	"As tradições são raízes, meu neto, mas uma árvore também precisa crescer para o alto.",
	"Raiz que tem medo do céu fica presa no escuro. Prometa que vai aprender mais, antes que seja tarde.",
]

var _resumo_aberto := false


func _ready() -> void:
	_aplicar_noite()
	GameState.limpar_progresso()
	var tipo := _tipo_do_final()
	_aplicar_clima_final(tipo)
	var descobertos := _registrar_final(tipo)
	await tocar(_falas_do_final(tipo))
	_mostrar_resumo(tipo, descobertos)

func _unhandled_input(event: InputEvent) -> void:
	if _resumo_aberto:
		return
	super._unhandled_input(event)


func _aplicar_noite() -> void:
	for camada: CamadaDoCenario in get_tree().get_nodes_in_group(CamadaDoCenario.GRUPO):
		camada.modulate = fase_final.cor(camada.luz)
	avo.modulate = cor_personagens
	neto.modulate = cor_personagens


func _tipo_do_final() -> String:
	if absi(GameState.equilibrio) <= limite_equilibrio and GameState.satisfacao >= satisfacao_minima:
		return "orgulhoso"
	if absi(GameState.equilibrio) <= limite_cauteloso:
		return "cauteloso"
	if GameState.equilibrio > 0:
		return "preocupado"
	return "decepcionado"


func _falas_do_final(tipo: String) -> Array[String]:
	match tipo:
		"orgulhoso": return falas_orgulhoso
		"cauteloso": return falas_cauteloso
		"preocupado": return falas_preocupado
		_: return falas_decepcionado


func _aplicar_clima_final(tipo: String) -> void:
	var luz := CanvasModulate.new()
	match tipo:
		"orgulhoso": luz.color = Color(1.04, 0.96, 0.84)
		"cauteloso": luz.color = Color(0.92, 0.92, 0.96)
		"preocupado": luz.color = Color(0.76, 0.86, 0.98)
		_: luz.color = Color(0.88, 0.78, 0.70)
	add_child(luz)


func _registrar_final(tipo: String) -> int:
	var cfg := ConfigFile.new()
	cfg.load(ARQUIVO_FINAIS)
	cfg.set_value("finais", tipo, true)
	cfg.save(ARQUIVO_FINAIS)
	var total := 0
	for chave in ["orgulhoso", "cauteloso", "preocupado", "decepcionado"]:
		if cfg.get_value("finais", chave, false):
			total += 1
	return total


func _titulo_do_final(tipo: String) -> String:
	match tipo:
		"orgulhoso": return "Final: Orgulhoso"
		"cauteloso": return "Final: Cauteloso"
		"preocupado": return "Final: Preocupado"
		_: return "Final: Decepcionado"


func _cor_do_final(tipo: String) -> Color:
	match tipo:
		"orgulhoso": return Color(0.72, 0.96, 0.56)
		"cauteloso": return Color(0.95, 0.86, 0.55)
		"preocupado": return Color(0.45, 0.85, 1.0)
		_: return Color(0.94, 0.66, 0.42)


func _rotulo_equilibrio(tipo: String) -> String:
	match tipo:
		"orgulhoso": return "Em harmonia"
		"cauteloso": return "Extremos compensados"
		"preocupado": return "Pendeu para a tecnologia"
		_: return "Pendeu para a tradição"


func _satisfacao_percentual() -> int:
	var maxima := 0
	for id_prob in PROBLEMAS_ORDEM:
		var prob := GameState.problema_por_id(id_prob)
		if not prob or prob.opcoes.is_empty():
			continue
		var melhor := -1000
		for opc in prob.opcoes:
			melhor = maxi(melhor, opc.satisfacao)
		maxima += melhor
	return roundi(100.0 * GameState.satisfacao / float(maxi(1, maxima)))


func _mostrar_resumo(tipo: String, descobertos: int) -> void:
	_resumo_aberto = true
	var camada := CanvasLayer.new()
	camada.layer = 10
	add_child(camada)

	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.theme = TEMA
	raiz.modulate.a = 0.0
	camada.add_child(raiz)

	var fundo := ColorRect.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.color = Color(0.03, 0.05, 0.04, 0.78)
	raiz.add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(460, 0)
	# Placa de madeira, como a pausa e o HUD; o título leva a cor do final.
	var estilo := (MADEIRA.get_stylebox("panel", "PanelContainer") as StyleBoxFlat).duplicate() as StyleBoxFlat
	estilo.set_content_margin_all(18)
	painel.add_theme_stylebox_override("panel", estilo)
	painel.theme = MADEIRA
	centro.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	painel.add_child(col)

	var titulo := Label.new()
	titulo.theme_type_variation = &"Titulo"
	titulo.text = _titulo_do_final(tipo)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 16)
	titulo.add_theme_color_override("font_color", _cor_do_final(tipo))
	col.add_child(titulo)

	var sub := Label.new()
	sub.text = "%d de %d finais descobertos" % [descobertos, TOTAL_FINAIS]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", Color(0.84, 0.88, 0.80))
	col.add_child(sub)

	var escolhas_box := VBoxContainer.new()
	escolhas_box.add_theme_constant_override("separation", 4)
	col.add_child(escolhas_box)

	for id_prob in PROBLEMAS_ORDEM:
		var prob := GameState.problema_por_id(id_prob)
		var opc: OpcaoData = GameState.resolvidos.get(id_prob)
		if prob and opc:
			var l := Label.new()
			l.theme_type_variation = &"Narrativa"
			l.text = "· %s: %s" % [prob.morador, opc.descricao]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", 13)
			escolhas_box.add_child(l)

	var stats := Label.new()
	stats.text = "Satisfação: %d%%  ·  %s" % [_satisfacao_percentual(), _rotulo_equilibrio(tipo)]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.add_theme_font_size_override("font_size", 12)
	stats.add_theme_color_override("font_color", Color(0.95, 0.82, 0.55))
	col.add_child(stats)

	var botoes := HBoxContainer.new()
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 12)
	col.add_child(botoes)

	var btn_creditos := Button.new()
	btn_creditos.text = "Ver créditos"
	btn_creditos.add_theme_font_size_override("font_size", 11)
	btn_creditos.pressed.connect(func() -> void: Transicao.ir_para(get_tree(), CREDITOS, 1.0))
	botoes.add_child(btn_creditos)

	var btn_jogar := Button.new()
	btn_jogar.text = "Jogar novamente"
	btn_jogar.add_theme_font_size_override("font_size", 11)
	btn_jogar.pressed.connect(func() -> void:
		GameState.reiniciar()
		GameState.limpar_progresso()
		Transicao.ir_para(get_tree(), INTRO, 0.8)
	)
	botoes.add_child(btn_jogar)

	var tween := create_tween()
	tween.tween_property(raiz, "modulate:a", 1.0, 0.6)
	await tween.finished
	btn_creditos.grab_focus()
