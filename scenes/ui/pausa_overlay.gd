class_name PausaOverlay
extends Control

## Menu de pausa dentro da vila (Esc), em madeira como a tela de configurações.
## Volta ao jogo, abre as configurações (por cima, sem sair da vila) ou volta ao menu inicial.

const MENU := "res://scenes/menu/menu.tscn"
const TEMA := preload("res://scenes/ui/aldeia.tres")
const MADEIRA := preload("res://scenes/ui/madeira.tres")
const CONFIGURACOES := preload("res://scenes/configuracoes/configuracoes.tscn")

var _painel: Control
var _continuar_btn: Button
var _configuracoes_btn: Button
var _configuracoes: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = TEMA

	var fundo := ColorRect.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.color = Color(0.03, 0.05, 0.04, 0.72)
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	var painel := PanelContainer.new()
	painel.theme = MADEIRA
	painel.custom_minimum_size = Vector2(260, 0)
	centro.add_child(painel)
	_painel = centro

	var margem := MarginContainer.new()
	for lado in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 22)
	for lado in ["top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 16)
	painel.add_child(margem)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margem.add_child(col)

	var placa := PanelContainer.new()
	placa.theme_type_variation = &"Placa"
	placa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(placa)
	var titulo := Label.new()
	titulo.theme_type_variation = &"Titulo"
	titulo.text = "Pausa"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placa.add_child(titulo)

	_continuar_btn = _botao("Voltar ao jogo", fechar)
	col.add_child(_continuar_btn)
	_configuracoes_btn = _botao("Configurações", _abrir_configuracoes)
	col.add_child(_configuracoes_btn)
	col.add_child(_botao("Menu inicial", _voltar_menu))
	hide()


func abrir() -> void:
	if visible:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel.show()
	show()
	get_tree().paused = true
	get_tree().call_group("sfx", "tocar_foco")
	_continuar_btn.grab_focus()


func fechar() -> void:
	if not visible:
		return
	if _configuracoes:
		_configuracoes.queue_free()
		_configuracoes = null
	hide()
	get_tree().paused = false
	get_tree().call_group("sfx", "tocar_foco")


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _configuracoes:
		return
	var tecla := event as InputEventKey
	var atalho_p := tecla != null and tecla.pressed and not tecla.echo and tecla.physical_keycode == KEY_P
	if event.is_action_pressed("ui_cancel") or atalho_p:
		get_viewport().set_input_as_handled()
		fechar()


func _abrir_configuracoes() -> void:
	_configuracoes = CONFIGURACOES.instantiate()
	_configuracoes.embutida = true
	_configuracoes.fechada.connect(_configuracoes_fechadas)
	_painel.hide()
	add_child(_configuracoes)


func _configuracoes_fechadas() -> void:
	_configuracoes = null
	_painel.show()
	_configuracoes_btn.grab_focus()


func _voltar_menu() -> void:
	hide()
	get_tree().paused = false
	GameState.salvar()
	Transicao.ir_para(get_tree(), MENU)


func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 34)
	b.pressed.connect(acao)
	return b
