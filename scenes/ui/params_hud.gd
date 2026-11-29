class_name ParamsHud
extends Control

## HUD minimalista estilo Hyper Light Drifter:
## sem texto, sem moldura, só blocos de pixel discretos na mesma densidade de pixel
## do cenário (1 pixel de arte = 1,5 px lógico = 3x3 px na janela 1440x900).
## - Linha 1: coração sombreado 9x8 + 7 blocos discretos de satisfação.
## - Linha 2: folha 9x9 + 7 blocos de equilíbrio (mesma largura) + engrenagem 9x9.

## Densidade de pixel idêntica à do mundo na exploração (camera.zoom = 1,5 em 1440x900).
const PX := 1.5

@export_group("Layout")
## Quantos blocos de cada lado do centro na barra de equilíbrio (total = 2 * lados + 1 = 7).
## A barra de satisfação usa a mesma quantidade para manter as duas linhas alinhadas.
@export var lados_equilibrio := 3
@export var duracao_animacao := 0.55
## Fração do equilíbrio considerada em harmonia (0 a 1).
@export_range(0.0, 1.0) var zona_harmonia := 0.24

@export_group("Cores")
## Contorno ameixa escuro (mesma família das sombras das casas da vila).
@export var cor_contorno := Color(0.18, 0.11, 0.16, 0.96)
@export var cor_vazio := Color(0.12, 0.08, 0.12, 0.62)
@export var cor_vazio_borda := Color(0.32, 0.23, 0.28, 0.85)
@export var cor_satisfacao := Color(0.46, 0.84, 0.40)
@export var cor_satisfacao_luz := Color(0.76, 0.97, 0.66)
@export var cor_satisfacao_sombra := Color(0.28, 0.58, 0.28)
@export var cor_tradicao := Color(0.92, 0.60, 0.28)
@export var cor_tradicao_luz := Color(0.99, 0.84, 0.54)
@export var cor_tradicao_sombra := Color(0.64, 0.36, 0.16)
@export var cor_tecnologia := Color(0.30, 0.82, 0.98)
@export var cor_tecnologia_luz := Color(0.74, 0.96, 1.0)
@export var cor_tecnologia_sombra := Color(0.16, 0.52, 0.72)
@export var cor_harmonia := Color(0.96, 0.92, 0.72)

## Legenda dos ícones 9x9: '.' vazio, '1' base, '2' luz, '3' sombra/nervura.
const CORACAO: Array[String] = [
	".222.111.",
	"222111111",
	"221111113",
	"211111113",
	".1111113.",
	"..11113..",
	"...113...",
	"....3....",
]
const FOLHA: Array[String] = [
	".....222.",
	"...22211.",
	"..221111.",
	".2111311.",
	".1113111.",
	".113111..",
	"..3111...",
	".3.......",
	"3........",
]
const ENGRENAGEM: Array[String] = [
	"...2.2...",
	".2.211.1.",
	"..21111..",
	"2211.1133",
	"..1...3..",
	"1111.1333",
	"..11333..",
	".1.333.3.",
	"...3.3...",
]

## 0 a 1.
var satisfacao := 0.0
## -1 (só tradição) a 1 (só tecnologia).
var equilibrio := 0.0
var _tween: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var total := lados_equilibrio * 2 + 1
	var larg := (14 + total * 7 + 14) * PX
	custom_minimum_size = Vector2(larg, 24.0 * PX)


## Atualiza os valores; anima, a não ser quando `imediato`.
func mostrar(nova_satisfacao: float, novo_equilibrio: float, imediato := false) -> void:
	if _tween:
		_tween.kill()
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
	var total := lados_equilibrio * 2 + 1
	var x_pips := 14

	# ---- Linha 1: Satisfação (coração 9x8 + 7 blocos unidos por divisória de 1 px) ----
	_icone_sombreado(CORACAO, 1, 2, cor_satisfacao, cor_satisfacao_luz, cor_satisfacao_sombra)

	var sat_pips := clampf(satisfacao, 0.0, 1.0) * float(total)
	for i in total:
		var px := x_pips + i * 7
		var frac := clampf(sat_pips - float(i), 0.0, 1.0)
		_bloco_px(px, 3, 6, 6, frac, cor_satisfacao, cor_satisfacao_luz, false, false)

	# ---- Linha 2: Equilíbrio (folha 9x9 + 7 blocos da mesma largura + engrenagem 9x9) ----
	var eq := clampf(equilibrio, -1.0, 1.0)
	var em_harmonia := absf(eq) <= zona_harmonia

	_icone_sombreado(FOLHA, 1, 13, cor_tradicao, cor_tradicao_luz, cor_tradicao_sombra)

	var centro := lados_equilibrio
	var intensidade := absf(eq) * float(lados_equilibrio)

	for i in total:
		var px := x_pips + i * 7
		if i == centro:
			var cor_c := cor_harmonia if em_harmonia else (cor_tecnologia if eq > 0.0 else cor_tradicao)
			_bloco_px(px, 13, 6, 8, 1.0 if em_harmonia else 0.0, cor_c, Color.WHITE, true, false)
		elif i < centro:
			var dist := centro - i
			var frac := clampf(intensidade - float(dist - 1), 0.0, 1.0) if eq < 0.0 else 0.0
			_bloco_px(px, 14, 6, 6, frac, cor_tradicao, cor_tradicao_luz, false, true)
		else:
			var dist := i - centro
			var frac := clampf(intensidade - float(dist - 1), 0.0, 1.0) if eq > 0.0 else 0.0
			_bloco_px(px, 14, 6, 6, frac, cor_tecnologia, cor_tecnologia_luz, false, false)

	var x_eng := x_pips + total * 7 + 3
	_icone_sombreado(ENGRENAGEM, x_eng, 13, cor_tecnologia, cor_tecnologia_luz, cor_tecnologia_sombra)


## Desenha um bloco discreto na grade de pixel do mundo (PX).
func _bloco_px(gx: int, gy: int, gw: int, gh: int, preenchimento: float, cor: Color, luz: Color, destaque_centro: bool, da_direita := false) -> void:
	draw_rect(Rect2((gx - 1) * PX, (gy - 1) * PX, (gw + 2) * PX, (gh + 2) * PX), cor_contorno)
	draw_rect(Rect2(gx * PX, gy * PX, gw * PX, gh * PX), cor_vazio)
	if destaque_centro and preenchimento <= 0.0:
		draw_rect(Rect2(gx * PX, gy * PX, gw * PX, PX), cor_vazio_borda)
		draw_rect(Rect2(gx * PX, (gy + gh - 1) * PX, gw * PX, PX), cor_vazio_borda)
	if preenchimento <= 0.02:
		return
	var cols := maxi(1, roundi(float(gw) * preenchimento))
	var inicio_x := (gx + gw - cols) if da_direita else gx
	draw_rect(Rect2(inicio_x * PX, gy * PX, cols * PX, gh * PX), cor)
	draw_rect(Rect2(inicio_x * PX, gy * PX, cols * PX, PX), luz)


## Ícone sombreado na grade de pixel do mundo ('1' base, '2' luz, '3' sombra), contorno ameixa de 1 pixel.
func _icone_sombreado(desenho: Array[String], gx: int, gy: int, base: Color, luz: Color, sombra: Color) -> void:
	for y in desenho.size():
		for x in desenho[y].length():
			if desenho[y][x] != ".":
				draw_rect(Rect2((gx + x - 1) * PX, (gy + y - 1) * PX, 3.0 * PX, 3.0 * PX), cor_contorno)
	for y in desenho.size():
		for x in desenho[y].length():
			var c := desenho[y][x]
			if c == ".":
				continue
			var cor := luz if c == "2" else (sombra if c == "3" else base)
			draw_rect(Rect2((gx + x) * PX, (gy + y) * PX, PX, PX), cor)
