class_name CamadaDoCenario
extends Node2D

## Uma camada do cenário, filha direta de Cenario (scenes/vila/cenario.tscn).
## Espelha uma camada da página Assets do arquivo "GJ - Design" no Figma.
## A arte fica nos filhos (Sprite2D); a camada só cuida de ordem, luz e paralaxe.
## A ordem dos filhos de Cenario é a ordem do painel de camadas do Figma,
## de baixo para cima: o primeiro filho fica mais ao fundo.

## Qual cor da FaseDoCeu tinge a camada.
enum Luz { CEU, DISTANTE, ARVORE, MUNDO }

const GRUPO := "camadas_do_cenario"

## Nome da camada no Figma. Vazio quando a arte ainda é provisória.
@export var camada_no_figma := ""
## Desenha na frente dos personagens (grama, rio).
@export var na_frente := false
@export var luz: Luz = Luz.MUNDO
@export_group("Paralaxe")
## 0 = presa à câmera, 1 = presa ao mundo.
@export_range(0.0, 1.0) var paralaxe := 1.0
## Com a câmera centrada neste x, a camada fica onde foi posta no editor.
@export var centro_da_aldeia := 720.0

var _x_no_editor := 0.0


func _ready() -> void:
	add_to_group(GRUPO)
	_x_no_editor = position.x


func _process(_delta: float) -> void:
	if paralaxe >= 1.0:
		return
	var tela: Vector2 = get_viewport_rect().size
	var centro: Vector2 = get_canvas_transform().affine_inverse() * (tela * 0.5)
	position.x = _x_no_editor + (centro.x - centro_da_aldeia) * (1.0 - paralaxe)
