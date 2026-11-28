extends VBoxContainer

func _ready() -> void:
	GameState.reiniciar()
	await get_tree().create_timer(8.0).timeout
	_entrar()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed):
		_entrar()

func _entrar() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/vila/vila.tscn")
