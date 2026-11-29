class_name Isca
extends Area2D

const TEMA_UI := preload("res://scenes/ui/aldeia.tres")

enum Tipo { MOITA, VASO, CESTO, PLACA, CARCACA, POSTE }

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
	Tipo.PLACA: [
		"Metal corroído do velho mundo. Quase não dá para ler as letras.",
		"As raízes já atravessaram a base desta placa.",
	],
	Tipo.CARCACA: [
		"Um aparelho quebrado do velho mundo, coberto de musgo.",
		"A tela rachada só reflete a copa da Grande Árvore agora.",
	],
	Tipo.POSTE: [
		"Um poste antigo de cabos partidos. Os pássaros gostam dele.",
		"Ainda tem fios de cobre pendurados, mas o silêncio venceu.",
	],
}

@export var tipo: Tipo = Tipo.MOITA
@export var textura: Texture2D
@export var mensagem := ""
@export var falas: PackedStringArray = PackedStringArray()

var _em_conversa := false
var _cooldown := false
var _indice_fala := 0
var _jogador_perto := false
var _investigado := false
var _tempo_pulso := 0.0
var _player: Node2D
var _tween: Tween
@onready var visual: Sprite2D = $Visual
@onready var particulas: CPUParticles2D = $Particulas

func _ready() -> void:
	if textura:
		visual.texture = textura
		# Pé do sprite no chão (a origem da isca), pelo tamanho da própria arte.
		visual.position = Vector2(0.0, -roundf(textura.get_height() * 0.5))
	else:
		visual.hide()
	_player = get_parent().get_node_or_null("Player") as Node2D
	_configurar_particulas()
	Events.conversa_iniciada.connect(func(_p: ProblemaData) -> void:
		_em_conversa = true
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	)
	Events.conversa_terminada.connect(func() -> void: _em_conversa = false)
	mouse_entered.connect(func() -> void:
		if not _em_conversa:
			modulate = Color(1.12, 1.12, 1.12, 1.0)
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	)
	mouse_exited.connect(func() -> void:
		modulate = Color.WHITE
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	)


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _process(delta: float) -> void:
	if not _eh_vestigio() or _investigado or _em_conversa or not _player:
		return
	if absf(_player.position.x - position.x) <= 130.0:
		_tempo_pulso -= delta
		if _tempo_pulso <= 0.0:
			_tempo_pulso = 2.8
			_pulsar_vestigio()

func _physics_process(_delta: float) -> void:
	if not _player:
		return
	var perto := absf(_player.position.x - position.x) <= 20.0
	if perto and not _jogador_perto and not _cooldown:
		_tremer(0.05 if _eh_vestigio() else 0.08)
	_jogador_perto = perto

func _eh_vestigio() -> bool:
	return tipo == Tipo.PLACA or tipo == Tipo.CARCACA or tipo == Tipo.POSTE

func _configurar_particulas() -> void:
	match tipo:
		Tipo.MOITA: particulas.color = Color(0.45, 0.72, 0.34, 0.95)
		Tipo.VASO: particulas.color = Color(0.78, 0.56, 0.42, 0.9)
		Tipo.CESTO: particulas.color = Color(0.88, 0.76, 0.44, 0.95)
		Tipo.PLACA: particulas.color = Color(0.72, 0.54, 0.38, 0.9)
		Tipo.CARCACA: particulas.color = Color(0.42, 0.84, 0.96, 0.9)
		Tipo.POSTE: particulas.color = Color(0.55, 0.78, 0.86, 0.9)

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
		Tipo.PLACA:
			# Haste enferrujada e placa metálica inclinada com musgo na base.
			draw_rect(Rect2(-1.5, -18.0, 3.0, 18.0), Color(0.38, 0.34, 0.32))
			draw_rect(Rect2(-10.0, -24.0, 20.0, 11.0), Color(0.48, 0.52, 0.54))
			draw_rect(Rect2(-9.0, -23.0, 18.0, 9.0), Color(0.62, 0.44, 0.30))
			draw_line(Vector2(-7.0, -20.0), Vector2(6.0, -20.0), Color(0.82, 0.84, 0.80), 1.0)
			draw_line(Vector2(-7.0, -17.0), Vector2(3.0, -17.0), Color(0.74, 0.78, 0.74), 1.0)
			draw_circle(Vector2(-3.0, -2.0), 3.5, Color(0.28, 0.50, 0.26))
			draw_circle(Vector2(3.0, -1.5), 3.0, Color(0.24, 0.46, 0.24))
		Tipo.CARCACA:
			# Terminal/caixa antiga do velho mundo com vidro rachado e cipó.
			draw_rect(Rect2(-9.0, -13.0, 18.0, 13.0), Color(0.34, 0.38, 0.42))
			draw_rect(Rect2(-7.0, -11.0, 14.0, 7.0), Color(0.16, 0.24, 0.30))
			draw_line(Vector2(-5.0, -10.0), Vector2(2.0, -5.0), Color(0.46, 0.78, 0.90), 1.0)
			draw_line(Vector2(0.0, -8.0), Vector2(5.0, -10.0), Color(0.46, 0.78, 0.90), 1.0)
			draw_rect(Rect2(-7.0, -3.0, 4.0, 2.0), Color(0.42, 0.86, 1.0))
			draw_circle(Vector2(7.0, -12.0), 3.0, Color(0.28, 0.54, 0.28))
			draw_circle(Vector2(-8.0, -2.0), 3.0, Color(0.24, 0.48, 0.24))
		Tipo.POSTE:
			# Poste metálico partido com travessa e fios soltos.
			draw_rect(Rect2(-2.0, -26.0, 4.0, 26.0), Color(0.36, 0.40, 0.44))
			draw_rect(Rect2(-9.0, -23.0, 18.0, 2.5), Color(0.48, 0.44, 0.40))
			draw_line(Vector2(-8.0, -21.0), Vector2(-11.0, -12.0), Color(0.26, 0.30, 0.34), 1.0)
			draw_line(Vector2(8.0, -21.0), Vector2(10.0, -14.0), Color(0.26, 0.30, 0.34), 1.0)
			draw_circle(Vector2(0.0, -26.0), 2.0, Color(0.44, 0.86, 0.98))
			draw_circle(Vector2(-2.0, -2.0), 3.5, Color(0.26, 0.48, 0.24))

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

func _pulsar_vestigio() -> void:
	var t := create_tween()
	t.tween_property(self, "modulate", Color(0.90, 1.18, 1.28, 1.0), 0.24)
	t.tween_property(self, "modulate", Color.WHITE, 0.36)

func _investigar() -> void:
	_cooldown = true
	_investigado = true
	_tremer(0.10 if _eh_vestigio() else 0.16)
	if _eh_vestigio():
		get_tree().call_group("sfx", "tocar_vestigio")
	else:
		get_tree().call_group("sfx", "tocar_isca")
	particulas.restart()
	particulas.emitting = true
	_mostrar_balao()
	await get_tree().create_timer(1.8 if _eh_vestigio() else 1.2).timeout
	_cooldown = false

func _mostrar_balao() -> void:
	var texto := _proxima_fala()
	var eh_lore := _eh_vestigio() or not falas.is_empty()

	var aviso := Label.new()
	aviso.theme = TEMA_UI
	aviso.theme_type_variation = &"Narrativa"
	aviso.text = texto
	aviso.z_index = 10
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_size_override("font_size", 11)
	aviso.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0) if eh_lore else Color(0.98, 0.96, 0.88))
	aviso.add_theme_color_override("font_outline_color", Color(0.08, 0.12, 0.14, 0.95))
	aviso.add_theme_constant_override("outline_size", 3)
	var largura := 195.0 if eh_lore else 140.0
	aviso.position = Vector2(-largura * 0.5, -46.0 if eh_lore else -34.0)
	aviso.custom_minimum_size = Vector2(largura, 0.0)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(aviso)

	var duracao := 2.9 if eh_lore else 1.5
	var atraso_fade := 1.4 if eh_lore else 0.45
	var anim := create_tween().set_parallel(true)
	anim.tween_property(aviso, "position:y", aviso.position.y - 18.0, duracao)
	anim.tween_property(aviso, "modulate:a", 0.0, duracao - atraso_fade).set_delay(atraso_fade)
	anim.finished.connect(aviso.queue_free)

func _proxima_fala() -> String:
	if not falas.is_empty():
		var escolhida := falas[_indice_fala % falas.size()]
		_indice_fala += 1
		return escolhida
	if not mensagem.is_empty():
		return mensagem
	var lista: Array = FALAS_PADRAO.get(tipo, ["Nada por aqui."])
	var texto := str(lista[_indice_fala % lista.size()])
	_indice_fala += 1
	return texto
