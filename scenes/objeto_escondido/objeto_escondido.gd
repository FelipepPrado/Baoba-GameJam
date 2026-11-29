class_name ObjetoEscondido
extends Area2D

const SHADER_LUZ := preload("res://scenes/efeitos_visuais/luz_suave.gdshader")

var problema: ProblemaData
var opcao: OpcaoData
var em_conversa := false
var _recolhendo := false
var _posicao_inicial := Vector2.ZERO
var _tempo_cintilo := 0.0
var _player: Node2D

func _ready() -> void:
	_posicao_inicial = opcao.posicao
	position = _posicao_inicial
	$Visual.texture = opcao.textura
	_apoiar_no_chao()
	_player = get_parent().get_node_or_null("Player") as Node2D
	Events.opcao_escolhida.connect(_ativar)
	Events.objeto_encontrado.connect(_ao_encontrar)
	Events.conversa_iniciada.connect(func(_p: ProblemaData) -> void:
		em_conversa = true
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	)
	Events.conversa_terminada.connect(func() -> void: em_conversa = false)
	mouse_entered.connect(func() -> void:
		if visible and not _recolhendo and not em_conversa:
			modulate = Color(1.18, 1.18, 1.18, 1.0)
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	)
	mouse_exited.connect(func() -> void:
		if not _recolhendo:
			modulate = Color.WHITE
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	)
	## Partida continuada no meio de uma busca: o objeto da escolha volta a aparecer.
	if GameState.etapa == GameState.Etapa.BUSCANDO:
		_ativar(GameState.ativo, GameState.escolhida)


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _ativar(iniciado: ProblemaData, escolha: OpcaoData) -> void:
	_recolhendo = false
	_tempo_cintilo = 1.6
	position = _posicao_inicial
	scale = Vector2.ONE
	modulate = Color.WHITE
	visible = problema == iniciado and opcao == escolha

func _process(delta: float) -> void:
	if not visible or _recolhendo or em_conversa or not _player:
		return
	if absf(_player.position.x - position.x) <= 95.0:
		_tempo_cintilo -= delta
		if _tempo_cintilo <= 0.0:
			_tempo_cintilo = 2.4
			_cintilar()

func _cintilar() -> void:
	var t := create_tween()
	t.tween_property(self, "modulate", Color(1.32, 1.30, 1.18, 1.0), 0.18)
	t.tween_property(self, "modulate", Color.WHITE, 0.28)
	_criar_clarim_luz(16.0, 0.72, 0.45, Color(1.0, 0.92, 0.52, 1.0))

func _ao_encontrar() -> void:
	if not _recolhendo:
		hide()

func _input_event(viewport: Viewport, event: InputEvent, _forma: int) -> void:
	if visible and not em_conversa and not _recolhendo and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			viewport.set_input_as_handled()
			_recolher_com_animacao()

func _recolher_com_animacao() -> void:
	_recolhendo = true
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	GameState.recolher(problema, opcao)
	_emitir_brilho()
	var player := get_parent().get_node_or_null("Player") as Node2D
	var destino := (player.position + Vector2(0.0, -20.0)) if player else (position + Vector2(0.0, -32.0))
	var anim := create_tween()
	anim.tween_property(self, "position:y", position.y - 16.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	anim.parallel().tween_property(self, "scale", Vector2(1.3, 1.3), 0.14)
	anim.tween_property(self, "position", destino, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	anim.parallel().tween_property(self, "scale", Vector2(0.35, 0.35), 0.28)
	anim.parallel().tween_property(self, "modulate:a", 0.0, 0.28)
	anim.finished.connect(func() -> void:
		hide()
		_recolhendo = false
	)

func _emitir_brilho() -> void:
	var brilho := CPUParticles2D.new()
	brilho.position = position
	brilho.z_index = 8
	brilho.amount = 14
	brilho.lifetime = 0.55
	brilho.one_shot = true
	brilho.explosiveness = 0.9
	brilho.spread = 180.0
	brilho.gravity = Vector2(0.0, 20.0)
	brilho.initial_velocity_min = 24.0
	brilho.initial_velocity_max = 58.0
	brilho.scale_amount_min = 2.0
	brilho.scale_amount_max = 2.0
	brilho.color = Color(0.98, 0.88, 0.45, 0.95)
	get_parent().add_child(brilho)
	brilho.emitting = true
	get_tree().create_timer(0.8).timeout.connect(brilho.queue_free)
	_criar_clarim_luz(34.0, 1.35, 0.55, Color(1.0, 0.90, 0.48, 1.0))


func _criar_clarim_luz(raio: float, energia_max: float, duracao: float, cor: Color) -> void:
	var escala_fx := Opcoes.escala_efeitos()
	if escala_fx <= 0.001 or not get_parent():
		return
	var halo := Polygon2D.new()
	halo.polygon = PackedVector2Array([
		Vector2(-raio, -raio), Vector2(raio, -raio), Vector2(raio, raio), Vector2(-raio, raio)
	])
	halo.uv = PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)
	])
	halo.position = position + Vector2(0.0, -8.0)
	halo.scale = Vector2(0.45, 0.45)
	halo.z_index = 7
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_LUZ
	mat.set_shader_parameter("raio", raio)
	mat.set_shader_parameter("cor", cor)
	mat.set_shader_parameter("resolucao_grade", 24.0)
	mat.set_shader_parameter("decaimento", 2.0)
	mat.set_shader_parameter("tremor", 0.0)
	mat.set_shader_parameter("energia", energia_max * escala_fx)
	halo.material = mat
	get_parent().add_child(halo)
	var tw := halo.create_tween().set_parallel(true)
	tw.tween_property(halo, "scale", Vector2(1.35, 1.35), duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "shader_parameter/energia", 0.0, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(halo.queue_free)


## A posição do objeto é o chão: sobe o sprite até o último pixel visível da arte
## (não a borda transparente da imagem) encostar nela. A área de clique acompanha.
func _apoiar_no_chao() -> void:
	var visual := $Visual as Sprite2D
	if not opcao.textura:
		return
	var imagem := opcao.textura.get_image()
	var usado := imagem.get_used_rect() if imagem else Rect2i(Vector2i.ZERO, opcao.textura.get_size())
	var base := usado.end.y - opcao.textura.get_height() * 0.5
	visual.position.y = -base * visual.scale.y
	$Alvo.position.y = visual.position.y
