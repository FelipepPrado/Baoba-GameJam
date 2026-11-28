class_name CasaDoAvo
extends Area2D

const TEMA_UI := preload("res://scenes/ui/aldeia.tres")

## Marco do avô na aldeia: clique (ou aperte E perto) para ouvir um retorno pelo aparelho auricular.
@export var textura: Texture2D
@export var alcance_tecla := 46.0

var _tempo := 0.0
var _em_conversa := false
var _cooldown := false
var _player: Node2D
var _balao_ativo: Label
@onready var visual: Sprite2D = $Visual

func _ready() -> void:
	if textura:
		visual.texture = textura
	else:
		visual.hide()
	_player = get_parent().get_node_or_null("Player") as Node2D
	Events.conversa_iniciada.connect(func(_p: ProblemaData) -> void: _em_conversa = true)
	Events.conversa_terminada.connect(func() -> void: _em_conversa = false)
	mouse_entered.connect(func() -> void: modulate = Color(1.15, 1.18, 1.22, 1.0))
	mouse_exited.connect(func() -> void: modulate = Color.WHITE)

func _process(delta: float) -> void:
	_tempo += delta
	if not textura:
		queue_redraw()

func _draw() -> void:
	if textura:
		return
	var pulso := 0.72 + 0.28 * sin(_tempo * 3.0)
	# Poste de madeira simples com a lanterna azul do aparelho do avô.
	draw_rect(Rect2(-2.0, -28.0, 4.0, 28.0), Color(0.42, 0.28, 0.18))
	draw_rect(Rect2(-2.0, -28.0, 12.0, 3.0), Color(0.48, 0.32, 0.20))
	draw_line(Vector2(8.0, -25.0), Vector2(8.0, -21.0), Color(0.75, 0.72, 0.65), 1.0)
	draw_circle(Vector2(8.0, -18.0), 8.5 * pulso, Color(0.32, 0.76, 1.0, 0.18 * pulso))
	draw_rect(Rect2(5.0, -21.0, 6.0, 7.0), Color(0.28, 0.68, 0.96, 0.92))
	draw_rect(Rect2(6.5, -19.5, 3.0, 4.0), Color(0.78, 0.96, 1.0, 0.98))

func _unhandled_input(event: InputEvent) -> void:
	if _em_conversa or _cooldown or not _player:
		return
	if GameState.etapa == GameState.Etapa.CONSTRUINDO:
		return
	if event.is_action_pressed("interagir") and absf(_player.position.x - position.x) <= alcance_tecla:
		get_viewport().set_input_as_handled()
		_falar()

func _input_event(viewport: Viewport, event: InputEvent, _forma: int) -> void:
	if _em_conversa or _cooldown:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		viewport.set_input_as_handled()
		_falar()

func _fala_do_avo() -> String:
	var feitos := GameState.resolvidos.size()
	if feitos == 0:
		return "Avô: “Ouça os moradores primeiro, meu neto. O aparelho mostra caminhos, mas quem escolhe é você.”"
	if GameState.equilibrio > 6:
		return "Avô: “Rápido como no velho mundo... só não deixe a aldeia esquecer o toque da terra.”"
	if GameState.equilibrio < -6:
		return "Avô: “O saber da aldeia é forte, mas não tenha medo de usar uma boa ferramenta quando ajudar.”"
	return "Avô: “Assim mesmo — a técnica servindo às raízes. Continue escutando a aldeia.”"

func _falar() -> void:
	_cooldown = true
	get_tree().call_group("sfx", "tocar_dica")
	if is_instance_valid(_balao_ativo):
		_balao_ativo.queue_free()

	var aviso := Label.new()
	aviso.theme = TEMA_UI
	aviso.text = _fala_do_avo()
	aviso.z_index = 12
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_size_override("font_size", 10)
	aviso.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	aviso.add_theme_color_override("font_outline_color", Color(0.06, 0.14, 0.22, 0.95))
	aviso.add_theme_constant_override("outline_size", 3)
	aviso.position = Vector2(-105.0, -68.0)
	aviso.custom_minimum_size = Vector2(210.0, 0.0)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(aviso)
	_balao_ativo = aviso

	var anim := create_tween().set_parallel(true)
	anim.tween_property(aviso, "position:y", aviso.position.y - 12.0, 3.6)
	anim.tween_property(aviso, "modulate:a", 0.0, 1.0).set_delay(2.8)
	anim.finished.connect(func() -> void:
		if is_instance_valid(aviso):
			aviso.queue_free()
	)
	await get_tree().create_timer(1.5).timeout
	_cooldown = false
