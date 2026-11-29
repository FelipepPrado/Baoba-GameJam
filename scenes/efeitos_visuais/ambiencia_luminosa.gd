class_name AmbienciaLuminosa
extends Node2D

## Luzes vivas do mundo: janelas quentes nas casas ao pôr do sol e à noite,
## halos luminosos nas obras prontas e vestígios, estrelas cintilantes à noite e
## vagalumes/pólen brilhante que reagem ao ciclo do céu e ao equilíbrio da aldeia.

const SHADER_LUZ := preload("res://scenes/efeitos_visuais/luz_suave.gdshader")

@export_group("Vagalumes")
@export var quantidade_vagalumes := 36
@export var largura_mundo := 1440.0
@export var x_minimo := 24.0
@export var y_minimo := 142.0
@export var y_maximo := 296.0

@export_group("Luzes das Casas")
@export_range(0.0, 2.0) var energia_casas_por_do_sol := 0.36
@export_range(0.0, 2.0) var energia_casas_noite := 0.62
@export var cor_lareira := Color(1.0, 0.78, 0.38, 1.0)

var _vagalumes: Array[Dictionary] = []
var _luzes_casas: Array[Dictionary] = []
var _estrelas: Array[Dictionary] = []
var _luzes_obras: Dictionary = {}
var _luzes_vestigios: Array[Dictionary] = []
var _tempo := 0.0
var _forca_noturna := 0.0
var _eh_vila := false
var _eh_noite_fixa := false
var _tween_luzes: Tween


func _ready() -> void:
	add_to_group(Opcoes.GRUPO_EFEITOS)
	var pai := get_parent()
	_eh_vila = pai != null and pai.name == "Vila"
	_eh_noite_fixa = pai != null and pai.name == "Final"

	if pai and pai is ConversaNaCabana and largura_mundo >= 1400.0:
		x_minimo = 355.0
		largura_mundo = 330.0
		quantidade_vagalumes = mini(quantidade_vagalumes, 14)

	_criar_vagalumes()
	if _eh_vila or _eh_noite_fixa:
		_criar_estrelas_noturnas.call_deferred()
	_criar_luzes_casas.call_deferred()
	if _eh_vila:
		_criar_luzes_vestigios.call_deferred()
		_sincronizar_obras.call_deferred()
		Events.construcao_concluida.connect(func(_p: ProblemaData) -> void:
			_sincronizar_obras()
			_atualizar_clima(false)
		)
		Events.parametros_mudaram.connect(func() -> void: _atualizar_clima(false))

	_atualizar_clima.call_deferred(true)


func _process(delta: float) -> void:
	var escala := Opcoes.escala_efeitos()
	if escala <= 0.001:
		return
	_tempo += delta
	var t_eq := clampf(float(GameState.equilibrio) / 24.0, -1.0, 1.0)
	# Pela manhã aparecem grãos sutis de pólen ao sol; ao pôr do sol e à noite, vagalumes vivos.
	var mult_fase := lerpf(0.22, 1.0, _forca_noturna)

	for i: int in _vagalumes.size():
		var v: Dictionary = _vagalumes[i]
		var no := v["no"] as Polygon2D
		var mat := v["mat"] as ShaderMaterial
		var base: Vector2 = v["base"]
		var amp: Vector2 = v["amp"]
		var vel: float = v["vel"]
		var fase: float = v["fase"]
		var eh_tech: bool = v["eh_tech"]

		no.position = Vector2(
			base.x + sin(_tempo * vel + fase) * amp.x + cos(_tempo * vel * 0.47 + fase * 1.7) * (amp.x * 0.4),
			base.y + cos(_tempo * vel * 0.83 + fase * 1.3) * amp.y
		).round()

		var respiracao := pow(0.5 + 0.5 * sin(_tempo * (1.5 + vel) + fase * 2.1), 2.0)
		var cor_vaga := _cor_vagalume(t_eq, eh_tech, fase)
		var visibilidade_tipo := 1.0
		if eh_tech and t_eq <= 0.08:
			visibilidade_tipo = 0.0
		elif eh_tech:
			visibilidade_tipo = clampf(t_eq * 1.25, 0.0, 1.0)

		var energia := (0.18 + 0.72 * respiracao) * mult_fase * visibilidade_tipo * escala
		no.visible = energia > 0.03
		if no.visible:
			mat.set_shader_parameter("cor", cor_vaga)
			mat.set_shader_parameter("energia", energia)


func aplicar_opcoes() -> void:
	var escala := Opcoes.escala_efeitos()
	visible = escala > 0.001
	_aplicar_energia_estatica(_forca_noturna)


func _cor_vagalume(t_eq: float, eh_tech: bool, semente: float) -> Color:
	if eh_tech:
		return Color(0.36, 0.88, 1.0, 1.0)
	var variacao := 0.5 + 0.5 * sin(semente * 5.3)
	var harmonia := Color(0.76, 0.98, 0.44, 1.0).lerp(Color(1.0, 0.90, 0.46, 1.0), variacao * 0.55)
	if t_eq < 0.0:
		return harmonia.lerp(Color(1.0, 0.78, 0.34, 1.0), -t_eq * 0.7)
	return harmonia.lerp(Color(0.52, 0.94, 0.86, 1.0), t_eq * 0.5)


func _criar_quad_luz(raio: float, grade: float, decaimento: float, z: int, semente: float, tremor := 0.08) -> Dictionary:
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(-raio, -raio),
		Vector2(raio, -raio),
		Vector2(raio, raio),
		Vector2(-raio, raio),
	])
	poly.uv = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0),
	])
	poly.z_index = z
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_LUZ
	mat.set_shader_parameter("raio", raio)
	mat.set_shader_parameter("resolucao_grade", grade)
	mat.set_shader_parameter("decaimento", decaimento)
	mat.set_shader_parameter("semente", semente)
	mat.set_shader_parameter("tremor", tremor)
	poly.material = mat
	add_child(poly)
	return { "no": poly, "mat": mat }


func _criar_vagalumes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 47291
	for i: int in quantidade_vagalumes:
		var raio := rng.randf_range(5.5, 8.5)
		var q := _criar_quad_luz(raio, 10.0, 2.3, 3 if i % 3 == 0 else 1, float(i) * 1.9, 0.05)
		var base := Vector2(
			x_minimo + rng.randf() * largura_mundo,
			rng.randf_range(y_minimo, y_maximo)
		)
		var no := q["no"] as Polygon2D
		no.position = base
		_vagalumes.append({
			"no": no,
			"mat": q["mat"],
			"base": base,
			"amp": Vector2(rng.randf_range(10.0, 28.0), rng.randf_range(5.0, 15.0)),
			"vel": rng.randf_range(0.35, 0.85),
			"fase": rng.randf() * TAU,
			"eh_tech": (i % 4 == 0),
		})


func _criar_estrelas_noturnas() -> void:
	var pai := get_parent()
	var camada_ceu := pai.get_node_or_null("Cenario/Ceu") as Node2D if pai else null
	if not camada_ceu:
		return
	# Coordenadas exatas das estrelas principais e da lua em ceu_noturno.svg (1440x360, centro 720x180).
	var pontos_svg: Array[Vector2] = [
		Vector2(248.0, 120.0), Vector2(293.0, 48.0), Vector2(368.0, 112.0),
		Vector2(462.0, 70.0), Vector2(537.0, 134.0), Vector2(597.0, 75.0),
		Vector2(779.0, 106.0), Vector2(855.0, 56.0), Vector2(949.0, 141.0),
		Vector2(1017.0, 40.0), Vector2(1054.0, 80.0), Vector2(1219.0, 173.0),
	]
	for i: int in pontos_svg.size():
		var q := _criar_quad_luz(7.0, 10.0, 2.4, 0, float(i) * 2.9, 0.34)
		var no := q["no"] as Polygon2D
		var mat := q["mat"] as ShaderMaterial
		remove_child(no)
		camada_ceu.add_child(no)
		no.position = pontos_svg[i] - Vector2(720.0, 180.0)
		mat.set_shader_parameter("cor", Color(0.98, 0.94, 0.80, 1.0))
		_estrelas.append({ "no": no, "mat": mat, "peso": 0.62 })

	# Halo suave de luar centrado exatamente na lua pixelada (631, 153).
	var lua := _criar_quad_luz(34.0, 24.0, 2.2, 0, 7.7, 0.04)
	var no_lua := lua["no"] as Polygon2D
	var mat_lua := lua["mat"] as ShaderMaterial
	remove_child(no_lua)
	camada_ceu.add_child(no_lua)
	no_lua.position = Vector2(631.0 - 720.0, 153.0 - 180.0)
	mat_lua.set_shader_parameter("cor", Color(0.95, 0.92, 0.78, 1.0))
	_estrelas.append({ "no": no_lua, "mat": mat_lua, "peso": 0.55 })
	_aplicar_energia_estatica(_forca_noturna)


func _criar_luzes_casas() -> void:
	var pai := get_parent()
	if not pai:
		return
	var casas := pai.get_node_or_null("Cenario/Casas")
	if not casas:
		return
	var idx := 0
	for filho: Node in casas.get_children():
		var sp := filho as Sprite2D
		if not sp or not sp.texture:
			continue
		var tam := sp.texture.get_size() * sp.scale
		var origem := sp.position if not sp.centered else (sp.position - tam * 0.5)
		var caminho_tex := sp.texture.resource_path
		# Casas com a janela à direita (Lina e Bento); nas outras (avô e Tião), à esquerda.
		var janela_direita := caminho_tex.get_file() in ["casa_1_flores.png", "casa_1_nova.png", "casa_4.png"]
		var janela_x := 0.72 if janela_direita else 0.27
		var pos_janela := origem + Vector2(tam.x * janela_x, tam.y * 0.67)

		# Brilho quente localizado na janela + difusão ampla e suave na fachada.
		var janela := _criar_quad_luz(22.0, 18.0, 2.1, -1, float(idx) * 3.1, 0.09)
		(janela["no"] as Polygon2D).position = pos_janela
		(janela["mat"] as ShaderMaterial).set_shader_parameter("cor", Color(1.0, 0.85, 0.48, 1.0))
		_luzes_casas.append({ "no": janela["no"], "mat": janela["mat"], "peso": 0.88 })

		var difusao := _criar_quad_luz(58.0, 32.0, 2.3, -1, float(idx) * 3.1 + 1.4, 0.06)
		(difusao["no"] as Polygon2D).position = pos_janela + Vector2(0.0, 4.0)
		(difusao["mat"] as ShaderMaterial).set_shader_parameter("cor", cor_lareira)
		_luzes_casas.append({ "no": difusao["no"], "mat": difusao["mat"], "peso": 0.42 })
		idx += 1
	_aplicar_energia_estatica(_forca_noturna)


func _criar_luzes_vestigios() -> void:
	var pai := get_parent()
	if not pai:
		return
	var idx := 0
	for filho: Node in pai.get_children():
		if filho is Isca and filho.name.begins_with("Vestigio_"):
			var isca := filho as Isca
			var q := _criar_quad_luz(18.0, 14.0, 2.2, 1, float(idx) * 4.7, 0.22)
			(q["no"] as Polygon2D).position = isca.position + Vector2(0.0, -12.0)
			(q["mat"] as ShaderMaterial).set_shader_parameter("cor", Color(0.38, 0.86, 1.0, 1.0))
			_luzes_vestigios.append(q)
			idx += 1
	_aplicar_energia_estatica(_forca_noturna)


func _sincronizar_obras() -> void:
	var pai := get_parent()
	if not pai:
		return
	for filho: Node in pai.get_children():
		if not (filho is Node2D and filho.name.begins_with("Obra_")):
			continue
		var prob := filho.get("problema") as ProblemaData
		if not prob:
			continue
		var pronta: OpcaoData = GameState.resolvidos.get(prob.id)
		if not pronta:
			continue
		if not _luzes_obras.has(prob.id):
			var q := _criar_quad_luz(38.0, 28.0, 2.1, 1, float(_luzes_obras.size()) * 2.7, 0.08)
			(q["no"] as Polygon2D).position = (filho as Node2D).position + Vector2(0.0, -24.0)
			_luzes_obras[prob.id] = q
		var registro: Dictionary = _luzes_obras[prob.id]
		var mat := registro["mat"] as ShaderMaterial
		match pronta.id:
			"cultural":
				mat.set_shader_parameter("cor", Color(1.0, 0.80, 0.38, 1.0))
			"extremista":
				mat.set_shader_parameter("cor", Color(0.36, 0.88, 1.0, 1.0))
			_:
				mat.set_shader_parameter("cor", Color(0.68, 0.98, 0.58, 1.0))
	_aplicar_energia_estatica(_forca_noturna)


func _nome_fase() -> String:
	if _eh_noite_fixa:
		return "Noite"
	if not _eh_vila:
		return "Manhã"
	var pai := get_parent()
	if pai:
		var ciclo := pai.get_node_or_null("CicloDoCeu")
		if ciclo and ciclo.has_method("fase_atual"):
			var f: FaseDoCeu = ciclo.call("fase_atual")
			if f:
				return f.nome
	return "Manhã"


func _atualizar_clima(imediato: bool) -> void:
	var fase := _nome_fase()
	var alvo := 0.0
	match fase:
		"Pôr do sol", "Tarde":
			alvo = 0.55
		"Noite", "Anoitecer":
			alvo = 1.0
		_:
			alvo = 0.0

	if imediato:
		_aplicar_energia_estatica(alvo)
		return

	if _tween_luzes:
		_tween_luzes.kill()
	_tween_luzes = create_tween().set_trans(Tween.TRANS_SINE)
	_tween_luzes.tween_method(_aplicar_energia_estatica, _forca_noturna, alvo, 2.2)


func _aplicar_energia_estatica(forca: float) -> void:
	_forca_noturna = forca
	var escala := Opcoes.escala_efeitos()
	var energia_casa := 0.0
	if _eh_noite_fixa or forca >= 0.9:
		energia_casa = lerpf(energia_casas_por_do_sol, energia_casas_noite, clampf((forca - 0.5) * 2.0, 0.0, 1.0))
	elif forca > 0.05:
		energia_casa = lerpf(0.0, energia_casas_por_do_sol, clampf(forca / 0.55, 0.0, 1.0))

	for item: Dictionary in _luzes_casas:
		var no := item["no"] as Polygon2D
		var mat := item["mat"] as ShaderMaterial
		var peso: float = item["peso"]
		var e := energia_casa * peso * escala
		no.visible = e > 0.02
		if no.visible:
			mat.set_shader_parameter("energia", e)

	var forca_estrelas := smoothstep(0.65, 1.0, forca)
	for item: Dictionary in _estrelas:
		var no := item["no"] as Polygon2D
		var mat := item["mat"] as ShaderMaterial
		var peso: float = item["peso"]
		var e := forca_estrelas * peso * escala
		no.visible = e > 0.02
		if no.visible:
			mat.set_shader_parameter("energia", e)

	for chave: String in _luzes_obras:
		var item: Dictionary = _luzes_obras[chave]
		var no := item["no"] as Polygon2D
		var mat := item["mat"] as ShaderMaterial
		var e := lerpf(0.18, 0.56, forca) * escala
		no.visible = e > 0.02
		if no.visible:
			mat.set_shader_parameter("energia", e)

	for item: Dictionary in _luzes_vestigios:
		var no := item["no"] as Polygon2D
		var mat := item["mat"] as ShaderMaterial
		var e := lerpf(0.12, 0.44, forca) * escala
		no.visible = e > 0.02
		if no.visible:
			mat.set_shader_parameter("energia", e)
