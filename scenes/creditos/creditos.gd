extends Control

## Tela de creditos. O texto da equipe e @export: preencha no Inspector,
## em Creditos > Creditos, sem mexer no codigo.

const MENU := "res://scenes/menu/menu.tscn"

@export_multiline var equipe := "Programação — Ana Luiza Soares, Felipe Prado, Vinicius Castro
Design e Arte — Gabriel Sousa, Amanda Coelho
Música e Áudio — Vinicius Castro
Fontes — Silkscreen e Pixelify Sans (SIL OFL)"

func _ready() -> void:
	%Equipe.text = equipe
	%Voltar.pressed.connect(_voltar)
	%Voltar.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_voltar()

func _voltar() -> void:
	Transicao.ir_para(get_tree(), MENU)
