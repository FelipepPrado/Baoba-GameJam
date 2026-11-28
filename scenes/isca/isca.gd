class_name Isca
extends Area2D

enum Tipo { MOITA, VASO, CESTO }

const FALAS_PADRAO := {
	Tipo.MOITA: [
		"Só um sapo assustado...",
		"Nada aqui, só folhas secas.",
		"Um grilo pulou para longe!",
	],
	Tipo.VASO: [
		"Vazio — só cheiro de barro úmido.",
		"Um besouro saiu correndo!",
		"Só algumas pedrinhas no fundo.",
	],
	Tipo.CESTO: [
		"Apenas palha e gravetos.",
		"Nada útil por aqui.",
		"Só sementes guardadas para a próxima safra.",
	],
}

@export var tipo: Tipo = Tipo.MOITA
@export var textura: Texture2D
@export var mensagem := ""

var _em_conversa := false
var _cooldown := false
var _indice_fala := 0
var _jogador_perto := false
var _player: Node2D
var _tween: Tween
@onready var visual: Sprite2D = $Visual
@onready var particulas: CPUParticles2D = $Particulas

func _ready() -> void:
	if textura:
		visual.texture = textura
	else:
		visual.hide()
	_player = get_parent().get_node_or_null("Player") as Node2D
	_configurar_particulas()
	Events.conversa_iniciada.connect(func(_p: ProblemaData) -> void: _em_conversa = true)
	Events.conversa_terminada.connect(func() -> void: _em_conversa = false)
	mouse_entered.connect(func() -> void: modulate = Color(1.12, 1.12, 1.12, 1.0))
	mouse_exited.connect(func() -> void: modulate = Color.WHITE)

func _physics_process(_delta: float) -> void:
	if not _player:
		return
	var perto := absf(_player.position.x - position.x) <= 20.0
	if perto and not _jogador_perto and not _cooldown:
		_tremer(0.08)
	_jogador_perto = perto

func _configurar_particulas() -> void:
	match tipo:
		Tipo.MOITA: particulas.color = Color(0.45, 0.72, 0.34, 0.95)
		Tipo.VASO: particulas.color = Color(0.78, 0.56, 0.42, 0.9)
		Tipo.CESTO: particulas.color = Color(0.88, 0.76, 0.44, 0.95)

func _draw() -> void:
	if textura:
		return
	match tipo:
		Tipo.MOITA:
			draw_circle(Vector2(-7.0, -5.0), 7.0, Color(0.22, 0.42, 0.22))
			draw_circle(Vector2(6.0, -5.0), 6.5, Color(0.24, 0.46, 0.24))
			draw_circle(Vector2(0.0, -9.0), 8.0, Color(0.30, 0.55, 0.28))
			draw_circle(Vector2(-2.0, -11.0), 3.0, Color(0.44, 0.68, 0.34))
		Tipo.VASO:
			draw_rect(Rect2(-6.0, -12.0, 12.0, 12.0), Color(0.64, 0.38, 0.24))
			draw_rect(Rect2(-8.0, -14.0, 16.0, 3.0), Color(0.76, 0.48, 0.32))
			draw_rect(Rect2(-5.0, -8.0, 10.0, 2.0), Color(0.48, 0.26, 0.16))
		Tipo.CESTO:
			draw_rect(Rect2(-8.0, -10.0, 16.0, 10.0), Color(0.74, 0.58, 0.30))
			draw_rect(Rect2(-9.0, -12.0, 18.0, 3.0), Color(0.84, 0.68, 0.38))
			draw_line(Vector2(-8.0, -6.0), Vector2(8.0, -6.0), Color(0.56, 0.42, 0.20), 1.0)
			draw_line(Vector2(-8.0, -3.0), Vector2(8.0, -3.0), Color(0.56, 0.42, 0.20), 1.0)

func _input_event(viewport: Viewport, event: InputEvent, _forma: int) -> void:
	if _em_conversa or _cooldown:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		viewport.set_input_as_handled()
		_investigar()

func _tremer(angulo: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "rotation", angulo, 0.06)
	_tween.tween_property(self, "rotation", -angulo, 0.08)
	_tween.tween_property(self, "rotation", 0.0, 0.07)

func _investigar() -> void:
	_cooldown = true
	_tremer(0.16)
	get_tree().call_group("sfx", "tocar_isca")
	particulas.restart()
	particulas.emitting = true
	_mostrar_balao()
	await get_tree().create_timer(1.2).timeout
	_cooldown = false

func _mostrar_balao() -> void:
	var texto := mensagem
	if texto.is_empty():
		var lista: Array = FALAS_PADRAO.get(tipo, ["Nada por aqui."])
		texto = str(lista[_indice_fala % lista.size()])
		_indice_fala += 1

	var aviso := Label.new()
	aviso.text = texto
	aviso.z_index = 10
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_size_override("font_size", 10)
	aviso.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88))
	aviso.add_theme_color_override("font_outline_color", Color(0.10, 0.12, 0.10, 0.92))
	aviso.add_theme_constant_override("outline_size", 3)
	aviso.position = Vector2(-70.0, -34.0)
	aviso.custom_minimum_size = Vector2(140.0, 0.0)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(aviso)

	var anim := create_tween().set_parallel(true)
	anim.tween_property(aviso, "position:y", aviso.position.y - 16.0, 1.5)
	anim.tween_property(aviso, "modulate:a", 0.0, 1.5).set_delay(0.45)
	anim.finished.connect(aviso.queue_free)
