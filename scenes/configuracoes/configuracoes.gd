extends Control

## Tela de configurações, em abas: comandos, som e tamanho da letra.
## Os valores e o salvamento ficam em Opcoes (opcoes.gd); aqui só há a interface.

signal fechada

const MENU := "res://scenes/menu/menu.tscn"

## Aberta por cima da pausa: sem paisagem de fundo, e o X só fecha esta tela.
var embutida := false

@onready var _abas: Array[Button] = [%AbaComandos, %AbaSom, %AbaLetra, %AbaEfeitos]
@onready var _conteudos: Array[Control] = [%ConteudoComandos, %ConteudoSom, %ConteudoLetra, %ConteudoEfeitos]

func _ready() -> void:
	$Paisagem.visible = not embutida
	%Fechar.pressed.connect(_voltar)
	for i in _abas.size():
		_abas[i].pressed.connect(_mostrar_aba.bind(i))
	%EsquemaSetas.pressed.connect(_escolher_esquema.bind(Opcoes.Comandos.SETAS))
	%EsquemaWasd.pressed.connect(_escolher_esquema.bind(Opcoes.Comandos.WASD))
	%LetraAnterior.pressed.connect(_mudar_letra.bind(-1))
	%LetraProxima.pressed.connect(_mudar_letra.bind(1))
	%EfeitosAnterior.pressed.connect(_mudar_efeitos.bind(-1))
	%EfeitosProximo.pressed.connect(_mudar_efeitos.bind(1))
	%Volume.value_changed.connect(_mudar_volume)
	%VolumeMusica.value_changed.connect(func(v: float) -> void:
		Opcoes.definir_volume_musica(v)
		_atualizar())
	%VolumeEfeitos.value_changed.connect(func(v: float) -> void:
		Opcoes.definir_volume_efeitos(v)
		_atualizar())
	%Mudo.pressed.connect(_alternar_mudo)
	%TeclaInteragir.add_child(_tecla("E"))
	%TeclaPegar.add_child(_tecla("Clique", 56.0))
	_mostrar_aba(0)
	_atualizar()
	%AbaComandos.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_voltar()

func _mostrar_aba(indice: int) -> void:
	for i in _conteudos.size():
		_conteudos[i].visible = i == indice

func _escolher_esquema(esquema: Opcoes.Comandos) -> void:
	Opcoes.definir_comandos(esquema)
	_atualizar()

func _atualizar() -> void:
	%EsquemaSetas.button_pressed = Opcoes.comandos == Opcoes.Comandos.SETAS
	%EsquemaWasd.button_pressed = Opcoes.comandos == Opcoes.Comandos.WASD
	_atualizar_teclas_andar()
	%LetraValor.text = Opcoes.NOMES_LETRA[Opcoes.letra]
	%EfeitosValor.text = Opcoes.NOMES_EFEITOS[Opcoes.efeitos]
	%Volume.set_value_no_signal(Opcoes.volume)
	%VolumeValor.text = "%d%%" % roundi(Opcoes.volume * 100.0)
	%VolumeMusica.set_value_no_signal(Opcoes.volume_musica)
	%VolumeMusicaValor.text = "%d%%" % roundi(Opcoes.volume_musica * 100.0)
	%VolumeEfeitos.set_value_no_signal(Opcoes.volume_efeitos)
	%VolumeEfeitosValor.text = "%d%%" % roundi(Opcoes.volume_efeitos * 100.0)
	%Mudo.text = "Som desligado" if Opcoes.mudo else "Som ligado"

## Mostra só as teclas do esquema ativo: setas OU WASD, nunca os dois juntos.
func _atualizar_teclas_andar() -> void:
	var caixa: HBoxContainer = %TeclasAndar
	for filho in caixa.get_children():
		filho.queue_free()
	var textos := ["<", ">"] if Opcoes.comandos == Opcoes.Comandos.SETAS else ["A", "D"]
	for texto in textos:
		caixa.add_child(_tecla(texto))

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

func _voltar() -> void:
	if embutida:
		fechada.emit()
		queue_free()
		return
	Transicao.ir_para(get_tree(), MENU)

## Tecla desenhada com o mesmo estilo dos botões do tema, com a letra (ou seta) ao centro.
func _tecla(texto: String, largura: float = 28.0) -> Control:
	var caixa := PanelContainer.new()
	caixa.custom_minimum_size = Vector2(largura, 28.0)
	caixa.add_theme_stylebox_override("panel", %Painel.get_theme_stylebox("normal", "Button"))
	var rotulo := Label.new()
	rotulo.theme_type_variation = &"Tecla"
	rotulo.text = texto
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotulo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	caixa.add_child(rotulo)
	return caixa
