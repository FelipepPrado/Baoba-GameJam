extends VBoxContainer

@export var limite_equilibrio := 10
@export var satisfacao_minima := 30

func _ready() -> void:
	GameState.limpar_progresso()
	if absi(GameState.equilibrio) <= limite_equilibrio and GameState.satisfacao >= satisfacao_minima:
		%Titulo.text = "Orgulhoso"
		%Fala.text = "“Você aprendeu a escutar as raízes, meu neto. Agora também sabe onde plantar.”"
	elif absi(GameState.equilibrio) <= limite_equilibrio:
		%Titulo.text = "Cauteloso"
		%Fala.text = "“Você manteve o prumo, meu neto — mas a aldeia ainda precisa de coragem para florescer.”"
	elif GameState.equilibrio > 0:
		%Titulo.text = "Preocupado"
		%Fala.text = "“As máquinas já sabem cuidar da terra. Prometa que os nossos filhos também vão saber.”"
	else:
		%Titulo.text = "Decepcionado"
		%Fala.text = "“Eu lhe dei o aparelho porque ainda havia o que aprender. A árvore também cresce, meu neto.”"
	%Rodape.text = "Satisfação %d/%d     ·     Equilíbrio %+d (%s)" % [
		GameState.satisfacao,
		satisfacao_minima,
		GameState.equilibrio,
		_tendencia_equilibrio(),
	]
	_adicionar_resumo_aldeia()
	%Reiniciar.text = "Voltar ao início"
	%Reiniciar.show()
	%Reiniciar.grab_focus()
	%Reiniciar.pressed.connect(func() -> void: Transicao.ir_para(get_tree(), "res://scenes/menu/menu.tscn"))

func _adicionar_resumo_aldeia() -> void:
	if GameState.resolvidos.is_empty():
		return
	var ordem := ["irrigacao", "adubo", "praga"]
	var nomes := {"irrigacao": "Irrigação", "adubo": "Adubo", "praga": "Praga"}
	var cores := {
		"cultural": Color(0.96, 0.82, 0.46),
		"equilibrada": Color(0.72, 0.96, 0.74),
		"extremista": Color(0.46, 0.88, 1.0),
	}
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 3)
	for id in ordem:
		var opcao: OpcaoData = GameState.resolvidos.get(id)
		if not opcao:
			continue
		var linha := Label.new()
		linha.text = "• %s: %s" % [nomes.get(id, id.capitalize()), opcao.descricao]
		linha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		linha.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		linha.add_theme_font_size_override("font_size", 13)
		linha.add_theme_color_override("font_color", cores.get(opcao.id, Color(0.95, 0.95, 0.9)))
		caixa.add_child(linha)
	if caixa.get_child_count() > 0:
		add_child(caixa)
		move_child(caixa, %Rodape.get_index())

func _tendencia_equilibrio() -> String:
	if absi(GameState.equilibrio) <= limite_equilibrio:
		return "Equilibrado"
	if GameState.equilibrio > 0:
		return "Tecnologia"
	return "Tradição"
