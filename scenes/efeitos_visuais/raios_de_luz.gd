extends Polygon2D

## Controla os feixes de luz da copa da Grande Árvore (sol pela manhã/pôr do sol,
## luar prateado à noite) e a brisa na grama conforme o ciclo do céu e as opções.

@export_group("Intensidade por Fase")
@export_range(0.0, 0.5) var intensidade_manha := 0.12
@export_range(0.0, 0.5) var intensidade_por_do_sol := 0.17
@export_range(0.0, 0.5) var intensidade_noite := 0.09
@export var duracao_transicao := 2.4

var _material_raios: ShaderMaterial
var _material_grama: ShaderMaterial
var _intensidade_alvo := 0.12
var _tween: Tween


func _ready() -> void:
	add_to_group(Opcoes.GRUPO_EFEITOS)
	if material is ShaderMaterial:
		_material_raios = (material as ShaderMaterial).duplicate() as ShaderMaterial
		material = _material_raios

	var cenario := get_parent()
	if cenario:
		var grama_arte := cenario.get_node_or_null("Grama/Arte") as Sprite2D
		if grama_arte and grama_arte.material is ShaderMaterial:
			_material_grama = (grama_arte.material as ShaderMaterial).duplicate() as ShaderMaterial
			grama_arte.material = _material_grama

	var cena_raiz := cenario.get_parent() if cenario else null
	if cena_raiz and cena_raiz.name == "Vila":
		Events.construcao_concluida.connect(func(_p: ProblemaData) -> void: _atualizar_fase(false))
		Events.parametros_mudaram.connect(func() -> void: _atualizar_fase(false))

	_atualizar_fase.call_deferred(true)


func aplicar_opcoes() -> void:
	var escala := Opcoes.escala_efeitos()
	visible = escala > 0.001
	if _material_raios:
		_material_raios.set_shader_parameter("intensidade", _intensidade_alvo * escala)
	if _material_grama:
		_material_grama.set_shader_parameter("amplitude_px", 1.35 * escala)
		_material_grama.set_shader_parameter("brilho_brisa", 0.09 * escala)


func _nome_fase() -> String:
	var cenario := get_parent()
	if not cenario:
		return "Manhã"
	var sol := cenario.get_node_or_null("Ceu/Sol") as CanvasItem
	if sol and not sol.visible:
		return "Noite"
	var cena_raiz := cenario.get_parent()
	if cena_raiz and cena_raiz.name == "Vila":
		var ciclo := cena_raiz.get_node_or_null("CicloDoCeu")
		if ciclo and ciclo.has_method("fase_atual"):
			var f: FaseDoCeu = ciclo.call("fase_atual")
			if f:
				return f.nome
	return "Manhã"


func _atualizar_fase(imediato: bool) -> void:
	var fase := _nome_fase()
	var cor := Color(1.0, 0.96, 0.78, 1.0)
	var inclinacao := 0.44
	_intensidade_alvo = intensidade_manha

	match fase:
		"Pôr do sol", "Tarde":
			cor = Color(1.0, 0.76, 0.48, 1.0)
			inclinacao = -0.56
			_intensidade_alvo = intensidade_por_do_sol
		"Noite", "Anoitecer":
			cor = Color(0.68, 0.82, 1.0, 1.0)
			inclinacao = -0.32
			_intensidade_alvo = intensidade_noite
		_:
			cor = Color(1.0, 0.96, 0.78, 1.0)
			inclinacao = 0.44
			_intensidade_alvo = intensidade_manha

	var eq := clampf(float(GameState.equilibrio) / 24.0, -1.0, 1.0)
	if eq > 0.0:
		cor = cor.lerp(Color(0.56, 0.88, 1.0, 1.0), eq * 0.25)

	var escala := Opcoes.escala_efeitos()
	var int_efetiva := _intensidade_alvo * escala

	if imediato or not is_inside_tree():
		if _material_raios:
			_material_raios.set_shader_parameter("cor_luz", cor)
			_material_raios.set_shader_parameter("inclinacao", inclinacao)
			_material_raios.set_shader_parameter("intensidade", int_efetiva)
		aplicar_opcoes()
		return

	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	if _material_raios:
		_tween.tween_property(_material_raios, "shader_parameter/cor_luz", cor, duracao_transicao)
		_tween.tween_property(_material_raios, "shader_parameter/inclinacao", inclinacao, duracao_transicao)
		_tween.tween_property(_material_raios, "shader_parameter/intensidade", int_efetiva, duracao_transicao)
