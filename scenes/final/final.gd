extends VBoxContainer

@export var limite_equilibrio := 15
@export var satisfacao_minima := 30

func _ready() -> void:
	GameState.limpar_progresso()
	if absi(GameState.equilibrio) <= limite_equilibrio and GameState.satisfacao >= satisfacao_minima:
		%Titulo.text = "Orgulhoso"
		%Fala.text = "“Você aprendeu a escutar as raízes, meu neto. Agora também sabe onde plantar.”"
	elif GameState.equilibrio >= 0:
		%Titulo.text = "Preocupado"
		%Fala.text = "“As máquinas já sabem cuidar da terra. Prometa que os nossos filhos também vão saber.”"
	else:
		%Titulo.text = "Decepcionado"
		%Fala.text = "“Eu lhe dei o aparelho porque ainda havia o que aprender. A árvore também cresce, meu neto.”"
	%Rodape.text = "Satisfação %d     ·     Equilíbrio %+d" % [GameState.satisfacao, GameState.equilibrio]
	%Reiniciar.text = "Voltar ao início"
	%Reiniciar.show()
	%Reiniciar.grab_focus()
	%Reiniciar.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/menu/menu.tscn"))
