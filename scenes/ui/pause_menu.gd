extends CanvasLayer

## Botão de pausa: alterna o jogo pausado/rodando pelo clique ou por Esc (ação "ui_cancel").
## Pausado, mostra um painel com Continuar, Configurações e Menu principal.
## Fica sempre ativo, mesmo com o jogo pausado, porque esta cena tem
## process_mode = PROCESS_MODE_ALWAYS (ver skill godot-2d-architecture).

const VILA := "res://scenes/vila/vila.tscn"
const CONFIGURACOES := "res://scenes/configuracoes/configuracoes.tscn"
const MENU := "res://scenes/menu/menu.tscn"

@export var texto_pausar := "❚❚"
@export var texto_continuar := "▶"

@onready var botao: Button = %Botao
@onready var veu: ColorRect = %Veu
@onready var continuar: Button = %Continuar
@onready var configuracoes: Button = %Configuracoes
@onready var menu_principal: Button = %MenuPrincipal

func _ready() -> void:
	botao.pressed.connect(_alternar)
	continuar.pressed.connect(_alternar)
	configuracoes.pressed.connect(_abrir_configuracoes)
	menu_principal.pressed.connect(_ir_para_menu)
	_atualizar()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_alternar()

func _alternar() -> void:
	get_tree().paused = not get_tree().paused
	_atualizar()

func _atualizar() -> void:
	var pausado := get_tree().paused
	botao.text = texto_continuar if pausado else texto_pausar
	veu.visible = pausado
	if pausado:
		continuar.grab_focus()

func _abrir_configuracoes() -> void:
	Configuracoes.voltar_para = VILA
	get_tree().paused = false
	Transicao.ir_para(get_tree(), CONFIGURACOES)

func _ir_para_menu() -> void:
	get_tree().paused = false
	Transicao.ir_para(get_tree(), MENU)
