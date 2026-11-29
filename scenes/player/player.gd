extends CharacterBody2D

const LIMITE_ESQUERDO := 16.0
const LIMITE_DIREITO := 1424.0
const SHADER_LUZ := preload("res://scenes/efeitos_visuais/luz_suave.gdshader")

@export var velocidade := 120.0
@export var distancia_conversa := 24.0
@export var velocidade_aproximacao := 100.0
@export var camera_base_y := -88.0
## Altura da câmera na conversa: menos negativo sobe os personagens na tela, acima da caixa de diálogo.
@export var camera_conversa_y := -44.0
@export var espiar_cima := 46.0
@export var espiar_baixo := 32.0
var conversando := false
var _em_obra := false
var _zoom: Tween
var _passos_da_conversa: Tween
var _tween_obra: Tween
var _tempo := 0.0
var _tempo_passo := 0.0
var _estava_andando := false
var _carregando: Sprite2D
var _poeira: CPUParticles2D
var _brilho_aparelho: Polygon2D
var _mat_aparelho: ShaderMaterial
var aproximacao := 1.0:
	set(valor):
		aproximacao = valor
		_enquadrar()
@onready var camera: Camera2D = $Camera2D
@onready var visual: AnimatedSprite2D = $Visual

func _ready() -> void:
	# Começa a respirar num quadro sorteado, fora do compasso dos moradores.
	visual.frame = randi() % maxi(1, visual.sprite_frames.get_frame_count(&"idle"))
	visual.speed_scale = randf_range(0.9, 1.1)
	_carregando = Sprite2D.new()
	_carregando.name = "Carregando"
	_carregando.visible = false
	_carregando.scale = Vector2(0.85, 0.85)
	_carregando.z_index = 2
	add_child(_carregando)

	_poeira = CPUParticles2D.new()
	_poeira.name = "PoeiraPassos"
	_poeira.position = Vector2(0.0, 0.0)
	_poeira.emitting = false
	_poeira.amount = 4
	_poeira.lifetime = 0.32
	_poeira.one_shot = true
	_poeira.explosiveness = 0.85
	_poeira.direction = Vector2(0.0, -1.0)
	_poeira.spread = 55.0
	_poeira.gravity = Vector2(0.0, 45.0)
	_poeira.initial_velocity_min = 8.0
	_poeira.initial_velocity_max = 18.0
	_poeira.scale_amount_min = 2.0
	_poeira.scale_amount_max = 2.0
	_poeira.color = Color(0.88, 0.84, 0.72, 0.55)
	add_child(_poeira)

	_brilho_aparelho = Polygon2D.new()
	_brilho_aparelho.name = "BrilhoAparelho"
	_brilho_aparelho.polygon = PackedVector2Array([
		Vector2(-6.0, -6.0), Vector2(6.0, -6.0), Vector2(6.0, 6.0), Vector2(-6.0, 6.0)
	])
	_brilho_aparelho.uv = PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)
	])
	_brilho_aparelho.z_index = 2
	_mat_aparelho = ShaderMaterial.new()
	_mat_aparelho.shader = SHADER_LUZ
	_mat_aparelho.set_shader_parameter("raio", 6.0)
	_mat_aparelho.set_shader_parameter("cor", Color(0.32, 0.86, 1.0, 1.0))
	_mat_aparelho.set_shader_parameter("resolucao_grade", 10.0)
	_mat_aparelho.set_shader_parameter("decaimento", 2.3)
	_mat_aparelho.set_shader_parameter("tremor", 0.06)
	_brilho_aparelho.material = _mat_aparelho
	add_child(_brilho_aparelho)

	Events.conversa_iniciada.connect(func(_p: ProblemaData) -> void: _conversa(true))
	Events.conversa_terminada.connect(func() -> void: _conversa(false))
	Events.objeto_encontrado.connect(_atualizar_carregando)
	Events.construcao_iniciada.connect(_focar_obra)
	Events.construcao_concluida.connect(_soltar_foco_obra)
	get_viewport().size_changed.connect(_enquadrar)
	_enquadrar()
	_atualizar_carregando()

func _atualizar_carregando() -> void:
	if GameState.etapa == GameState.Etapa.RETORNANDO and GameState.escolhida:
		_carregando.texture = GameState.escolhida.textura
		_carregando.visible = true
	else:
		_carregando.visible = false

func _enquadrar() -> void:
	var tela := get_viewport_rect().size
	var mapa := Vector2(camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top)
	var escala_tela := get_viewport().get_stretch_transform().get_scale().x
	# Um pixel da arte ocupa um número inteiro de pixels da janela em exploração.
	var minimo := maxf(tela.x / mapa.x, tela.y / mapa.y)
	var pixels := maxf(1.0, ceilf(minimo * escala_tela - 0.001))
	camera.zoom = Vector2.ONE * pixels / escala_tela * aproximacao

func _physics_process(delta: float) -> void:
	_tempo += delta
	velocity.x = 0.0 if (conversando or _em_obra) else _eixo("ui_left", "ui_right", KEY_A, KEY_D) * velocidade
	move_and_slide()
	position.x = clampf(position.x, LIMITE_ESQUERDO, LIMITE_DIREITO)
	var andando := velocity.x != 0.0
	var em_aproximacao := _passos_da_conversa != null
	# A corrida e a respiração vêm das animações "run" e "idle" (assets/sprites/personagens/neto.tres).
	visual.play(&"run" if andando or em_aproximacao else &"idle", 0.75 if em_aproximacao else 1.0)
	if andando:
		visual.flip_h = velocity.x < 0.0
		_tempo_passo += delta
		if _tempo_passo >= 0.28:
			_tempo_passo = 0.0
			_poeira.direction = Vector2(0.7 if velocity.x < 0.0 else -0.7, -0.7)
			_poeira.restart()
			_poeira.emitting = true
			get_tree().call_group("sfx", "tocar_passo")
	else:
		_tempo_passo = 0.22
	_estava_andando = andando
	if _carregando.visible:
		var lado := 11.0 if visual.flip_h else -11.0
		_carregando.position = Vector2(lado, -24.0 + sin(_tempo * 4.5) * 2.0)
	if _brilho_aparelho:
		var escala_fx := Opcoes.escala_efeitos()
		_brilho_aparelho.visible = escala_fx > 0.001
		if _brilho_aparelho.visible:
			var orelha_x := 3.0 if visual.flip_h else -3.0
			_brilho_aparelho.position = Vector2(orelha_x, -21.0)
			var base_e := 0.72 if conversando else (0.50 if _carregando.visible else 0.28)
			_mat_aparelho.set_shader_parameter("energia", (base_e + 0.16 * sin(_tempo * 3.4)) * escala_fx)
	if not conversando:
		var direcao_y := _eixo("ui_up", "ui_down", KEY_W, KEY_S)
		var deslocamento := -espiar_cima if direcao_y < 0.0 else (espiar_baixo if direcao_y > 0.0 else 0.0)
		var alvo_y := camera_base_y + deslocamento
		camera.position.y = lerpf(camera.position.y, alvo_y, minf(1.0, delta * 8.0))

# Setas (ações ui_*) e/ou WASD pela posição física da tecla, conforme a opção "Comandos"
# (Opcoes.comandos), sem mexer no Input Map.
func _eixo(negativa: String, positiva: String, tecla_negativa: Key, tecla_positiva: Key) -> float:
	var valor := 0.0
	if Opcoes.usa_setas():
		valor += Input.get_axis(negativa, positiva)
	if Opcoes.usa_wasd():
		valor += float(Input.is_physical_key_pressed(tecla_positiva)) - float(Input.is_physical_key_pressed(tecla_negativa))
	return clampf(valor, -1.0, 1.0)

## Antes do zoom, dá os passos que faltam para parar ao lado do morador.
func aproximar_para_conversa(posicao_morador: float) -> void:
	conversando = true
	var lado := signf(position.x - posicao_morador)
	if lado == 0.0:
		lado = 1.0 if visual.flip_h else -1.0
	var alvo_x := posicao_morador + distancia_conversa * lado
	if alvo_x < LIMITE_ESQUERDO or alvo_x > LIMITE_DIREITO:
		alvo_x = posicao_morador - distancia_conversa * lado

	var deslocamento := alvo_x - position.x
	if not is_zero_approx(deslocamento):
		visual.flip_h = deslocamento < 0.0
		var duracao := clampf(absf(deslocamento) / maxf(velocidade_aproximacao, 1.0), 0.05, 0.38)
		_passos_da_conversa = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_passos_da_conversa.tween_property(self, "position:x", alvo_x, duracao)
		await _passos_da_conversa.finished
		_passos_da_conversa = null
	visual.flip_h = position.x > posicao_morador

func _conversa(aberta: bool) -> void:
	conversando = aberta
	if _zoom:
		_zoom.kill()
	_zoom = create_tween().set_parallel(true)
	_zoom.tween_property(self, "aproximacao", 1.5 if aberta else 1.0, 0.2)
	_zoom.tween_property(camera, "position:y", camera_conversa_y if aberta else camera_base_y, 0.2)

func _focar_obra(problema: ProblemaData, _opcao: OpcaoData) -> void:
	_atualizar_carregando()
	_em_obra = true
	var alvo_x := 0.0
	var pai := get_parent()
	if pai:
		for filho in pai.get_children():
			if filho is Node2D and filho.name.begins_with("Obra_") and filho.get("problema") == problema:
				alvo_x = clampf((filho.position.x - position.x) * 0.7, -84.0, 84.0)
				break
	if _tween_obra:
		_tween_obra.kill()
	_tween_obra = create_tween().set_parallel(true)
	_tween_obra.tween_property(camera, "offset", Vector2(alvo_x, -12.0), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _soltar_foco_obra(_problema: ProblemaData) -> void:
	_em_obra = false
	if _tween_obra:
		_tween_obra.kill()
	_tween_obra = create_tween()
	_tween_obra.tween_property(camera, "offset", Vector2.ZERO, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
