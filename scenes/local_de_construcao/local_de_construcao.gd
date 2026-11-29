extends Node2D

const SHADER_LUZ := preload("res://scenes/efeitos_visuais/luz_suave.gdshader")

@export var problema: ProblemaData
@onready var visual: Sprite2D = $Visual

func _ready() -> void:
	Events.construcao_iniciada.connect(_construir)
	## Partida continuada: o que ja estava construido aparece pronto.
	var pronta: OpcaoData = GameState.resolvidos.get(problema.id)
	if pronta:
		visual.texture = pronta.construcao

func _construir(entregue: ProblemaData, opcao: OpcaoData) -> void:
	if entregue != problema:
		return
	visual.texture = opcao.construcao
	visual.position.y = -24.0
	visual.scale = Vector2(0.82, 1.18)
	visual.modulate.a = 0.0
	_emitir_poeira_obra(opcao.id)
	var obra := create_tween().set_parallel(true)
	obra.tween_property(visual, "modulate:a", 1.0, 0.45)
	obra.tween_property(visual, "position:y", -40.0, 0.72).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	obra.tween_property(visual, "scale", Vector2(1.06, 0.94), 0.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await obra.finished
	var assentar := create_tween()
	assentar.tween_property(visual, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await assentar.finished
	GameState.aplicar_resultado(problema)

func _emitir_poeira_obra(opcao_id: String) -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(0.0, -18.0)
	p.z_index = 6
	p.amount = 18
	p.lifetime = 0.85
	p.one_shot = true
	p.explosiveness = 0.85
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(26.0, 8.0)
	p.direction = Vector2(0.0, -1.0)
	p.spread = 50.0
	p.gravity = Vector2(0.0, 55.0)
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 60.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.0
	match opcao_id:
		"cultural": p.color = Color(0.94, 0.84, 0.52, 0.9)
		"extremista": p.color = Color(0.45, 0.88, 1.0, 0.9)
		_: p.color = Color(0.76, 0.96, 0.72, 0.9)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.1).timeout.connect(p.queue_free)
	_emitir_clarim_obra(p.color)


func _emitir_clarim_obra(cor_base: Color) -> void:
	var escala_fx := Opcoes.escala_efeitos()
	if escala_fx <= 0.001:
		return
	var r := 52.0
	var halo := Polygon2D.new()
	halo.polygon = PackedVector2Array([
		Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)
	])
	halo.uv = PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)
	])
	halo.position = Vector2(0.0, -24.0)
	halo.scale = Vector2(0.4, 0.4)
	halo.z_index = 5
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_LUZ
	mat.set_shader_parameter("raio", r)
	mat.set_shader_parameter("cor", Color(cor_base.r, cor_base.g, cor_base.b, 1.0))
	mat.set_shader_parameter("resolucao_grade", 34.0)
	mat.set_shader_parameter("decaimento", 1.9)
	mat.set_shader_parameter("tremor", 0.0)
	mat.set_shader_parameter("energia", 1.45 * escala_fx)
	halo.material = mat
	add_child(halo)
	var tw := halo.create_tween().set_parallel(true)
	tw.tween_property(halo, "scale", Vector2(1.4, 1.4), 0.78).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "shader_parameter/energia", 0.0, 0.78).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(halo.queue_free)
