extends Node2D

var _luz: CanvasModulate
var _natureza: CPUParticles2D
var _tech: CPUParticles2D
var _tween_luz: Tween

func _ready() -> void:
	_luz = CanvasModulate.new()
	_luz.name = "LuzAmbiente"
	add_child(_luz)

	_natureza = CPUParticles2D.new()
	_natureza.name = "ParticulasNatureza"
	_natureza.position = Vector2(720.0, 175.0)
	_natureza.z_index = 4
	_natureza.amount = 22
	_natureza.lifetime = 4.5
	_natureza.preprocess = 2.0
	_natureza.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_natureza.emission_rect_extents = Vector2(700.0, 95.0)
	_natureza.direction = Vector2(0.4, 0.6)
	_natureza.spread = 45.0
	_natureza.gravity = Vector2(4.0, 8.0)
	_natureza.initial_velocity_min = 6.0
	_natureza.initial_velocity_max = 16.0
	_natureza.scale_amount_min = 1.5
	_natureza.scale_amount_max = 2.8
	_natureza.color = Color(1.0, 0.94, 0.62, 0.75)
	add_child(_natureza)

	_tech = CPUParticles2D.new()
	_tech.name = "ParticulasTech"
	_tech.position = Vector2(720.0, 255.0)
	_tech.z_index = 4
	_tech.amount = 18
	_tech.lifetime = 2.6
	_tech.emitting = false
	_tech.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_tech.emission_rect_extents = Vector2(680.0, 22.0)
	_tech.direction = Vector2(0.0, -1.0)
	_tech.spread = 15.0
	_tech.gravity = Vector2(0.0, -10.0)
	_tech.initial_velocity_min = 12.0
	_tech.initial_velocity_max = 26.0
	_tech.scale_amount_min = 1.2
	_tech.scale_amount_max = 2.2
	_tech.color = Color(0.42, 0.86, 1.0, 0.8)
	add_child(_tech)

	Events.parametros_mudaram.connect(_atualizar)
	_atualizar(true)

func _atualizar(imediato := false) -> void:
	var t := clampf(float(GameState.equilibrio) / 24.0, -1.0, 1.0)
	var cor_luz := Color.WHITE
	if t > 0.0:
		# Atmosfera levemente mais fria ao pender para tecnologia (harmonizada com CicloDoCeu).
		cor_luz = Color.WHITE.lerp(Color(0.92, 0.96, 1.0, 1.0), t)
		_natureza.emitting = t < 0.75
		_natureza.color = Color(1.0, 0.94, 0.62, lerpf(0.75, 0.2, t))
		_tech.emitting = true
		_tech.color = Color(0.42, 0.86, 1.0, lerpf(0.35, 0.85, t))
	elif t < 0.0:
		# Atmosfera levemente mais quente ao pender para tradição.
		cor_luz = Color.WHITE.lerp(Color(1.0, 0.97, 0.92, 1.0), -t)
		_natureza.emitting = true
		_natureza.color = Color(1.0, 0.92, 0.56, lerpf(0.75, 0.95, -t))
		_tech.emitting = false
	else:
		cor_luz = Color(1.0, 0.99, 0.96, 1.0) if not GameState.resolvidos.is_empty() else Color.WHITE
		_natureza.emitting = true
		_natureza.color = Color(1.0, 0.95, 0.68, 0.85)
		_tech.emitting = false

	if imediato:
		_luz.color = cor_luz
		return
	if _tween_luz:
		_tween_luz.kill()
	_tween_luz = create_tween()
	_tween_luz.tween_property(_luz, "color", cor_luz, 0.9)
