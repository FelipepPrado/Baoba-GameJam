class_name FolhaBlueprint
extends RefCounted

## Desenho da folha do aparelho (prancheta das plantas e puzzle da entrega).
## Azul translúcido, como uma projeção: o cenário aparece por baixo, mas a grade,
## as linhas de varredura e as cantoneiras deixam claro que há algo por cima.

## Desenha a folha em `papel`, revelada até `largura` (de 0 à largura da folha).
static func desenhar(tela: CanvasItem, papel: Rect2, largura: float, cor_papel: Color, cor_linha: Color, passo_grade: float) -> void:
	if largura <= 0.0:
		return
	var visivel := Rect2(papel.position, Vector2(largura, papel.size.y))
	# Papel: um pouco mais escuro em cima e mais claro embaixo.
	var metade := papel.size.y * 0.5
	_faixa(tela, visivel, 0.0, metade, cor_papel)
	_faixa(tela, visivel, metade, papel.size.y, Color(cor_papel.lightened(0.08), cor_papel.a * 0.94))
	# Linhas de varredura bem fracas, a cada 3 px.
	var varredura := Color(cor_linha, 0.05)
	var y := 1.0
	while y < papel.size.y:
		tela.draw_rect(Rect2(visivel.position.x, visivel.position.y + y, largura, 1.0), varredura)
		y += 3.0
	# Grade: linha forte a cada 4 quadrados.
	var fina := Color(cor_linha, 0.14)
	var grossa := Color(cor_linha, 0.3)
	var x := 0.0
	var i := 0
	while x <= largura:
		tela.draw_rect(Rect2(papel.position.x + roundf(x), papel.position.y, 1.0, papel.size.y), grossa if i % 4 == 0 else fina)
		x += passo_grade
		i += 1
	y = 0.0
	i = 0
	while y <= papel.size.y:
		tela.draw_rect(Rect2(papel.position.x, papel.position.y + roundf(y), largura, 1.0), grossa if i % 4 == 0 else fina)
		y += passo_grade
		i += 1
	# Borda fina e cantoneiras de pixel nos quatro cantos.
	tela.draw_rect(visivel, Color(cor_linha, 0.45), false, 1.0)
	if largura >= papel.size.x - 0.5:
		cantoneiras(tela, papel, cor_linha)
	# Traço sendo desenhado enquanto a folha abre.
	else:
		tela.draw_rect(Rect2(papel.position.x + largura - 1.0, papel.position.y, 2.0, papel.size.y), cor_linha)

static func _faixa(tela: CanvasItem, area: Rect2, de: float, ate: float, cor: Color) -> void:
	tela.draw_rect(Rect2(area.position.x, area.position.y + de, area.size.x, ate - de), cor)

## Cantoneiras em L, com 2 px de espessura, um pouco para fora da folha.
static func cantoneiras(tela: CanvasItem, papel: Rect2, cor: Color, braco := 14.0, espessura := 2.0) -> void:
	var r := papel.grow(3.0)
	for canto: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var esquerda := canto.x == r.position.x
		var cima := canto.y == r.position.y
		var x_braco := canto.x if esquerda else canto.x - braco
		var x_haste := canto.x if esquerda else canto.x - espessura
		var y_braco := canto.y if cima else canto.y - espessura
		var y_haste := canto.y if cima else canto.y - braco
		tela.draw_rect(Rect2(x_braco, y_braco, braco, espessura), cor)
		tela.draw_rect(Rect2(x_haste, y_haste, espessura, braco), cor)

## Rótulo legível sobre o cenário: contorno azul-escuro em volta do texto.
static func contornar(label: Label) -> void:
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.16, 0.9))
	label.add_theme_constant_override("outline_size", 4)

## Altura que o texto de um Label ocupa na largura dada, com a fonte e o tamanho de letra de agora.
## Serve para dimensionar a folha pelo conteúdo: o Label com quebra de linha só sabe a altura
## depois de ter largura, e a folha precisa dela antes de se posicionar.
static func altura_do_texto(label: Label, largura: float) -> float:
	var fonte := label.get_theme_font(&"font")
	var tamanho := label.get_theme_font_size(&"font_size")
	var linha := fonte.get_height(tamanho)
	if label.text.is_empty() or largura <= 0.0:
		return linha
	var quebra := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var altura := fonte.get_multiline_string_size(label.text, label.horizontal_alignment, largura, tamanho, -1, quebra).y
	var linhas := maxi(1, roundi(altura / linha))
	return altura + float(label.get_theme_constant(&"line_spacing") * linhas)
