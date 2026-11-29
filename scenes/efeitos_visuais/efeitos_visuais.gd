class_name EfeitosVisuais
extends CanvasLayer

## Camada de pós-processamento abaixo da UI (bloom multi-anel, vinheta atmosférica
## e pulsos reativos ao ciclo do céu, equilíbrio da aldeia e eventos de jogo).

enum Contexto { AUTOMATICO, VILA, CABANA_DIA, CABANA_NOITE, PAISAGEM }

@export var contexto: Contexto = Contexto.AUTOMATICO

@export_group("Bloom")
## Desligado por enquanto: o brilho borrava a pixel art. Os valores abaixo ficam para quando voltar.
@export var usar_bloom := false
@export_range(0.0, 3.0) var bloom_manha := 0.58
@export_range(0.0, 3.0) var bloom_por_do_sol := 0.82
@export_range(0.0, 3.0) var bloom_noite := 0.96
@export_range(1.0, 28.0) var bloom_raio := 14.0
@export_range(0.01, 1.0) var bloom_suavidade := 0.42
@export_range(0.0, 1.0) var bloom_peso_cor := 0.36
@export_range(0.0, 1.0) var bloom_amortecimento := 0.55

@export_group("Vinheta e Cor")
@export_range(0.0, 1.0) var vinheta_dia := 0.14
@export_range(0.0, 1.0) var vinheta_por_do_sol := 0.21
@export_range(0.0, 1.0) var vinheta_noite := 0.27
@export_range(0.0, 0.3) var vinheta_conversa_extra := 0.07
@export_range(0.5, 1.6) var saturacao := 1.04
@export_range(0.8, 1.3) var contraste := 1.01
@export var duracao_transicao := 1.8

var _contexto_resolvido: Contexto = Contexto.VILA
var _em_conversa := false
var _pulso_bloom := 0.0
var _pulso_aberracao := 0.0
var _bloom_base := 0.58
var _vinheta_base := 0.14
var _limiar_base := 0.78
var _tinta_base := Color(1.0, 0.98, 0.92, 1.0)
var _tween_clima: Tween
var _tween_pulso: Tween
var _material: ShaderMaterial

@onready var _tela: ColorRect = $Tela


func _ready() -> void:
	add_to_group(Opcoes.GRUPO_EFEITOS)
	_material = (_tela.material as ShaderMaterial).duplicate() as ShaderMaterial
	_tela.material = _material
	_material.set_shader_parameter("resolucao_base", Vector2(
		ProjectSettings.get_setting("display/window/size/viewport_width", 720),
		ProjectSettings.get_setting("display/window/size/viewport_height", 450)
	))
	_material.set_shader_parameter("bloom_raio", bloom_raio)
	_material.set_shader_parameter("bloom_suavidade", bloom_suavidade)
	_material.set_shader_parameter("bloom_peso_cor", bloom_peso_cor)
	_material.set_shader_parameter("bloom_amortecimento", bloom_amortecimento)

	_contexto_resolvido = _detectar_contexto()
	if _contexto_resolvido == Contexto.VILA:
		Events.parametros_mudaram.connect(func() -> void: _atualizar_clima(false))
		Events.construcao_concluida.connect(func(_p: ProblemaData) -> void: _atualizar_clima(false))
		Events.objeto_encontrado.connect(_pulsar_descoberta)
		Events.construcao_iniciada.connect(_pulsar_obra)
		Events.conversa_iniciada.connect(_ao_iniciar_conversa)
		Events.conversa_terminada.connect(_ao_terminar_conversa)

	_atualizar_clima(true)
	aplicar_opcoes()


func _process(_delta: float) -> void:
	if not _material:
		return
	var escala := Opcoes.escala_efeitos()
	if escala <= 0.001:
		return
	var bloom := (_bloom_base + _pulso_bloom) * escala if usar_bloom else 0.0
	_material.set_shader_parameter("bloom_intensidade", bloom)
	var extra_conversa := vinheta_conversa_extra if _em_conversa else 0.0
	_material.set_shader_parameter("vinheta_intensidade", (_vinheta_base + extra_conversa) * lerpf(0.45, 1.0, escala))
	_material.set_shader_parameter("aberracao", _pulso_aberracao * escala)


func aplicar_opcoes() -> void:
	if not _material:
		return
	var escala := Opcoes.escala_efeitos()
	var ligado := escala > 0.001
	_tela.visible = ligado
	_material.set_shader_parameter("ativo", ligado)
	if not ligado:
		return
	_material.set_shader_parameter("saturacao", lerpf(1.0, saturacao, escala))
	_material.set_shader_parameter("contraste", lerpf(1.0, contraste, escala))
	_material.set_shader_parameter("bloom_limiar", _limiar_base)
	_material.set_shader_parameter("bloom_tinta", _tinta_base)


func _detectar_contexto() -> Contexto:
	if contexto != Contexto.AUTOMATICO:
		return contexto
	var pai := get_parent()
	if not pai:
		return Contexto.VILA
	if pai is SubViewport:
		return Contexto.PAISAGEM
	if pai.name == "Final":
		return Contexto.CABANA_NOITE
	if pai is ConversaNaCabana:
		return Contexto.CABANA_DIA
	return Contexto.VILA


func _nome_fase() -> String:
	match _contexto_resolvido:
		Contexto.CABANA_NOITE:
			return "Noite"
		Contexto.CABANA_DIA, Contexto.PAISAGEM:
			return "Manhã"
		_:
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
	var alvo_bloom := bloom_manha
	var alvo_limiar := 0.79
	var alvo_vinheta := vinheta_dia
	var alvo_tinta := Color(1.0, 0.98, 0.92, 1.0)
	var cor_vinh := Color(0.03, 0.07, 0.06, 1.0)

	match fase:
		"Pôr do sol", "Tarde":
			alvo_bloom = bloom_por_do_sol
			alvo_limiar = 0.68
			alvo_vinheta = vinheta_por_do_sol
			alvo_tinta = Color(1.0, 0.90, 0.76, 1.0)
			cor_vinh = Color(0.08, 0.04, 0.06, 1.0)
		"Noite", "Anoitecer":
			alvo_bloom = bloom_noite
			alvo_limiar = 0.54
			alvo_vinheta = vinheta_noite
			alvo_tinta = Color(0.92, 0.95, 1.0, 1.0)
			cor_vinh = Color(0.02, 0.03, 0.08, 1.0)
		_:
			alvo_bloom = bloom_manha
			alvo_limiar = 0.79
			alvo_vinheta = vinheta_dia
			alvo_tinta = Color(1.0, 0.98, 0.92, 1.0)

	var eq := clampf(float(GameState.equilibrio) / 24.0, -1.0, 1.0)
	if eq > 0.0:
		alvo_tinta = alvo_tinta.lerp(Color(0.76, 0.94, 1.0, 1.0), eq * 0.35)
	elif eq < 0.0:
		alvo_tinta = alvo_tinta.lerp(Color(1.0, 0.90, 0.68, 1.0), -eq * 0.35)

	if imediato:
		_bloom_base = alvo_bloom
		_limiar_base = alvo_limiar
		_vinheta_base = alvo_vinheta
		_tinta_base = alvo_tinta
		_material.set_shader_parameter("bloom_limiar", _limiar_base)
		_material.set_shader_parameter("bloom_tinta", _tinta_base)
		_material.set_shader_parameter("cor_vinheta", cor_vinh)
		return

	if _tween_clima:
		_tween_clima.kill()
	_tween_clima = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	_tween_clima.tween_property(self, "_bloom_base", alvo_bloom, duracao_transicao)
	_tween_clima.tween_property(self, "_limiar_base", alvo_limiar, duracao_transicao)
	_tween_clima.tween_property(self, "_vinheta_base", alvo_vinheta, duracao_transicao)
	_tween_clima.tween_property(self, "_tinta_base", alvo_tinta, duracao_transicao)
	_tween_clima.tween_property(_material, "shader_parameter/bloom_limiar", alvo_limiar, duracao_transicao)
	_tween_clima.tween_property(_material, "shader_parameter/bloom_tinta", alvo_tinta, duracao_transicao)
	_tween_clima.tween_property(_material, "shader_parameter/cor_vinheta", cor_vinh, duracao_transicao)


func _pulsar_descoberta() -> void:
	_disparar_pulso(0.38, 0.25, 0.14, 0.55)


func _pulsar_obra(_problema: ProblemaData, opcao: OpcaoData) -> void:
	var aberr := 0.95 if (opcao and opcao.id == "extremista") else 0.32
	_disparar_pulso(0.48, aberr, 0.22, 0.85)


func _ao_iniciar_conversa(morador: ProblemaData) -> void:
	_em_conversa = true
	if GameState.etapa == GameState.Etapa.LIVRE and morador and not GameState.resolvidos.has(morador.id):
		_disparar_pulso(0.22, 0.45, 0.18, 0.65)


func _ao_terminar_conversa() -> void:
	_em_conversa = false


func _disparar_pulso(forca_bloom: float, forca_aberracao: float, subida: float, descida: float) -> void:
	if _tween_pulso:
		_tween_pulso.kill()
	_tween_pulso = create_tween()
	_tween_pulso.tween_property(self, "_pulso_bloom", forca_bloom, subida).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_pulso.parallel().tween_property(self, "_pulso_aberracao", forca_aberracao, subida).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_pulso.tween_property(self, "_pulso_bloom", 0.0, descida).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_pulso.parallel().tween_property(self, "_pulso_aberracao", 0.0, descida).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
