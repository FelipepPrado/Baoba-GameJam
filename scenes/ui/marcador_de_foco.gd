class_name MarcadorDeFoco
extends Control

## Folhinha em pixel art que fica ao lado do botão em foco, balançando em direção ao texto.
## Placeholder desenhado em código: para usar arte do Figma, arraste a imagem em `textura`.

const FOLHA: Array[String] = [
	"...###..",
	".######.",
	"#oooooo#",
	".######.",
	"...###..",
]

@export var textura: Texture2D
## Desenha a folha virada para a esquerda (use no marcador da direita).
@export var espelhar := false
@export var tamanho_pixel: float = 2.0
@export var cor_folha := Color(0.58, 0.8, 0.43)
@export var cor_veio := Color(0.3, 0.52, 0.29)
@export_group("Balanço")
@export var amplitude: float = 2.0
@export var velocidade: float = 5.0

var _tempo := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if textura:
		size = textura.get_size()
	else:
		size = Vector2(FOLHA[0].length(), FOLHA.size()) * tamanho_pixel


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()


func _draw() -> void:
	## O balanço empurra a folha em direção ao texto e volta.
	var direcao := -1.0 if espelhar else 1.0
	var deslocamento := Vector2(round(sin(_tempo * velocidade) * amplitude) * direcao, 0.0)
	if textura:
		draw_set_transform(deslocamento + (Vector2(size.x, 0.0) if espelhar else Vector2.ZERO), 0.0, Vector2(-1.0 if espelhar else 1.0, 1.0))
		draw_texture(textura, Vector2.ZERO)
		return
	## Sem contorno: a pixel art do jogo não usa stroke.
	var largura := FOLHA[0].length()
	for y in FOLHA.size():
		for x in largura:
			var celula := FOLHA[y][x]
			if celula == ".":
				continue
			var coluna := largura - 1 - x if espelhar else x
			var origem := Vector2(coluna, y) * tamanho_pixel + deslocamento
			var cor := cor_veio if celula == "o" else cor_folha
			draw_rect(Rect2(origem, Vector2.ONE * tamanho_pixel), cor)
