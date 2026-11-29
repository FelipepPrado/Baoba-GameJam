extends Puzzle

## Canteiros: clique para adubar. O adubo escorre para os vizinhos (cima, baixo e lados)
## e troca o estado de cada um: terra cansada fica fértil, e adubo demais cansa a terra fértil.
## A horta nasce de cliques sorteados a partir de tudo fértil, então sempre tem solução.

@export var colunas := 5
@export var linhas := 3
@export var tamanho_canteiro := 54.0
@export var espaco := 6.0
## Quantos cliques sorteados embaralham a horta. Mais cliques, mais difícil.
@export_range(1, 8) var cliques_embaralhados := 3
@export var cor_fertil := Color(0.2, 0.33, 0.19)
@export var cor_broto := Color(0.56, 0.9, 0.44)
@export var cor_cansada := Color(0.5, 0.38, 0.25)
@export var cor_rachadura := Color(0.3, 0.21, 0.13)

## 1 = fértil, 0 = cansada.
var _fertil := PackedByteArray()
var _inicio := PackedByteArray()
## Pulinho de cada canteiro. Acima de 1 é espera (onda da vitória).
var _salto := PackedFloat32Array()
var _hover := -1
var _jogadas := 0
var _tempo := 0.0


func _process(delta: float) -> void:
	_tempo += delta
	for i in _salto.size():
		_salto[i] = maxf(0.0, _salto[i] - delta * 3.2)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = _canteiro_em((event as InputEventMouseMotion).position)
		return
	var clique := event as InputEventMouseButton
	if not clique or not clique.pressed or clique.button_index != MOUSE_BUTTON_LEFT or terminado:
		return
	var indice := _canteiro_em(clique.position)
	if indice < 0:
		return
	accept_event()
	_adubar(indice, true)
	_jogadas += 1
	_som("tocar_terra")
	_avisar()
	if _fertil.count(0) == 0:
		_comemorar()
		_vencer()


## Volta para a horta do começo, não sorteia outra.
func recomecar() -> void:
	if terminado:
		return
	_fertil = _inicio.duplicate()
	_jogadas = 0
	_salto.fill(0.6)
	_avisar()


func resolver_sozinho() -> void:
	_fertil.fill(1)
	_comemorar()
	_vencer()


func _montar() -> void:
	var passo := tamanho_canteiro + espaco
	custom_minimum_size = Vector2(colunas, linhas) * passo + Vector2(0.0, 12.0)
	var total := colunas * linhas
	_fertil.resize(total)
	_salto.resize(total)
	_salto.fill(0.0)
	for tentativa in 20:
		_fertil.fill(1)
		var ordem := range(total)
		ordem.shuffle()
		for i in mini(cliques_embaralhados, total):
			_adubar(ordem[i], false)
		if _fertil.count(0) > 0:
			break
	_inicio = _fertil.duplicate()
	_jogadas = 0
	_hover = -1
	_avisar()


func _adubar(indice: int, animar: bool) -> void:
	for i in _afetados(indice):
		_fertil[i] = 1 - _fertil[i]
		if animar:
			_salto[i] = 1.0


## O canteiro clicado e os vizinhos de cima, baixo e lados.
func _afetados(indice: int) -> Array[int]:
	var celula := _celula(indice)
	var lista: Array[int] = []
	for direcao: Vector2i in [Vector2i.ZERO, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var vizinha := celula + direcao
		if vizinha.x >= 0 and vizinha.x < colunas and vizinha.y >= 0 and vizinha.y < linhas:
			lista.append(vizinha.y * colunas + vizinha.x)
	return lista


## Onda da esquerda para a direita quando a horta inteira fica fértil.
func _comemorar() -> void:
	for i in _salto.size():
		_salto[i] = 1.0 + _celula(i).x * 0.3


func _avisar() -> void:
	var ferteis := _fertil.count(1)
	status_mudou.emit("Jogadas: %d   ·   Canteiros férteis: %d/%d" % [_jogadas, ferteis, _fertil.size()])


func _celula(indice: int) -> Vector2i:
	return Vector2i(indice % colunas, floori(indice / float(colunas)))


func _retangulo(indice: int) -> Rect2:
	var passo := tamanho_canteiro + espaco
	var grade := Vector2(colunas, linhas) * passo - Vector2.ONE * espaco
	var origem := (size - grade) * 0.5
	return Rect2(origem + Vector2(_celula(indice)) * passo, Vector2.ONE * tamanho_canteiro)


func _canteiro_em(ponto: Vector2) -> int:
	for i in _fertil.size():
		if _retangulo(i).has_point(ponto):
			return i
	return -1


func _draw() -> void:
	if _fertil.is_empty():
		return
	var afetados: Array[int] = []
	if _hover >= 0 and not terminado:
		afetados = _afetados(_hover)
	for i in _fertil.size():
		var retangulo := _retangulo(i)
		var escala := 1.0 + sin(clampf(_salto[i], 0.0, 1.0) * PI) * 0.14
		draw_set_transform(PixelArte.grade(retangulo.get_center()), 0.0, Vector2.ONE * escala)
		var local := Rect2(-retangulo.size * 0.5, retangulo.size)
		if _fertil[i]:
			_desenhar_fertil(local, i)
		else:
			_desenhar_cansada(local, i)
		if afetados.has(i):
			draw_rect(local, Color(_cor_da_opcao(), 0.18))
			draw_rect(local, _cor_da_opcao(), false, 2.0 if i == _hover else 1.0)
		else:
			draw_rect(local, Color(cor_linha, 0.7), false, 1.0)
		draw_set_transform(Vector2.ZERO)


func _desenhar_fertil(retangulo: Rect2, indice: int) -> void:
	draw_rect(retangulo, cor_fertil)
	var tamanho := retangulo.size
	for sulco in 3:
		var y := retangulo.position.y + tamanho.y * (0.3 + sulco * 0.25)
		PixelArte.retangulo(self, Rect2(retangulo.position.x + 5.0, y - 1.0, tamanho.x - 10.0, 2.0), cor_fertil.darkened(0.3))
	# Brotos balançando, um por sulco: o topo pula de bloco em bloco.
	for broto in 3:
		var base := retangulo.position + Vector2(tamanho.x * (0.25 + broto * 0.25), tamanho.y * (0.3 + broto * 0.25))
		var balanco := roundf(sin(_tempo * 2.2 + indice + broto)) * PixelArte.TAMANHO
		var topo := base + Vector2(balanco, -8.0)
		PixelArte.linha(self, base, topo, cor_broto)
		PixelArte.circulo(self, topo + Vector2(-3.0, 0.0), 2.8, cor_broto)
		PixelArte.circulo(self, topo + Vector2(3.0, -1.0), 2.8, cor_broto)
	# Detalhe visual conforme a escolha (compostagem / medidor de pH / nanorrobôs).
	match opcao.id if opcao else "":
		"cultural":
			for k in 3:
				var p := retangulo.position + Vector2(8.0 + k * 16.0, tamanho.y - 6.0 - (k % 2) * 3.0)
				draw_rect(Rect2(p, Vector2(2.5, 2.5)), Color(0.76, 0.60, 0.32, 0.85))
		"equilibrada":
			var led := retangulo.end - Vector2(7.0, 7.0)
			PixelArte.circulo(self, led, 3.0, Color(0.12, 0.20, 0.16))
			PixelArte.circulo(self, led, 1.8, Color(0.55, 0.96, 0.58))
		"extremista":
			var pulso := 0.35 + 0.35 * sin(_tempo * 5.0 + indice * 0.9)
			var c_nano := Color(0.45, 0.92, 1.0, pulso)
			PixelArte.linha(self, retangulo.position + Vector2(6.0, 6.0), Vector2(retangulo.end.x - 6.0, retangulo.position.y + 6.0), c_nano)
			for k in 3:
				var nx := retangulo.position.x + 10.0 + k * 15.0 + sin(_tempo * 3.0 + k + indice) * 2.0
				var ny := retangulo.end.y - 8.0
				PixelArte.circulo(self, Vector2(nx, ny), 1.6, c_nano)


func _desenhar_cansada(retangulo: Rect2, indice: int) -> void:
	draw_rect(retangulo, cor_cansada)
	var tamanho := retangulo.size
	# Rachaduras com o mesmo desenho, espelhado em canteiros alternados.
	var lado := 1.0 if indice % 2 == 0 else -1.0
	var rachaduras: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(-0.4, -0.25), Vector2(-0.12, -0.05), Vector2(0.02, -0.2), Vector2(0.36, 0.05)]),
		PackedVector2Array([Vector2(-0.12, -0.05), Vector2(-0.2, 0.32)]),
		PackedVector2Array([Vector2(0.1, 0.38), Vector2(0.18, 0.12), Vector2(0.4, 0.22)]),
	]
	for rachadura in rachaduras:
		var pontos := PackedVector2Array()
		for ponto in rachadura:
			pontos.append(retangulo.get_center() + Vector2(ponto.x * lado, ponto.y) * tamanho)
		PixelArte.caminho(self, pontos, cor_rachadura)
