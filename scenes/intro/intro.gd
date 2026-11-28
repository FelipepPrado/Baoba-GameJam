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
		Transicao.ir_para(get_tree(), "res://scenes/vila/vila.tscn", 0.8)
