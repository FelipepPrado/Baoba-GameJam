extends Puzzle

## Horta: as pragas saem das bordas e andam até as plantas. Clique nelas para recolher.
## Pegue a quantidade pedida para terminar. Se a horta inteira for comida, ela é replantada.

class Praga:
	var posicao: Vector2
	var direcao := Vector2.RIGHT
	## Cada praga para num ponto um pouco diferente em volta da planta.
	var desvio: Vector2
	var alvo := 0
	var velocidade := 30.0
	var fase := 0.0
	var comendo := false

class Efeito:
	var posicao: Vector2
	var tempo := 0.0
	var acerto := false

@export var tamanho_horta := Vector2(540, 214)
@export var quantidade_plantas := 4
@export var pragas_para_vencer := 12
## Segundos entre uma praga e outra, no começo e perto do fim.
@export var intervalo_inicial := 1.15
@export var intervalo_final := 0.6
@export var maximo_na_tela := 6
@export var velocidade_minima := 26.0
@export var velocidade_maxima := 42.0
@export var raio_clique := 15.0
## Quanto da planta uma praga come por segundo (a planta inteira vale 1).
@export var mordida_por_segundo := 0.3
## Pausa antes de replantar a horta comida.
@export var tempo_replantar := 1.4
@export var cor_praga := Color(0.88, 0.4, 0.26)
@export var cor_planta := Color(0.5, 0.86, 0.42)
@export var cor_terra := Color(0.28, 0.2, 0.13)

var _vida := PackedFloat32Array()
var _pragas: Array[Praga] = []
var _efeitos: Array[Efeito] = []
var _pegas := 0
var _espera := 0.0
var _replantar_em := 0.0
var _tempo := 0.0


func _process(delta: float) -> void:
	_tempo += delta
	for i in range(_efeitos.size() - 1, -1, -1):
		_efeitos[i].tempo += delta
		if _efeitos[i].tempo >= 0.5:
			_efeitos.remove_at(i)
	queue_redraw()
	if terminado or _vida.is_empty():
		return
	if _replantar_em > 0.0:
		_replantar_em -= delta
		if _replantar_em <= 0.0:
			comecar(opcao)
		return
	_espera -= delta
	if _espera <= 0.0 and _pragas.size() < maximo_na_tela:
		_soltar_praga()
		var progresso := float(_pegas) / float(pragas_para_vencer)
		_espera = lerpf(intervalo_inicial, intervalo_final, progresso) * randf_range(0.75, 1.25)
	for praga in _pragas:
		_mover(praga, delta)
	if _planta_viva() < 0:
		_pragas.clear()
		_replantar_em = tempo_replantar
		_som("tocar_erro")
		status_mudou.emit("A praga comeu a horta! Replantando...")


func _gui_input(event: InputEvent) -> void:
	var clique := event as InputEventMouseButton
	if not clique or not clique.pressed or clique.button_index != MOUSE_BUTTON_LEFT or terminado:
		return
	accept_event()
	var pega: Praga = null
	var distancia := raio_clique
	for praga in _pragas:
		var ate := praga.posicao.distance_to(clique.position)
		if ate <= distancia:
			distancia = ate
			pega = praga
	_efeito(clique.position, pega != null)
	if not pega:
		_som("tocar_erro")
		return
	_pragas.erase(pega)
	_pegas += 1
	_som("tocar_dica")
	_avisar()
	if _pegas >= pragas_para_vencer:
		_espantar_todas()
		_vencer()


func resolver_sozinho() -> void:
	_pegas = pragas_para_vencer
	_espantar_todas()
	_avisar()
	_vencer()


func _montar() -> void:
	custom_minimum_size = tamanho_horta
	_vida.resize(quantidade_plantas)
	_vida.fill(1.0)
	_pragas.clear()
	_efeitos.clear()
	_pegas = 0
	# Um respiro antes da primeira praga, enquanto a prancheta aparece.
	_espera = 1.0
	_replantar_em = 0.0
	_avisar()


func _soltar_praga() -> void:
	var praga := Praga.new()
	match randi() % 4:
		0: praga.posicao = Vector2(0.0, randf_range(16.0, size.y - 16.0))
		1: praga.posicao = Vector2(size.x, randf_range(16.0, size.y - 16.0))
		2: praga.posicao = Vector2(randf_range(16.0, size.x - 16.0), 0.0)
		_: praga.posicao = Vector2(randf_range(16.0, size.x - 16.0), size.y)
	praga.alvo = _planta_viva()
	praga.desvio = Vector2.from_angle(randf() * TAU) * randf_range(4.0, 9.0)
	praga.velocidade = randf_range(velocidade_minima, velocidade_maxima)
	praga.fase = randf() * TAU
	_pragas.append(praga)


func _mover(praga: Praga, delta: float) -> void:
	if praga.alvo < 0 or _vida[praga.alvo] <= 0.0:
		praga.alvo = _planta_viva()
		praga.comendo = false
		if praga.alvo < 0:
			return
	praga.fase += delta * 12.0
	var ate := _posicao_planta(praga.alvo) + praga.desvio - praga.posicao
	if ate.length() <= 3.0:
		praga.comendo = true
		_vida[praga.alvo] = maxf(0.0, _vida[praga.alvo] - mordida_por_segundo * delta)
		return
	# Anda em ziguezague até a planta.
	var lado := ate.orthogonal().normalized() * sin(praga.fase * 0.4) * 0.45
	praga.direcao = (ate.normalized() + lado).normalized()
	praga.posicao += praga.direcao * minf(praga.velocidade * delta, ate.length())


## Uma planta ainda viva, sorteada. -1 se a horta foi toda comida.
func _planta_viva() -> int:
	var vivas: Array[int] = []
	for i in _vida.size():
		if _vida[i] > 0.0:
			vivas.append(i)
	return vivas.pick_random() if not vivas.is_empty() else -1


func _posicao_planta(indice: int) -> Vector2:
	return Vector2(size.x * (indice + 1) / float(_vida.size() + 1), size.y * 0.55)


func _espantar_todas() -> void:
	for praga in _pragas:
		_efeito(praga.posicao, true)
	_pragas.clear()


func _efeito(posicao: Vector2, acerto: bool) -> void:
	var efeito := Efeito.new()
	efeito.posicao = posicao
	efeito.acerto = acerto
	_efeitos.append(efeito)


func _avisar() -> void:
	status_mudou.emit("Pragas recolhidas: %d/%d" % [_pegas, pragas_para_vencer])


func _draw() -> void:
	if _vida.is_empty():
		return
	var horta := Rect2(Vector2.ZERO, size)
	draw_rect(horta, Color(cor_papel.darkened(0.35), 0.6))
	draw_rect(horta, Color(cor_linha, 0.6), false, 1.0)
	var faixa := Rect2(18.0, size.y * 0.55 - 24.0, size.x - 36.0, 48.0)
	draw_rect(faixa, Color(cor_terra, 0.85))
	draw_rect(faixa, Color(cor_linha, 0.35), false, 1.0)
	for i in _vida.size():
		_desenhar_planta(_posicao_planta(i), _vida[i])
	for praga in _pragas:
		_desenhar_praga(praga)
	for efeito in _efeitos:
		_desenhar_efeito(efeito)


func _desenhar_planta(centro: Vector2, vida: float) -> void:
	if vida <= 0.0:
		# Talo seco e caído.
		draw_line(centro, centro + Vector2(6.0, -8.0), Color(0.55, 0.42, 0.25), 2.0)
		draw_line(centro + Vector2(6.0, -8.0), centro + Vector2(12.0, -4.0), Color(0.55, 0.42, 0.25), 2.0)
		return
	var raio := 14.0 * (0.45 + 0.55 * vida)
	var folha := cor_planta.darkened(0.25)
	for k in 5:
		var angulo := -PI * 0.5 + (k - 2) * 0.55
		draw_circle(centro + Vector2.from_angle(angulo) * raio * 0.55, raio * 0.55, folha)
	draw_circle(centro, raio * 0.7, cor_planta)
	draw_circle(centro + Vector2(-raio * 0.2, -raio * 0.2), raio * 0.25, cor_planta.lightened(0.35))
	# Anel da vida: diminui enquanto a praga come.
	draw_arc(centro, 20.0, -PI * 0.5, -PI * 0.5 + TAU * vida, 32, Color(cor_linha, 0.8), 2.0)


func _desenhar_praga(praga: Praga) -> void:
	var tremida := Vector2(sin(_tempo * 40.0 + praga.fase), 0.0) * 0.8 if praga.comendo else Vector2.ZERO
	var angulo := praga.direcao.angle()
	draw_set_transform(praga.posicao + tremida, angulo)
	# Pernas claras para aparecer no fundo escuro da prancheta.
	var perna := cor_praga.lightened(0.25)
	for lado in [-1.0, 1.0]:
		for k in 3:
			var x := -5.0 + k * 5.0
			var balanco := sin(praga.fase + k * 2.1) * 2.5
			draw_line(Vector2(x, 0.0), Vector2(x + balanco, lado * 9.0), perna, 1.5)
	draw_circle(Vector2(8.0, 0.0), 3.5, cor_praga.darkened(0.45))
	draw_set_transform(praga.posicao + tremida, angulo, Vector2(1.4, 1.0))
	draw_circle(Vector2.ZERO, 6.5, cor_praga)
	draw_set_transform(praga.posicao + tremida, angulo)
	draw_line(Vector2(-8.0, 0.0), Vector2(4.0, 0.0), cor_praga.darkened(0.35), 1.5)
	draw_set_transform(Vector2.ZERO)


func _desenhar_efeito(efeito: Efeito) -> void:
	var t := efeito.tempo / 0.5
	if not efeito.acerto:
		draw_arc(efeito.posicao, 4.0 + t * 8.0, 0.0, TAU, 16, Color(cor_linha, 0.4 * (1.0 - t)), 1.0)
		return
	var cor := Color(_cor_da_opcao(), 1.0 - t)
	match opcao.id if opcao else "":
		"cultural":
			# Folhinhas de erva repelente se espalhando.
			draw_arc(efeito.posicao, 5.0 + t * 14.0, 0.0, TAU, 20, cor, 1.5)
			for k in 5:
				var ang := k * TAU / 5.0 + t * 1.4
				var pos := efeito.posicao + Vector2.from_angle(ang) * (5.0 + t * 14.0)
				draw_circle(pos, 2.6 * (1.0 - t * 0.5), cor)
		"extremista":
			# Trava bio-tecnológica em quadrado/mira ciano.
			var raio := 7.0 + t * 14.0
			draw_rect(Rect2(efeito.posicao - Vector2.ONE * raio, Vector2.ONE * raio * 2.0), cor, false, 1.8)
			for k in 4:
				var dir := Vector2.from_angle(k * PI * 0.5)
				draw_line(efeito.posicao + dir * (4.0 + t * 8.0), efeito.posicao + dir * (10.0 + t * 16.0), cor, 1.5)
		_:
			# Joaninha estilizada + anel suave.
			draw_arc(efeito.posicao, 6.0 + t * 18.0, 0.0, TAU, 24, cor, 2.0)
			var joaninha := efeito.posicao + Vector2(0.0, -t * 10.0)
			draw_circle(joaninha, 3.8 * (1.0 - t * 0.4), Color(0.92, 0.28, 0.22, 1.0 - t))
			draw_circle(joaninha + Vector2(-1.2, -0.8), 1.0, Color(0.1, 0.1, 0.1, 1.0 - t))
			draw_circle(joaninha + Vector2(1.2, 0.8), 1.0, Color(0.1, 0.1, 0.1, 1.0 - t))
