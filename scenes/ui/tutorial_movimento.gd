extends HBoxContainer

## Mini tutorial do começo da partida: mostra as teclas de andar do esquema
## escolhido nas configurações (A / D ou setas), no mesmo estilo das teclas do rodapé.
## Cada tecla acende quando o jogador a usa; com as duas usadas, o aviso some.
## Aparece uma vez por jogo aberto e se esconde durante as conversas.

## A UI só cria o tutorial enquanto isto for falso.
static var concluido := false

@export var texto := "Andar"
@export var cor_usada := Color(0.62, 1.0, 0.6)
@export_range(0.0, 3.0, 0.05) var atraso_entrada: float = 0.6

var _modelo_texto: Label
var _teclas: Array[Label] = []
var _usadas: Array[bool] = [false, false]
var _esquema := -1
var _saindo := false


## `modelo` é o rótulo do rodapé: o texto do tutorial copia o estilo dele.
func configurar(modelo: Label) -> void:
	_modelo_texto = modelo


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 5)
	# Centro de baixo, logo acima do rodapé de interação.
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_top = -34.0
	offset_bottom = -34.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	modulate.a = 0.0
	Events.conversa_iniciada.connect(func(_p: ProblemaData) -> void: hide())
	Events.conversa_terminada.connect(func() -> void: visible = not _saindo)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4).set_delay(atraso_entrada)


func _process(_delta: float) -> void:
	if Opcoes.comandos != _esquema:
		_esquema = Opcoes.comandos
		_montar()
	if not visible or _saindo:
		return
	var esquerda := (Opcoes.usa_setas() and Input.is_action_pressed("ui_left")) \
		or (Opcoes.usa_wasd() and Input.is_physical_key_pressed(KEY_A))
	var direita := (Opcoes.usa_setas() and Input.is_action_pressed("ui_right")) \
		or (Opcoes.usa_wasd() and Input.is_physical_key_pressed(KEY_D))
	if esquerda:
		_marcar(0)
	if direita:
		_marcar(1)
	if _usadas[0] and _usadas[1]:
		_concluir()


## Mostra só as teclas do esquema ativo, como na tela de configurações.
func _montar() -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_teclas.clear()
	var textos: Array[String] = ["A", "D"]
	if Opcoes.usa_setas():
		textos = ["<", ">"]
	for i in textos.size():
		var tecla := Label.new()
		tecla.theme_type_variation = &"Tecla"
		tecla.text = textos[i]
		if _usadas[i]:
			tecla.modulate = cor_usada
		add_child(tecla)
		_teclas.append(tecla)
	var rotulo: Label = _modelo_texto.duplicate() if _modelo_texto else Label.new()
	rotulo.show()
	rotulo.text = texto
	add_child(rotulo)


func _marcar(indice: int) -> void:
	if _usadas[indice]:
		return
	_usadas[indice] = true
	var tecla := _teclas[indice]
	tecla.pivot_offset = tecla.size / 2.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(tecla, "modulate", cor_usada, 0.15)
	tween.tween_property(tecla, "scale", Vector2.ONE, 0.25).from(Vector2(1.3, 1.3)) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _concluir() -> void:
	_saindo = true
	concluido = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4).set_delay(0.6)
	tween.finished.connect(queue_free)
