class_name Blueprint
extends Control

## Prancheta de blueprint com as plantas (opções) de um problema.
## O aparelho "desenha" a folha quadriculada e as plantas aparecem uma por vez.
## Uso: mostrar(problema). Emite escolhida(opcao) ou adiada().

signal escolhida(opcao: OpcaoData)
signal adiada

@export_group("Folha")
@export var tamanho_folha := Vector2(600, 300)
## Translúcido: o cenário aparece por baixo da folha.
@export var cor_papel := Color(0.05, 0.19, 0.38, 0.82)
@export var cor_linha := Color(0.55, 0.85, 1.0)
@export var passo_grade := 12.0
@export_group("Plantas")
## Tamanho mínimo de cada planta; cresce sozinha quando a letra ou a descrição pedem mais espaço.
@export var tamanho_planta := Vector2(178, 196)
## Altura que o desenho da construção ocupa quando há espaço, e o mínimo quando falta.
@export var altura_desenho := 92.0
@export var altura_desenho_minima := 48.0
@export var cor_desenho := Color(0.78, 0.93, 1.0, 0.95)
@export var rotulos: PackedStringArray = ["PLANTA A", "PLANTA B", "PLANTA C"]
@export_group("Ritmo")
@export var duracao_desenho := 0.6
@export var atraso_entre_plantas := 0.18

var _revelado := 0.0:
	set(valor):
		_revelado = valor
		queue_redraw()
var _conteudo: VBoxContainer
var _titulo: Label
var _relato: Label
var _plantas: HBoxContainer
var _adiar: Button
var _escolhendo := false
var _abertura := 0
## Altura da folha: o mínimo de `tamanho_folha`, ou mais quando o texto não cabe.
var _altura_folha := 0.0
## Ordem embaralhada das opções por problema, mantida estável se o jogador escolher "Pensar depois".
var _ordem_por_problema: Dictionary[String, Array] = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	_conteudo = VBoxContainer.new()
	_conteudo.add_theme_constant_override("separation", 8)
	add_child(_conteudo)
	_titulo = _label(11, cor_linha)
	_titulo.theme_type_variation = &"Titulo"
	_relato = _label(14, Color(0.9, 0.96, 1.0), true)
	_relato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_conteudo.add_child(_titulo)
	_conteudo.add_child(_relato)
	_plantas = HBoxContainer.new()
	_plantas.alignment = BoxContainer.ALIGNMENT_CENTER
	_plantas.add_theme_constant_override("separation", 14)
	_conteudo.add_child(_plantas)
	_adiar = Button.new()
	_adiar.text = "Pensar depois"
	_adiar.size_flags_horizontal = Control.SIZE_SHRINK_END
	_adiar.add_theme_font_size_override("font_size", 11)
	_adiar.pressed.connect(func() -> void: if not _escolhendo: adiada.emit())
	_conteudo.add_child(_adiar)
	resized.connect(_posicionar)


func mostrar(problema: ProblemaData) -> void:
	# Remove na hora: com queue_free os cartões antigos ficariam até o fim do
	# frame e alargariam o conteúdo, empurrando as plantas para a direita.
	for filho in _plantas.get_children():
		_plantas.remove_child(filho)
		filho.queue_free()
	_abertura += 1
	_escolhendo = false
	modulate.a = 1.0
	_titulo.text = problema.titulo if not problema.titulo.is_empty() else problema.id.to_upper()
	_relato.text = problema.relato
	var opcoes := _opcoes_embaralhadas(problema)
	var cartoes: Array[Button] = []
	for i in opcoes.size():
		var cartao := _planta(opcoes[i], rotulos[i] if i < rotulos.size() else "PLANTA")
		cartao.modulate.a = 0.0
		_plantas.add_child(cartao)
		cartoes.append(cartao)
	_conteudo.modulate.a = 0.0
	_revelado = 0.0
	show()
	get_tree().call_group("sfx", "tocar_blueprint")
	_posicionar()
	# Recalcula depois que os containers medirem os cartões novos.
	_posicionar.call_deferred()

	var tween := create_tween()
	tween.tween_property(self, "_revelado", 1.0, duracao_desenho).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_conteudo, "modulate:a", 1.0, 0.15)
	for cartao in cartoes:
		tween.tween_property(cartao, "modulate:a", 1.0, atraso_entre_plantas)
	await tween.finished
	if not cartoes.is_empty() and is_visible_in_tree():
		cartoes[0].grab_focus()


func esconder() -> void:
	if not visible:
		return
	get_tree().call_group("sfx", "tocar_aparelho_fechar")
	var abertura := _abertura
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	await tween.finished
	# Se a prancheta abriu de novo durante o fade, não esconde a nova.
	if abertura == _abertura:
		hide()
		modulate.a = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if visible and not _escolhendo and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		adiada.emit()


func _opcoes_embaralhadas(problema: ProblemaData) -> Array[OpcaoData]:
	if not _ordem_por_problema.has(problema.id):
		var lista: Array[OpcaoData] = []
		lista.assign(problema.opcoes)
		lista.shuffle()
		_ordem_por_problema[problema.id] = lista
	var resultado: Array[OpcaoData] = []
	resultado.assign(_ordem_por_problema[problema.id])
	return resultado


func _folha() -> Rect2:
	var altura := maxf(tamanho_folha.y, _altura_folha)
	var tamanho := Vector2(tamanho_folha.x, altura).min(size - Vector2(24, 24))
	return Rect2((size - tamanho) * 0.5, tamanho)


## Mede os textos com a letra de agora e dimensiona a folha e as plantas pelo conteúdo.
## Letra grande ou descrição longa aumentam a folha (até o limite da tela) em vez de vazar.
func _medir() -> void:
	var margem := 28.0
	var largura := minf(tamanho_folha.x, size.x - 24.0) - margem
	_titulo.custom_minimum_size.y = FolhaBlueprint.altura_do_texto(_titulo, largura)
	_relato.custom_minimum_size.y = FolhaBlueprint.altura_do_texto(_relato, largura)
	var separacao := float(_conteudo.get_theme_constant(&"separation"))
	var fixo := _titulo.custom_minimum_size.y + _relato.custom_minimum_size.y \
			+ _adiar.get_combined_minimum_size().y + separacao * 3.0
	# Cada planta: margens da coluna, título, desenho e descrição. Todas ficam da altura da maior.
	var texto_maximo := 0.0
	for cartao in _plantas.get_children():
		var titulo: Label = cartao.get_meta(&"titulo")
		var descricao: Label = cartao.get_meta(&"descricao")
		var largura_planta: float = (cartao as Button).custom_minimum_size.x - 20.0
		var gasto := FolhaBlueprint.altura_do_texto(titulo, largura_planta) \
				+ FolhaBlueprint.altura_do_texto(descricao, largura_planta)
		texto_maximo = maxf(texto_maximo, gasto)
	var reserva := 16.0 + 6.0 * 2.0 + texto_maximo
	var ideal := maxf(tamanho_planta.y, reserva + altura_desenho)
	var minima := reserva + altura_desenho_minima
	var disponivel := size.y - 24.0 - margem - fixo
	var altura_planta := clampf(ideal, minima, maxf(minima, disponivel))
	for cartao in _plantas.get_children():
		(cartao as Button).custom_minimum_size.y = altura_planta
	_altura_folha = fixo + altura_planta + margem


func _posicionar() -> void:
	if not _conteudo:
		return
	_medir()
	var folha := _folha().grow(-14.0)
	_conteudo.position = folha.position
	# Volta ao tamanho da folha; o container nunca encolhe sozinho.
	_conteudo.size = Vector2.ZERO
	_conteudo.size = folha.size
	queue_redraw()


func _draw() -> void:
	var folha := _folha()
	FolhaBlueprint.desenhar(self, folha, folha.size.x * _revelado, cor_papel, cor_linha, passo_grade)


func _planta(opcao: OpcaoData, rotulo: String) -> Button:
	var cartao := Button.new()
	cartao.custom_minimum_size = tamanho_planta
	cartao.add_theme_stylebox_override("normal", _estilo(Color(cor_linha, 0.45), 0.0))
	cartao.add_theme_stylebox_override("hover", _estilo(cor_linha, 0.08))
	cartao.add_theme_stylebox_override("focus", _estilo(Color(1.0, 0.86, 0.5), 0.1))
	cartao.add_theme_stylebox_override("pressed", _estilo(Color(1.0, 0.86, 0.5), 0.2))
	cartao.pressed.connect(_escolher.bind(cartao, opcao))
	cartao.focus_entered.connect(func() -> void: _destacar(cartao, true))
	cartao.focus_exited.connect(func() -> void: _destacar(cartao, false))
	cartao.mouse_entered.connect(cartao.grab_focus)

	var coluna := VBoxContainer.new()
	coluna.set_anchors_preset(Control.PRESET_FULL_RECT)
	coluna.offset_left = 10
	coluna.offset_right = -10
	coluna.offset_top = 8
	coluna.offset_bottom = -8
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_theme_constant_override("separation", 6)
	cartao.add_child(coluna)

	var titulo := _label(10, cor_linha)
	titulo.theme_type_variation = &"Titulo"
	titulo.text = rotulo
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(titulo)
	var desenho := TextureRect.new()
	desenho.texture = opcao.construcao
	desenho.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	desenho.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	desenho.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Ocupa o que sobra da planta; _medir reserva o resto para os textos.
	desenho.custom_minimum_size = Vector2(0, altura_desenho_minima)
	desenho.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desenho.material = _material_desenho()
	desenho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(desenho)
	var descricao := _label(14, Color(0.95, 0.98, 1.0), true)
	descricao.text = opcao.descricao
	descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	descricao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(descricao)
	cartao.set_meta(&"titulo", titulo)
	cartao.set_meta(&"descricao", descricao)
	return cartao


func _escolher(cartao: Button, opcao: OpcaoData) -> void:
	if _escolhendo:
		return
	_escolhendo = true
	var tween := create_tween()
	tween.tween_property(cartao, "modulate", Color(1.6, 1.5, 1.2), 0.08)
	tween.tween_property(cartao, "modulate", Color.WHITE, 0.25)
	await tween.finished
	escolhida.emit(opcao)


func _destacar(cartao: Button, ligado: bool) -> void:
	if ligado and is_visible_in_tree():
		get_tree().call_group("sfx", "tocar_foco")
	var tween := cartao.create_tween()
	tween.tween_property(cartao, "scale", Vector2.ONE * (1.04 if ligado else 1.0), 0.12)
	cartao.pivot_offset = cartao.size * 0.5


func _estilo(borda: Color, preenchimento: float) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(cor_linha, preenchimento)
	estilo.border_color = borda
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(0)
	return estilo


## Deixa o desenho da construção monocromático, como traço de planta.
func _material_desenho() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform vec4 tinta : source_color;
void fragment() {
	vec4 cor = texture(TEXTURE, UV);
	float luz = dot(cor.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(tinta.rgb * (0.45 + luz * 0.75), cor.a * tinta.a);
}"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("tinta", cor_desenho)
	return material


func _label(tamanho: int, cor: Color, narrativa := false) -> Label:
	var label := Label.new()
	if narrativa:
		label.theme_type_variation = &"Narrativa"
	label.add_theme_font_size_override("font_size", tamanho)
	label.add_theme_color_override("font_color", cor)
	FolhaBlueprint.contornar(label)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
