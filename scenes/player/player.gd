extends CharacterBody2D

@export var velocidade := 170.0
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

func _physics_process(_delta: float) -> void:
	velocity.x = 0.0 if conversando else Input.get_axis("ui_left", "ui_right") * velocidade
	move_and_slide()
	position.x = clampf(position.x, 16, 1424)
	if velocity.x != 0:
		$Visual.flip_h = velocity.x < 0

func _conversa(aberta: bool) -> void:
	conversando = aberta
	if _zoom:
		_zoom.kill()
	_zoom = create_tween().set_parallel(true)
	_zoom.tween_property(self, "aproximacao", 1.5 if aberta else 1.0, 0.2)
	_zoom.tween_property(camera, "position:y", -56.0 if aberta else -88.0, 0.2)
