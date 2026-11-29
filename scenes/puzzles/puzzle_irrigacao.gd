extends Puzzle

## Canais: clique numa peça para girá-la (o botão direito gira ao contrário).
## A água sai da fonte, à esquerda, e precisa chegar às raízes, à direita.
## O caminho é sorteado a cada partida e sempre tem solução.

## Cada bit da máscara é uma saída da peça, na ordem de DIRECOES.
const NORTE := 1
const LESTE := 2
const SUL := 4
const OESTE := 8
const DIRECOES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

@export var colunas := 7
@export var linhas := 4
@export var tamanho_celula := 44.0
## Espaço de cada lado da grade para a fonte e as raízes.
@export var margem_lateral := 78.0
## Chance de uma peça fora do caminho ser um T, que abre desvios.
@export_range(0.0, 1.0) var chance_t := 0.25
@export var cor_agua := Color(0.36, 0.78, 1.0)
@export var cor_seco := Color(0.03, 0.11, 0.22)
@export var cor_raiz := Color(0.5, 0.86, 0.42)
## Nome da fonte de água em cada opção.
@export var nomes_fonte: Dictionary[String, String] = {
	"cultural": "riacho",
	"equilibrada": "cisterna",
	"extremista": "torre do clima",
}
@export var nome_destino := "raízes"

var _pecas := PackedInt32Array()
## Peças do caminho na posição certa, usadas pelo botão Pular.
var _solucao: Dictionary[int, int] = {}
## 0 = seca; n = distância até a fonte (anima o fluxo).
var _agua := PackedInt32Array()
## Rotação visual que ainda falta (anima o giro).
var _giro := PackedFloat32Array()
var _linha_fonte := 0
var _linha_raiz := 0
var _hover := -1
var _giros := 0
var _tempo := 0.0
var _crescer := 0.0


func _process(delta: float) -> void:
	_tempo += delta
	for i in _giro.size():
		if _giro[i] != 0.0:
			_giro[i] = 0.0 if absf(_giro[i]) < 0.01 else lerpf(_giro[i], 0.0, minf(1.0, delta * 16.0))
	if terminado:
		_crescer = minf(1.0, _crescer + delta * 2.2)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = _celula_em((event as InputEventMouseMotion).position)
		return
	var clique := event as InputEventMouseButton
	if not clique or not clique.pressed or terminado:
		return
	var sentido := 0
	if clique.button_index == MOUSE_BUTTON_LEFT:
		sentido = 1
	elif clique.button_index == MOUSE_BUTTON_RIGHT:
		sentido = -1
	var indice := _celula_em(clique.position)
	if sentido == 0 or indice < 0:
		return
	accept_event()
	_pecas[indice] = _girar(_pecas[indice], 1 if sentido > 0 else 3)
	# A peça já está na posição nova; o desenho parte da antiga e gira até ela.
	_giro[indice] -= sentido * PI * 0.5
	_giros += 1
	_som("tocar_giro")
	_inundar()
	_avisar()
	if _chegou():
		_vencer()


func resolver_sozinho() -> void:
	for indice: int in _solucao:
		if _pecas[indice] != _solucao[indice]:
			_pecas[indice] = _solucao[indice]
			_giro[indice] = -PI * 0.5
	_inundar()
	_vencer()


func _montar() -> void:
	custom_minimum_size = Vector2(colunas * tamanho_celula + margem_lateral * 2.0, linhas * tamanho_celula + 24.0)
	var total := colunas * linhas
	_pecas.resize(total)
	_pecas.fill(0)
	_agua.resize(total)
	_agua.fill(0)
	_giro.resize(total)
	_giro.fill(0.0)
	_solucao.clear()
	_hover = -1
	_giros = 0
	_crescer = 0.0
	_linha_fonte = randi() % linhas
	_linha_raiz = randi() % linhas
	var caminho := _sortear_caminho()
	for i in caminho.size():
		var celula := caminho[i]
		var antes := caminho[i - 1] if i > 0 else celula + Vector2i.LEFT
		var depois := caminho[i + 1] if i < caminho.size() - 1 else celula + Vector2i.RIGHT
		var indice := _indice(celula)
		_pecas[indice] = _bit(antes - celula) | _bit(depois - celula)
		_solucao[indice] = _pecas[indice]
	for i in total:
		if _pecas[i] != 0:
			continue
		if randf() < chance_t:
			_pecas[i] = NORTE | LESTE | SUL
		elif randf() < 0.5:
			_pecas[i] = NORTE | SUL
		else:
			_pecas[i] = NORTE | LESTE
	# Embaralha os giros até a água não chegar logo de cara.
	for tentativa in 20:
		for i in total:
			_pecas[i] = _girar(_pecas[i], randi() % 4)
		_inundar()
		if not _chegou():
			break
	_avisar()


## Caminho que só anda para leste: em cada coluna sobe ou desce até uma linha sorteada.
func _sortear_caminho() -> Array[Vector2i]:
	var caminho: Array[Vector2i] = []
	var linha := _linha_fonte
	for coluna in colunas:
		var alvo := _linha_raiz if coluna == colunas - 1 else randi() % linhas
		caminho.append(Vector2i(coluna, linha))
		while linha != alvo:
			linha += signi(alvo - linha)
			caminho.append(Vector2i(coluna, linha))
	return caminho


## Espalha a água a partir da fonte pelas peças encaixadas.
func _inundar() -> void:
	_agua.fill(0)
	var inicio := Vector2i(0, _linha_fonte)
	if (_pecas[_indice(inicio)] & OESTE) == 0:
		return
	_agua[_indice(inicio)] = 1
	var fila: Array[Vector2i] = [inicio]
	while not fila.is_empty():
		var celula: Vector2i = fila.pop_front()
		for direcao in DIRECOES:
			var vizinha := celula + direcao
			if not _dentro(vizinha) or _agua[_indice(vizinha)] > 0:
				continue
			if (_pecas[_indice(celula)] & _bit(direcao)) != 0 and (_pecas[_indice(vizinha)] & _bit(-direcao)) != 0:
				_agua[_indice(vizinha)] = _agua[_indice(celula)] + 1
				fila.append(vizinha)


func _chegou() -> bool:
	var fim := _indice(Vector2i(colunas - 1, _linha_raiz))
	return _agua[fim] > 0 and (_pecas[fim] & LESTE) != 0


func _avisar() -> void:
	status_mudou.emit("Giros: %d" % _giros)


func _girar(mascara: int, vezes: int) -> int:
	for i in vezes:
		mascara = ((mascara << 1) | (mascara >> 3)) & 15
	return mascara


func _bit(direcao: Vector2i) -> int:
	return 1 << DIRECOES.find(direcao)


func _indice(celula: Vector2i) -> int:
	return celula.y * colunas + celula.x


func _dentro(celula: Vector2i) -> bool:
	return celula.x >= 0 and celula.x < colunas and celula.y >= 0 and celula.y < linhas


func _origem() -> Vector2:
	# Na grade de pixel, para os canos de células vizinhas emendarem sem fresta.
	return PixelArte.grade((size - Vector2(colunas, linhas) * tamanho_celula) * 0.5)


func _celula_em(ponto: Vector2) -> int:
	var celula := Vector2i(((ponto - _origem()) / tamanho_celula).floor())
	return _indice(celula) if _dentro(celula) else -1


func _nome_fonte() -> String:
	return nomes_fonte.get(opcao.id if opcao else "", "fonte")


func _draw() -> void:
	if _pecas.is_empty():
		return
	var origem := _origem()
	var grade := Rect2(origem, Vector2(colunas, linhas) * tamanho_celula)
	# Fundo claro: o canal seco é a vala escura dentro dele.
	draw_rect(grade.grow(3.0), Color(cor_linha, 0.1))
	for y in linhas:
		for x in colunas:
			var indice := _indice(Vector2i(x, y))
			var celula := Rect2(origem + Vector2(x, y) * tamanho_celula, Vector2.ONE * tamanho_celula)
			if indice == _hover and not terminado:
				draw_rect(celula, Color(cor_linha, 0.14))
			draw_rect(celula, Color(cor_linha, 0.16), false, 1.0)
			_desenhar_peca(celula.get_center(), indice)
	draw_rect(grade.grow(3.0), Color(cor_linha, 0.7), false, 1.0)
	_desenhar_fonte(origem + Vector2(0.0, (_linha_fonte + 0.5) * tamanho_celula))
	_desenhar_raizes(origem + Vector2(grade.size.x, (_linha_raiz + 0.5) * tamanho_celula))


func _cor_agua_opcao() -> Color:
	match opcao.id if opcao else "":
		"cultural": return Color(0.28, 0.74, 0.82)
		"extremista": return Color(0.42, 0.92, 1.0)
	return cor_agua


func _desenhar_peca(centro: Vector2, indice: int) -> void:
	var mascara := _pecas[indice]
	var cor := cor_seco
	if _agua[indice] > 0:
		var onda := 0.5 + 0.5 * sin(_tempo * 6.0 - _agua[indice] * 0.9)
		cor = _cor_agua_opcao().lightened(onda * 0.25)
	draw_set_transform(PixelArte.grade(centro), _giro[indice])
	# Primeiro o traço da planta (borda clara), depois o canal por dentro. Tudo em
	# retângulos na grade de pixel; o meio da célula cai numa linha da grade.
	for camada in 2:
		var tinta := Color(cor_linha, 0.85) if camada == 0 else cor
		var meia := _meia_largura() + (PixelArte.TAMANHO if camada == 0 else 0.0)
		var meio := tamanho_celula * 0.5
		PixelArte.retangulo(self, Rect2(-meia, -meia, meia * 2.0, meia * 2.0), tinta)
		for i in DIRECOES.size():
			if mascara & (1 << i):
				var d := Vector2(DIRECOES[i])
				var braco := Rect2(-meia, -meia, meia * 2.0, meia * 2.0)
				braco = braco.expand(d * meio + Vector2(d.y, d.x) * meia).expand(d * meio - Vector2(d.y, d.x) * meia)
				PixelArte.retangulo(self, braco, tinta)
	draw_set_transform(Vector2.ZERO)


## Metade da largura do canal, em blocos inteiros de pixel.
func _meia_largura() -> float:
	return maxf(PixelArte.TAMANHO, roundf(tamanho_celula * 0.15 / PixelArte.TAMANHO) * PixelArte.TAMANHO)


func _desenhar_canal(de: Vector2, ate: Vector2, cor: Color) -> void:
	var meia := _meia_largura()
	var faixa := Rect2(de, Vector2.ZERO).expand(ate)
	PixelArte.retangulo(self, faixa.grow_individual(0.0, meia + PixelArte.TAMANHO, 0.0, meia + PixelArte.TAMANHO), Color(cor_linha, 0.85))
	PixelArte.retangulo(self, faixa.grow_individual(0.0, meia, 0.0, meia), cor)


func _desenhar_fonte(borda: Vector2) -> void:
	var centro := PixelArte.grade(borda + Vector2(-margem_lateral * 0.5, 0.0))
	_desenhar_canal(centro, borda, cor_agua)
	PixelArte.circulo(self, centro, 17.0, Color(cor_linha, 0.85))
	PixelArte.circulo(self, centro, 15.0, cor_agua.darkened(0.2))
	for onda in 2:
		var pontos := PackedVector2Array()
		for k in 5:
			var desloca := 2.0 if (k + int(_tempo * 3.0) + onda) % 2 == 0 else 0.0
			pontos.append(centro + Vector2(-8.0 + k * 4.0, -4.0 + onda * 7.0 + desloca))
		PixelArte.caminho(self, pontos, cor_agua.lightened(0.5))
	_texto(centro + Vector2(-margem_lateral * 0.5, 30.0), _nome_fonte(), 11, cor_linha, margem_lateral, HORIZONTAL_ALIGNMENT_CENTER)


func _desenhar_raizes(borda: Vector2) -> void:
	var centro := PixelArte.grade(borda + Vector2(margem_lateral * 0.5, 0.0))
	_desenhar_canal(borda, centro, cor_agua if terminado else cor_seco)
	var viva := cor_raiz if terminado else Color(cor_linha, 0.55)
	# Pulo quando a água chega, depois fica um pouco maior. A escala muda o
	# tamanho do desenho, não o dos blocos.
	var e := 1.0 + sin(_crescer * PI) * 0.35 + _crescer * 0.15
	PixelArte.circulo(self, centro, 12.0 * e, Color(0.32, 0.22, 0.14))
	for lado in [-1.0, 0.0, 1.0]:
		PixelArte.linha(self, centro + Vector2(lado * 4.0, 4.0) * e, centro + Vector2(lado * 9.0, 11.0) * e, viva)
	PixelArte.linha(self, centro, centro + Vector2(0.0, -16.0) * e, viva)
	PixelArte.circulo(self, centro + Vector2(-5.0, -15.0) * e, 4.5 * e, viva)
	PixelArte.circulo(self, centro + Vector2(5.0, -18.0) * e, 4.5 * e, viva)
	_texto(centro + Vector2(-margem_lateral * 0.5, 30.0), nome_destino, 11, cor_linha, margem_lateral, HORIZONTAL_ALIGNMENT_CENTER)
