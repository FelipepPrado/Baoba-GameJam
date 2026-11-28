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
	%Reiniciar.text = "Voltar ao início"
	%Reiniciar.show()
	%Reiniciar.grab_focus()
	%Reiniciar.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/menu/menu.tscn"))

func _tendencia_equilibrio() -> String:
	if absi(GameState.equilibrio) <= limite_equilibrio:
		return "Equilibrado"
	if GameState.equilibrio > 0:
		return "Tecnologia"
	return "Tradição"
