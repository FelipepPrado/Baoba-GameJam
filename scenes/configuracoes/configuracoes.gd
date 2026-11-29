extends Control

## Tela de configurações: comandos, som e tamanho da letra.
## Os valores e o salvamento ficam em Opcoes (opcoes.gd); aqui só há a interface.

const MENU := "res://scenes/menu/menu.tscn"

func _ready() -> void:
	%ComandosAnterior.pressed.connect(_mudar_comandos.bind(-1))
	%ComandosProximo.pressed.connect(_mudar_comandos.bind(1))
	%LetraAnterior.pressed.connect(_mudar_letra.bind(-1))
	%LetraProxima.pressed.connect(_mudar_letra.bind(1))
	%EfeitosAnterior.pressed.connect(_mudar_efeitos.bind(-1))
	%EfeitosProximo.pressed.connect(_mudar_efeitos.bind(1))
	%Volume.value_changed.connect(_mudar_volume)
	%Mudo.pressed.connect(_alternar_mudo)
	%Voltar.pressed.connect(_voltar)
	_atualizar()
	%ComandosAnterior.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_voltar()

func _atualizar() -> void:
	%ComandosValor.text = Opcoes.NOMES_COMANDOS[Opcoes.comandos]
	%LetraValor.text = Opcoes.NOMES_LETRA[Opcoes.letra]
	%EfeitosValor.text = Opcoes.NOMES_EFEITOS[Opcoes.efeitos]
	%Volume.set_value_no_signal(Opcoes.volume)
	%VolumeValor.text = "%d%%" % roundi(Opcoes.volume * 100.0)
	%Mudo.text = "Som desligado" if Opcoes.mudo else "Som ligado"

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

func _voltar() -> void:
	Transicao.ir_para(get_tree(), MENU)
