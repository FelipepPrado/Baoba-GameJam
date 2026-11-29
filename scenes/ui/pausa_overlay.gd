class_name PausaOverlay
extends Control

## Menu de pausa dentro da vila (Esc): permite ajustar som, letra e comandos
## ou voltar ao menu principal sem perder o progresso salvo.

const MENU := "res://scenes/menu/menu.tscn"
const TEMA := preload("res://scenes/ui/aldeia.tres")

var _comandos_valor: Label
var _letra_valor: Label
var _efeitos_valor: Label
var _volume_slider: HSlider
var _volume_valor: Label
var _mudo_btn: Button
var _continuar_btn: Button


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
	painel.custom_minimum_size = Vector2(390, 0)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.11, 0.16, 0.14, 0.96)
	estilo.border_color = Color(0.89, 0.77, 0.5, 0.9)
	estilo.set_border_width_all(2)
	estilo.set_content_margin_all(16)
	painel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)

	var titulo := Label.new()
	titulo.text = "PAUSA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 18)
	titulo.add_theme_color_override("font_color", Color(0.95, 0.82, 0.55))
	col.add_child(titulo)

	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 8)
	col.add_child(grade)

	# Comandos
	grade.add_child(_rotulo("Comandos"))
	var linha_cmd := HBoxContainer.new()
	linha_cmd.add_theme_constant_override("separation", 6)
	var cmd_ant := _botao("<", _mudar_comandos.bind(-1))
	_comandos_valor = _rotulo("")
	_comandos_valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_comandos_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cmd_prox := _botao(">", _mudar_comandos.bind(1))
	linha_cmd.add_child(cmd_ant)
	linha_cmd.add_child(_comandos_valor)
	linha_cmd.add_child(cmd_prox)
	linha_cmd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade.add_child(linha_cmd)

	# Letra
	grade.add_child(_rotulo("Letra"))
	var linha_letra := HBoxContainer.new()
	linha_letra.add_theme_constant_override("separation", 6)
	var letra_ant := _botao("<", _mudar_letra.bind(-1))
	_letra_valor = _rotulo("")
	_letra_valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_letra_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var letra_prox := _botao(">", _mudar_letra.bind(1))
	linha_letra.add_child(letra_ant)
	linha_letra.add_child(_letra_valor)
	linha_letra.add_child(letra_prox)
	linha_letra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade.add_child(linha_letra)

	# Efeitos
	grade.add_child(_rotulo("Efeitos"))
	var linha_fx := HBoxContainer.new()
	linha_fx.add_theme_constant_override("separation", 6)
	var fx_ant := _botao("<", _mudar_efeitos.bind(-1))
	_efeitos_valor = _rotulo("")
	_efeitos_valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_efeitos_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fx_prox := _botao(">", _mudar_efeitos.bind(1))
	linha_fx.add_child(fx_ant)
	linha_fx.add_child(_efeitos_valor)
	linha_fx.add_child(fx_prox)
	linha_fx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade.add_child(linha_fx)

	# Volume
	grade.add_child(_rotulo("Volume"))
	var linha_vol := HBoxContainer.new()
	linha_vol.add_theme_constant_override("separation", 6)
	linha_vol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 1.0
	_volume_slider.step = 0.05
	_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume_slider.value_changed.connect(_mudar_volume)
	_volume_valor = _rotulo("100%")
	_volume_valor.custom_minimum_size = Vector2(54, 0)
	_volume_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha_vol.add_child(_volume_slider)
	linha_vol.add_child(_volume_valor)
	grade.add_child(linha_vol)

	# Mudo
	grade.add_child(_rotulo("Áudio"))
	_mudo_btn = _botao("Som ligado", _alternar_mudo)
	_mudo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade.add_child(_mudo_btn)

	var acoes := HBoxContainer.new()
	acoes.alignment = BoxContainer.ALIGNMENT_CENTER
	acoes.add_theme_constant_override("separation", 10)
	col.add_child(acoes)

	_continuar_btn = _botao("Continuar", fechar)
	var menu_btn := _botao("Menu inicial", _voltar_menu)
	acoes.add_child(_continuar_btn)
	acoes.add_child(menu_btn)
	hide()


func abrir() -> void:
	if visible:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_atualizar()
	show()
	get_tree().paused = true
	get_tree().call_group("sfx", "tocar_foco")
	_continuar_btn.grab_focus()


func fechar() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	get_tree().call_group("sfx", "tocar_foco")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var tecla := event as InputEventKey
	var atalho_p := tecla != null and tecla.pressed and not tecla.echo and tecla.physical_keycode == KEY_P
	if event.is_action_pressed("ui_cancel") or atalho_p:
		get_viewport().set_input_as_handled()
		fechar()


func _atualizar() -> void:
	_comandos_valor.text = Opcoes.NOMES_COMANDOS[Opcoes.comandos]
	_letra_valor.text = Opcoes.NOMES_LETRA[Opcoes.letra]
	_efeitos_valor.text = Opcoes.NOMES_EFEITOS[Opcoes.efeitos]
	_volume_slider.set_value_no_signal(Opcoes.volume)
	_volume_valor.text = "%d%%" % roundi(Opcoes.volume * 100.0)
	_mudo_btn.text = "Som desligado" if Opcoes.mudo else "Som ligado"


func _mudar_comandos(passo: int) -> void:
	var total := Opcoes.NOMES_COMANDOS.size()
	Opcoes.definir_comandos(((Opcoes.comandos + passo + total) % total) as Opcoes.Comandos)
	_atualizar()


func _mudar_letra(passo: int) -> void:
	var total := Opcoes.NOMES_LETRA.size()
	Opcoes.definir_letra(((Opcoes.letra + passo + total) % total) as Opcoes.Letra)
	_atualizar()


func _mudar_efeitos(passo: int) -> void:
	var total := Opcoes.NOMES_EFEITOS.size()
	Opcoes.definir_efeitos(((Opcoes.efeitos + passo + total) % total) as Opcoes.Efeitos)
	_atualizar()


func _mudar_volume(valor: float) -> void:
	Opcoes.definir_volume(valor)
	_atualizar()


func _alternar_mudo() -> void:
	Opcoes.definir_mudo(not Opcoes.mudo)
	_atualizar()


func _voltar_menu() -> void:
	hide()
	get_tree().paused = false
	GameState.salvar()
	Transicao.ir_para(get_tree(), MENU)


func _rotulo(texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 11)
	return l


func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_size_override("font_size", 11)
	b.pressed.connect(acao)
	return b
