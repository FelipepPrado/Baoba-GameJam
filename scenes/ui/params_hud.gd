class_name ParamsHud
extends Control

## HUD minimalista estilo Hyper Light Drifter: pixels discretos na mesma densidade do cenário
## (1 pixel de arte = 1,5 px lógico = 3x3 px na janela 1440x900), sobre uma placa de madeira
## igual à do botão de pausa. Passar o mouse por uma linha mostra um balão com o conceito dela.
## Cada linha lê da esquerda para a direita: nome, ícone chapado (sem contorno) e barra contínua.
## - Linha 1: "Satisfação" + coração + barra que enche da esquerda para a direita.
## - Linha 2: "Equilíbrio" + folha + barra que enche do centro para a tradição ou a tecnologia + engrenagem.

## Densidade de pixel idêntica à do mundo na exploração (camera.zoom = 1,5 em 1440x900).
const PX := 1.5
## Estilo de madeira dos menus; a placa do HUD e o balão reaproveitam o do botão de pausa.
const MADEIRA := preload("res://scenes/ui/madeira.tres")
## Centro vertical da primeira linha e distância mínima entre as duas, na grade de pixel.
## Com letra maior, os dois valores crescem (ver _organizar).
const CENTRO_MINIMO := 6
const ESPACO_MINIMO := 11
## Altura mínima da placa, na grade de pixel.
const ALTURA_MINIMA := 24

@export_group("Layout")
## Largura das barras: (2 * lados + 1) * 7 pixels de arte (49). Satisfação e equilíbrio usam a mesma.
@export var lados_equilibrio := 3
@export var duracao_animacao := 0.55
## Fração do equilíbrio considerada em harmonia (0 a 1).
@export_range(0.0, 1.0) var zona_harmonia := 0.38

@export_group("Cores")
## Contorno ameixa escuro (mesma família das sombras das casas da vila).
@export var cor_contorno := Color(0.18, 0.11, 0.16, 0.96)
@export var cor_vazio := Color(0.12, 0.08, 0.12, 0.62)
@export var cor_vazio_borda := Color(0.32, 0.23, 0.28, 0.85)
@export var cor_satisfacao := Color(0.46, 0.84, 0.40)
@export var cor_satisfacao_luz := Color(0.76, 0.97, 0.66)
@export var cor_tradicao := Color(0.92, 0.60, 0.28)
@export var cor_tradicao_luz := Color(0.99, 0.84, 0.54)
@export var cor_tecnologia := Color(0.30, 0.82, 0.98)
@export var cor_tecnologia_luz := Color(0.74, 0.96, 1.0)
@export var cor_harmonia := Color(0.96, 0.92, 0.72)
@export var cor_perda := Color(0.96, 0.42, 0.36)

@export_group("Aviso de mudança")
## Texto rápido ao lado de cada linha quando o valor muda.
@export var aviso_tamanho_fonte := 11
@export var aviso_entrada := 0.22
@export var aviso_espera := 4.0
@export var aviso_saida := 0.8
## Quanto o aviso sobe (bom) ou desce (ruim) enquanto fica na tela, em px lógicos.
@export var aviso_deriva := 4.0
@export var cor_ganho := Color(0.55, 0.95, 0.45)

@export_group("Rótulos")
## Nome fixo de cada linha, antes do ícone.
@export var nome_satisfacao := "Satisfação"
@export var nome_equilibrio := "Equilíbrio"
@export var rotulo_tamanho_fonte := 11
## Folga entre o nome, o ícone e a barra, em pixels de arte.
@export var rotulo_folga := 3
@export var cor_rotulo_satisfacao := Color(0.82, 0.96, 0.72)
@export var cor_rotulo_equilibrio := Color(0.96, 0.92, 0.72)

@export_group("Placa e balão")
## Folga entre a borda da placa de madeira e o conteúdo, em px lógicos.
@export var placa_margem := Vector2(11.0, 8.0)
## Explicação curta mostrada no balão ao passar o mouse; "\n" quebra a linha.
@export_multiline var dica_satisfacao := "Quanto a aldeia está\ncontente com as soluções."
@export_multiline var dica_equilibrio := "Quanto a aldeia pende entre\na cultura e a tecnologia."
## O balão é cinza e menor que a placa, para não roubar o foco do HUD.
@export var balao_tamanho_fonte := 10
@export var balao_entrada := 0.15
@export var balao_fundo := Color(0.2, 0.2, 0.22, 0.82)
@export var balao_borda := Color(0.42, 0.42, 0.45, 0.6)
@export var balao_cor_texto := Color(0.8, 0.8, 0.82)

## Legenda dos ícones 9x9, chapados e sem contorno: '.' vazio, '1' base, '2' luz.
const CORACAO: Array[String] = [
	".222.111.",
	"222111111",
	"221111111",
	"211111111",
	".1111111.",
	"..11111..",
	"...111...",
	"....1....",
]
const FOLHA: Array[String] = [
	".....222.",
	"...22211.",
	"..221111.",
	".2111111.",
	".1111111.",
	".111111..",
	"..1111...",
	".1.......",
	"1........",
]
const ENGRENAGEM: Array[String] = [
	"....1....",
	".1.111.1.",
	"..22111..",
	".1111111.",
	"1111.1111",
	".1111111.",
	"..11111..",
	".1.111.1.",
	"....1....",
]

## 0 a 1.
var satisfacao := 0.0
## -1 (só tradição) a 1 (só tecnologia).
var equilibrio := 0.0
var _tween: Tween
var _alvo_satisfacao := 0.0
var _alvo_equilibrio := 0.0
var _avisos: Array[Control] = [null, null]
## Colunas na grade de pixel: ícones depois do nome mais largo, barras depois dos ícones.
var _x_icone := 0
var _x_barra := 0
## Centro de cada linha na grade de pixel; acompanha a altura do texto.
var _centro: Array[int] = [CENTRO_MINIMO, CENTRO_MINIMO + ESPACO_MINIMO]
var _rotulos: Array[Label] = []
var _organizando := false
var _balao: PanelContainer
var _balao_rotulo: Label
var _balao_linha := -1
var _balao_tween: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_criar_rotulo(nome_satisfacao, cor_rotulo_satisfacao)
	_criar_rotulo(nome_equilibrio, cor_rotulo_equilibrio)
	_criar_balao()
	_organizar()
	mouse_exited.connect(_esconder_balao)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# A fronteira entre as linhas fica no meio dos dois centros.
		var y := (event as InputEventMouseMotion).position.y - placa_margem.y
		var linha := 0 if y < (_centro[0] + _centro[1]) * 0.5 * PX else 1
		if linha != _balao_linha:
			_mostrar_balao(linha)


## Largura das duas barras em pixels de arte.
func _largura_barra() -> int:
	return (lados_equilibrio * 2 + 1) * 7


## Cria o nome fixo de uma linha. O tamanho e a posição saem de _organizar.
func _criar_rotulo(texto: String, cor: Color) -> void:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rotulo.add_theme_font_size_override("font_size", rotulo_tamanho_fonte)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.add_theme_color_override("font_outline_color", cor_contorno)
	rotulo.add_theme_constant_override("outline_size", 4)
	# Letra maior (Opções), outra fonte ou outro texto mudam o tamanho do nome: reorganiza tudo.
	rotulo.minimum_size_changed.connect(_organizar_depois)
	add_child(rotulo)
	_rotulos.append(rotulo)


func _organizar_depois() -> void:
	if not _organizando:
		_organizar.call_deferred()


## Mede os nomes e refaz o layout: colunas dos ícones e das barras, centro de cada linha e
## tamanho da placa. Roda sempre que o tamanho de um nome muda, então o HUD acompanha a letra.
func _organizar() -> void:
	if _organizando or _rotulos.size() < 2:
		return
	_organizando = true
	var larg_nome := 0.0
	var alt_nome := 0.0
	for rotulo in _rotulos:
		var tamanho := rotulo.get_combined_minimum_size()
		rotulo.size = tamanho
		larg_nome = maxf(larg_nome, tamanho.x)
		alt_nome = maxf(alt_nome, tamanho.y)
	_x_icone = ceili(larg_nome / PX) + rotulo_folga
	_x_barra = _x_icone + 9 + rotulo_folga
	# A linha ocupa pelo menos 12 pixels de arte (ícone e barra); nome mais alto abre espaço.
	var alt_linha := ceili(alt_nome / PX) + 1
	var espaco := maxi(ESPACO_MINIMO, alt_linha)
	var centro0 := maxi(CENTRO_MINIMO, ceili(alt_linha / 2.0))
	_centro.assign([centro0, centro0 + espaco])
	for i in _rotulos.size():
		var rotulo := _rotulos[i]
		rotulo.position = Vector2(placa_margem.x, placa_margem.y + _centro[i] * PX - rotulo.size.y / 2.0)
	# Depois da barra vem a folga e a engrenagem (9 px) da linha de equilíbrio.
	var larg := (_x_barra + _largura_barra() + rotulo_folga + 9) * PX
	var alt := maxi(ALTURA_MINIMA, _centro[1] + CENTRO_MINIMO + 1 + (centro0 - CENTRO_MINIMO)) * PX
	custom_minimum_size = Vector2(larg, alt) + placa_margem * 2.0
	queue_redraw()
	_organizando = false


## Atualiza os valores; anima, a não ser quando `imediato`.
func mostrar(nova_satisfacao: float, novo_equilibrio: float, imediato := false) -> void:
	if _tween:
		_tween.kill()
	if not imediato:
		_avisar_mudancas(_alvo_satisfacao, nova_satisfacao, _alvo_equilibrio, novo_equilibrio)
	_alvo_satisfacao = nova_satisfacao
	_alvo_equilibrio = novo_equilibrio
	if imediato:
		satisfacao = nova_satisfacao
		equilibrio = novo_equilibrio
		queue_redraw()
		return
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "satisfacao", nova_satisfacao, duracao_animacao)
	_tween.tween_property(self, "equilibrio", novo_equilibrio, duracao_animacao)
	_tween.tween_method(func(_t: float) -> void: queue_redraw(), 0.0, 1.0, duracao_animacao)


func _draw() -> void:
	# Placa de madeira igual à do botão de pausa.
	MADEIRA.get_stylebox("normal", "Button").draw(get_canvas_item(), Rect2(Vector2.ZERO, custom_minimum_size))
	draw_set_transform(placa_margem)
	var larg := _largura_barra()

	# ---- Linha 1: Satisfação (coração + barra contínua) ----
	var c0 := _centro[0]
	_icone(CORACAO, _x_icone, c0 - 4, cor_satisfacao, cor_satisfacao_luz)
	var cols_sat := roundi(clampf(satisfacao, 0.0, 1.0) * float(larg))
	_trilho(_x_barra, c0 - 3, larg, 6)
	_preencher(_x_barra, c0 - 3, cols_sat, 6, cor_satisfacao, cor_satisfacao_luz)

	# ---- Linha 2: Equilíbrio (folha + barra que cresce do centro + engrenagem) ----
	var c1 := _centro[1]
	var eq := clampf(equilibrio, -1.0, 1.0)
	var em_harmonia := absf(eq) <= zona_harmonia
	_icone(FOLHA, _x_icone, c1 - 4, cor_tradicao, cor_tradicao_luz)
	_trilho(_x_barra, c1 - 3, larg, 6)
	var x_centro := _x_barra + larg / 2
	var cols_eq := roundi(absf(eq) * float(larg / 2))
	if eq < 0.0:
		_preencher(x_centro - cols_eq, c1 - 3, cols_eq, 6, cor_tradicao, cor_tradicao_luz)
	elif eq > 0.0:
		_preencher(x_centro + 1, c1 - 3, cols_eq, 6, cor_tecnologia, cor_tecnologia_luz)
	# Marca do centro, um pixel mais alta que a barra; acende em harmonia.
	draw_rect(Rect2(x_centro * PX, (c1 - 4) * PX, PX, 8.0 * PX), cor_harmonia if em_harmonia else cor_vazio_borda)
	_icone(ENGRENAGEM, _x_barra + larg + rotulo_folga, c1 - 4, cor_tecnologia, cor_tecnologia_luz)


## Balão cinza discreto, só com uma explicação curta.
func _criar_balao() -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = balao_fundo
	estilo.border_color = balao_borda
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	estilo.content_margin_left = 7.0
	estilo.content_margin_right = 7.0
	estilo.content_margin_top = 3.0
	estilo.content_margin_bottom = 4.0
	_balao = PanelContainer.new()
	_balao.add_theme_stylebox_override("panel", estilo)
	_balao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_balao.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_balao.z_index = 20
	_balao.visible = false
	_balao_rotulo = Label.new()
	_balao_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_balao_rotulo.add_theme_font_size_override("font_size", balao_tamanho_fonte)
	_balao_rotulo.add_theme_color_override("font_color", balao_cor_texto)
	_balao_rotulo.add_theme_constant_override("line_spacing", -3)
	_balao.add_child(_balao_rotulo)
	add_child(_balao)


func _mostrar_balao(linha: int) -> void:
	_balao_linha = linha
	_balao_rotulo.text = dica_satisfacao if linha == 0 else dica_equilibrio
	_balao.size = _balao.get_combined_minimum_size()
	_balao.position = Vector2(4.0, custom_minimum_size.y + 3.0)
	if _balao_tween:
		_balao_tween.kill()
	_balao.modulate.a = 0.0
	_balao.visible = true
	_balao_tween = create_tween()
	_balao_tween.tween_property(_balao, "modulate:a", 1.0, balao_entrada)


func _esconder_balao() -> void:
	_balao_linha = -1
	if _balao_tween:
		_balao_tween.kill()
	_balao.visible = false


## Satisfação em %; equilíbrio em % da escala, para o lado da tradição ou da tecnologia.
## No equilíbrio, é bom chegar mais perto do centro (harmonia), qualquer que seja o lado.
func _avisar_mudancas(antiga_sat: float, nova_sat: float, antigo_eq: float, novo_eq: float) -> void:
	var pontos_sat := roundi((nova_sat - antiga_sat) * 100.0)
	if pontos_sat != 0:
		var bom := pontos_sat > 0
		_avisar(0, "%+d%%" % pontos_sat, cor_ganho if bom else cor_perda, bom, _centro[0])
	var pontos_eq := roundi((novo_eq - antigo_eq) * 100.0)
	if pontos_eq != 0:
		var texto := "+%d tecnologia" % pontos_eq if pontos_eq > 0 else "+%d tradição" % -pontos_eq
		var bom := absf(novo_eq) < absf(antigo_eq)
		_avisar(1, texto, cor_tecnologia_luz if pontos_eq > 0 else cor_tradicao_luz, bom, _centro[1])


func _avisar(linha: int, texto: String, cor: Color, bom: bool, centro_y: int) -> void:
	if is_instance_valid(_avisos[linha]):
		_avisos[linha].queue_free()
	var aviso := HBoxContainer.new()
	aviso.add_theme_constant_override("separation", 3)
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seta := Control.new()
	seta.custom_minimum_size = Vector2(7.0, 6.0) * PX
	seta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seta.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	seta.draw.connect(_desenhar_seta.bind(seta, bom, cor_ganho if bom else cor_perda))
	aviso.add_child(seta)
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rotulo.add_theme_font_size_override("font_size", aviso_tamanho_fonte)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.add_theme_color_override("font_outline_color", cor_contorno)
	rotulo.add_theme_constant_override("outline_size", 4)
	aviso.add_child(rotulo)
	add_child(aviso)
	_avisos[linha] = aviso
	aviso.size = aviso.get_combined_minimum_size()
	aviso.pivot_offset = Vector2(0.0, aviso.size.y / 2.0)
	var base := Vector2(custom_minimum_size.x + 4.0, placa_margem.y + centro_y * PX - aviso.size.y / 2.0)
	aviso.modulate.a = 0.0
	if bom:
		_animar_ganho(aviso, rotulo, base)
	else:
		_animar_perda(aviso, rotulo, base)


## Bom: salta para dentro, brilha, flutua para cima e sai subindo.
func _animar_ganho(aviso: Control, rotulo: Label, base: Vector2) -> void:
	aviso.position = base - Vector2(6.0, 0.0)
	aviso.scale = Vector2(0.6, 0.6)
	rotulo.self_modulate = Color(1.7, 1.7, 1.7)
	var t := aviso.create_tween()
	t.tween_property(aviso, "modulate:a", 1.0, aviso_entrada)
	t.parallel().tween_property(aviso, "position:x", base.x, aviso_entrada).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(aviso, "scale", Vector2.ONE, aviso_entrada * 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(rotulo, "self_modulate", Color.WHITE, aviso_entrada * 2.5)
	t.tween_property(aviso, "position:y", base.y - aviso_deriva, aviso_espera).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(aviso, "modulate:a", 0.0, aviso_saida)
	t.parallel().tween_property(aviso, "position:y", base.y - aviso_deriva - 4.0, aviso_saida).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(aviso.queue_free)


## Ruim: cai de cima, treme, escurece um instante, afunda e sai descendo.
func _animar_perda(aviso: Control, rotulo: Label, base: Vector2) -> void:
	aviso.position = base - Vector2(0.0, 6.0)
	rotulo.self_modulate = Color(0.55, 0.55, 0.55)
	var t := aviso.create_tween()
	t.tween_property(aviso, "modulate:a", 1.0, aviso_entrada * 0.6)
	t.parallel().tween_property(aviso, "position:y", base.y, aviso_entrada * 1.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for desvio in [3.0, -3.0, 2.0, -2.0, 1.0, 0.0]:
		t.tween_property(aviso, "position:x", base.x + desvio, 0.04)
	t.parallel().tween_property(rotulo, "self_modulate", Color.WHITE, 0.24)
	t.tween_property(aviso, "position:y", base.y + aviso_deriva, aviso_espera).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(aviso, "modulate:a", 0.0, aviso_saida)
	t.parallel().tween_property(aviso, "position:y", base.y + aviso_deriva + 4.0, aviso_saida).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(aviso.queue_free)


## Seta de pixel 5x4 com contorno, para cima (bom) ou para baixo (ruim).
func _desenhar_seta(seta: Control, para_cima: bool, cor: Color) -> void:
	var desenho: Array[String] = ["..1..", ".111.", "11111", ".111."]
	if not para_cima:
		desenho.reverse()
	for y in desenho.size():
		for x in desenho[y].length():
			if desenho[y][x] == "1":
				seta.draw_rect(Rect2(x * PX, y * PX, 3.0 * PX, 3.0 * PX), cor_contorno)
	for y in desenho.size():
		for x in desenho[y].length():
			if desenho[y][x] == "1":
				seta.draw_rect(Rect2((x + 1) * PX, (y + 1) * PX, PX, PX), cor)


## Trilho vazio da barra, com um contorno fino de 1 pixel.
func _trilho(gx: int, gy: int, gw: int, gh: int) -> void:
	draw_rect(Rect2((gx - 1) * PX, (gy - 1) * PX, (gw + 2) * PX, (gh + 2) * PX), cor_contorno)
	draw_rect(Rect2(gx * PX, gy * PX, gw * PX, gh * PX), cor_vazio)


## Preenchimento contínuo da barra, com um fio de luz no topo.
func _preencher(gx: int, gy: int, cols: int, gh: int, cor: Color, luz: Color) -> void:
	if cols <= 0:
		return
	draw_rect(Rect2(gx * PX, gy * PX, cols * PX, gh * PX), cor)
	draw_rect(Rect2(gx * PX, gy * PX, cols * PX, PX), luz)


## Ícone chapado na grade de pixel do mundo ('1' base, '2' luz), sem contorno.
func _icone(desenho: Array[String], gx: int, gy: int, base: Color, luz: Color) -> void:
	for y in desenho.size():
		for x in desenho[y].length():
			var c := desenho[y][x]
			if c != ".":
				draw_rect(Rect2((gx + x) * PX, (gy + y) * PX, PX, PX), luz if c == "2" else base)
