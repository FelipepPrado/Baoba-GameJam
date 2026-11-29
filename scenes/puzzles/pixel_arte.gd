class_name PixelArte
extends RefCounted

## Desenho em blocos para os puzzles do aparelho: círculos, linhas e arcos viram
## quadradinhos numa grade de TAMANHO px (2 px da interface = 4 px da janela),
## como pixel art. Usa o transform atual da tela; translações devem cair na grade
## (use `grade()`) para os blocos ficarem alinhados entre si.

const TAMANHO := 2.0

## Ponto encaixado na grade de blocos.
static func grade(ponto: Vector2) -> Vector2:
	return (ponto / TAMANHO).round() * TAMANHO

## Retângulo com os cantos encaixados na grade.
static func retangulo(tela: CanvasItem, area: Rect2, cor: Color) -> void:
	var inicio := grade(area.position)
	var fim := grade(area.end)
	if fim.x > inicio.x and fim.y > inicio.y:
		tela.draw_rect(Rect2(inicio, fim - inicio), cor)

## Quadrado de `blocos` × `blocos` em volta do ponto.
static func bloco(tela: CanvasItem, ponto: Vector2, cor: Color, blocos := 1) -> void:
	var lado := TAMANHO * blocos
	tela.draw_rect(Rect2(grade(ponto - Vector2.ONE * lado * 0.5), Vector2.ONE * lado), cor)

## Círculo cheio, desenhado em faixas de um bloco de altura.
static func circulo(tela: CanvasItem, centro: Vector2, raio: float, cor: Color) -> void:
	if raio <= 0.0:
		return
	var p := TAMANHO
	for j in range(floori((centro.y - raio) / p), ceili((centro.y + raio) / p)):
		var dy := (j + 0.5) * p - centro.y
		if absf(dy) > raio:
			continue
		var meia := sqrt(raio * raio - dy * dy)
		var x0 := roundf((centro.x - meia) / p) * p
		var x1 := roundf((centro.x + meia) / p) * p
		if x1 > x0:
			tela.draw_rect(Rect2(x0, j * p, x1 - x0, p), cor)

## Linha de blocos entre dois pontos.
static func linha(tela: CanvasItem, de: Vector2, ate: Vector2, cor: Color, blocos := 1) -> void:
	var passos := maxi(1, ceili(de.distance_to(ate) / (TAMANHO * 0.5)))
	for k in passos + 1:
		bloco(tela, de.lerp(ate, float(k) / passos), cor, blocos)

## Linha quebrada de blocos (rachaduras, ondas).
static func caminho(tela: CanvasItem, pontos: PackedVector2Array, cor: Color, blocos := 1) -> void:
	for i in pontos.size() - 1:
		linha(tela, pontos[i], pontos[i + 1], cor, blocos)

## Arco de blocos, de um ângulo a outro (em radianos).
static func arco(tela: CanvasItem, centro: Vector2, raio: float, de_angulo: float, ate_angulo: float, cor: Color, blocos := 1) -> void:
	var passos := maxi(2, ceili(absf(ate_angulo - de_angulo) * raio / (TAMANHO * 0.5)))
	for k in passos + 1:
		var angulo := lerpf(de_angulo, ate_angulo, float(k) / passos)
		bloco(tela, centro + Vector2.from_angle(angulo) * raio, cor, blocos)
