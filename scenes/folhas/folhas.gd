extends CanvasLayer

## Folhas da Grande Árvore caindo sobre a vila. A cor conta o equilíbrio da aldeia:
## uma cor quando pende para a tradição, outra para a tecnologia, e a do meio no ponto.

@export_group("Cores")
@export var cor_tradicao := Color(0.89, 0.56, 0.21)
@export var cor_equilibrio := Color(0.61, 0.79, 0.36)
@export var cor_tecnologia := Color(0.38, 0.80, 0.96)
## Equilíbrio em que a cor chega no extremo. Cada escolha vale 12, então 24 = duas
## escolhas na mesma direção. É a mesma escala que a Atmosfera usa.
@export var extremo := 24.0
@export var duracao_transicao := 1.2

@export_group("Folhas")
@export_range(1.0, 24.0) var densidade := 10.0
@export_range(0.0, 1.0) var velocidade := 0.12
@export_range(0.01, 0.5) var tamanho := 0.07
## Fração das células que têm folha.
@export_range(0.0, 1.0) var chance := 0.07
@export_range(0.0, 1.0) var balanco := 0.35
@export_range(0.0, 1.0) var opacidade := 0.85

var _tween: Tween

@onready var _tela: ColorRect = $Tela
@onready var _material: ShaderMaterial = _tela.material

func _ready() -> void:
	_material.set_shader_parameter("densidade", densidade)
	_material.set_shader_parameter("velocidade", velocidade)
	_material.set_shader_parameter("tamanho", tamanho)
	_material.set_shader_parameter("balanco", balanco)
	_material.set_shader_parameter("chance", chance)
	_material.set_shader_parameter("opacidade", opacidade)
	_material.set_shader_parameter("resolucao_base", Vector2(
		ProjectSettings.get_setting("display/window/size/viewport_width", 720),
		ProjectSettings.get_setting("display/window/size/viewport_height", 450)))
	_ajustar_proporcao()
	get_viewport().size_changed.connect(_ajustar_proporcao)
	Events.parametros_mudaram.connect(_atualizar)
	_atualizar(true)

## Cor do equilíbrio atual. Negativo é tradição, positivo é tecnologia.
func cor_do_equilibrio(equilibrio: int) -> Color:
	var t := clampf(float(equilibrio) / extremo, -1.0, 1.0)
	if t >= 0.0:
		return cor_equilibrio.lerp(cor_tecnologia, t)
	return cor_equilibrio.lerp(cor_tradicao, -t)

func _atualizar(imediato := false) -> void:
	var alvo := cor_do_equilibrio(GameState.equilibrio)
	if _tween:
		_tween.kill()
	if imediato:
		_material.set_shader_parameter("cor", alvo)
		return
	_tween = create_tween()
	_tween.tween_property(_material, "shader_parameter/cor", alvo, duracao_transicao)

func _ajustar_proporcao() -> void:
	var tela := get_viewport().get_visible_rect().size
	if tela.y > 0.0:
		_material.set_shader_parameter("proporcao", tela.x / tela.y)
