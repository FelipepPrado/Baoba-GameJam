extends SceneTree
## Aproxima arte provisória do estilo das camadas do Figma ("GJ - Design"):
## paleta quente e apagada, sem contorno de cor única (a borda vira um tom mais
## escuro do próprio material, como nas casas e árvores do Figma), sombra à
## direita e embaixo, brilho em cima e à esquerda. Sobrescreve os PNGs: confira o
## resultado e, se não gostar, recupere o original pelo Git.
##
## Uso, a partir da raiz do projeto ($GODOT como na skill godot-2d-run-check):
##   "$GODOT" --headless --path . --script res://tools/estilizar_pixel_art.gd -- \
##       res://assets/placeholder/aldeia/novo_objeto.png [outro.png ...]
## Depois de um arquivo, `ate_y=N` estiliza só as N primeiras linhas dele
## (foi assim com aldeia_frente.png, para não mexer no rio).
## Rode uma vez só por arquivo: rodar de novo escurece as bordas outra vez.

const PALETA := [
	# verdes da floresta e da grama
	"0f2a14","20401b","2f501c","406c1c","527028","658232","6e8438","75972f","88a64e","a9bd6a",
	# madeiras e terra
	"2e2423","37212b","452f22","4f2d31","5a353a","6d4844","714731","754348","855e55","8d5d56",
	"9b5a4d","986252","995e3e","ab7254","b27a5c","b1886d","c79275","d89177","efc59e",
	# ameixa dos telhados e vermelhos
	"592f46","5d2d44","6e4345","8a3e47","9b464f","c36a58",
	# claros (janelas, flores)
	"ecc8cf","f4ead8","fbf3e0","f0608e","ca86e2","e8c35a","f2d98a",
	# pedra e metal, cinzas quentes
	"3d3538","554b4e","6f6467","8c8183","aa9f9c","c8bfb8","e2dbd2",
	# tecnologia: verde-azulado apagado, até a menta do Figma
	"23393f","2f5058","3f6f78","5a9499","7fbcb8","aaf0d6","d6f5ea",
]

var _paleta: Array[Vector3] = []
var _cores: Array[Color] = []

func _oklab(c: Color) -> Vector3:
	var r := c.srgb_to_linear()
	var l := 0.4122214708 * r.r + 0.5363325363 * r.g + 0.0514459929 * r.b
	var m := 0.2119034982 * r.r + 0.6806995451 * r.g + 0.1073969566 * r.b
	var s := 0.0883024619 * r.r + 0.2817188376 * r.g + 0.6299787005 * r.b
	l = pow(l, 1.0 / 3.0)
	m = pow(m, 1.0 / 3.0)
	s = pow(s, 1.0 / 3.0)
	return Vector3(0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)

func _mais_proxima(c: Color) -> Color:
	# Antes de procurar, tira saturação e esquenta um pouco, como a arte do Figma.
	var ajustada := Color.from_hsv(c.h, c.s * 0.78, lerpf(c.v, 0.62, 0.12))
	ajustada = ajustada.lerp(Color("c79275"), 0.06)
	var lab := _oklab(ajustada)
	var melhor := 0
	var dist := INF
	for i in _paleta.size():
		var d := (_paleta[i] - lab) * Vector3(1.0, 1.4, 1.4)
		if d.length_squared() < dist:
			dist = d.length_squared()
			melhor = i
	return _cores[melhor]

func _cheio(im: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height() and im.get_pixel(x, y).a > 0.5

## Cor do material junto a um pixel de contorno: a cor clara mais comum por perto.
func _material_vizinho(im: Image, x: int, y: int) -> Color:
	var conta := {}
	for raio in [1, 2, 3]:
		for dy in range(-raio, raio + 1):
			for dx in range(-raio, raio + 1):
				if not _cheio(im, x + dx, y + dy):
					continue
				var c := im.get_pixel(x + dx, y + dy)
				if c.get_luminance() >= 0.3:
					conta[c] = conta.get(c, 0) + 1
		if not conta.is_empty():
			break
	var melhor := Color(0.4, 0.3, 0.3)
	var maior := 0
	for c: Color in conta:
		if conta[c] > maior:
			maior = conta[c]
			melhor = c
	return melhor

func estilizar(im: Image, area: Rect2i) -> void:
	var orig := im.duplicate() as Image
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := orig.get_pixel(x, y)
			if c.a <= 0.5:
				continue
			var borda := not (_cheio(orig, x-1, y) and _cheio(orig, x+1, y) and _cheio(orig, x, y-1) and _cheio(orig, x, y+1))
			var nova: Color
			if borda and c.get_luminance() < 0.3:
				# Sem traço escuro em volta: um tom mais escuro do material vizinho.
				nova = _mais_proxima(_material_vizinho(orig, x, y).darkened(0.3))
			else:
				nova = _mais_proxima(c)
				# Luz de cima/esquerda: escurece o lado direito/de baixo, clareia o topo/esquerda.
				var luz := 0.0
				if not _cheio(orig, x+1, y) or orig.get_pixel(x+1, y).get_luminance() < 0.3: luz -= 1.0
				if not _cheio(orig, x, y+1) or orig.get_pixel(x, y+1).get_luminance() < 0.3: luz -= 0.6
				if not _cheio(orig, x, y-1) or orig.get_pixel(x, y-1).get_luminance() < 0.3: luz += 0.7
				if luz <= -0.9: nova = _mais_proxima(c.darkened(0.22))
				elif luz >= 0.6: nova = _mais_proxima(c.lightened(0.16))
			nova.a = 1.0 if c.a > 0.5 else 0.0
			im.set_pixel(x, y, nova)

func _init() -> void:
	for hex: String in PALETA:
		_cores.append(Color(hex))
		_paleta.append(_oklab(Color(hex)))
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var caminho := ProjectSettings.globalize_path(args[i])
		var im := Image.load_from_file(caminho)
		im.convert(Image.FORMAT_RGBA8)
		var area := Rect2i(Vector2i.ZERO, im.get_size())
		if i + 1 < args.size() and args[i + 1].begins_with("ate_y="):
			area.size.y = int(args[i + 1].substr(6))
			i += 1
		estilizar(im, area)
		im.save_png(caminho)
		i += 1
	quit()
