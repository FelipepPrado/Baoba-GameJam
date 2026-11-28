extends CharacterBody2D

@export var velocidade := 170.0
@export var camera_base_y := -88.0
@export var espiar_cima := 46.0
@export var espiar_baixo := 32.0
var conversando := false
var _zoom: Tween
var aproximacao := 1.0:
	set(valor):
		aproximacao = valor
		_enquadrar()
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	Events.conversa_iniciada.connect(func(_p: ProblemaData) -> void: _conversa(true))
	Events.conversa_terminada.connect(func() -> void: _conversa(false))
	get_viewport().size_changed.connect(_enquadrar)
	_enquadrar()

func _enquadrar() -> void:
	var tela := get_viewport_rect().size
	var mapa := Vector2(camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top)
	var escala_tela := get_viewport().get_stretch_transform().get_scale().x
	# Um pixel da arte ocupa um número inteiro de pixels da janela em exploração.
	var minimo := maxf(tela.x / mapa.x, tela.y / mapa.y)
	var pixels := maxf(1.0, ceilf(minimo * escala_tela - 0.001))
	camera.zoom = Vector2.ONE * pixels / escala_tela * aproximacao

func _physics_process(delta: float) -> void:
	velocity.x = 0.0 if conversando else _eixo("ui_left", "ui_right", KEY_A, KEY_D) * velocidade
	move_and_slide()
	position.x = clampf(position.x, 16, 1424)
	if velocity.x != 0:
		$Visual.flip_h = velocity.x < 0
	$Visual.andando = velocity.x != 0
	if not conversando:
		var direcao_y := _eixo("ui_up", "ui_down", KEY_W, KEY_S)
		var deslocamento := -espiar_cima if direcao_y < 0.0 else (espiar_baixo if direcao_y > 0.0 else 0.0)
		var alvo_y := camera_base_y + deslocamento
		camera.position.y = lerpf(camera.position.y, alvo_y, minf(1.0, delta * 8.0))

# Setas (ações ui_*) ou WASD pela posição física da tecla, sem mexer no Input Map.
func _eixo(negativa: String, positiva: String, tecla_negativa: Key, tecla_positiva: Key) -> float:
	var valor := Input.get_axis(negativa, positiva)
	valor += float(Input.is_physical_key_pressed(tecla_positiva)) - float(Input.is_physical_key_pressed(tecla_negativa))
	return clampf(valor, -1.0, 1.0)

func _conversa(aberta: bool) -> void:
	conversando = aberta
	if _zoom:
		_zoom.kill()
	_zoom = create_tween().set_parallel(true)
	_zoom.tween_property(self, "aproximacao", 1.5 if aberta else 1.0, 0.2)
	_zoom.tween_property(camera, "position:y", -56.0 if aberta else camera_base_y, 0.2)
