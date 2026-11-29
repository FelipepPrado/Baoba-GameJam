class_name Paisagem
extends Control

## A vila ao fundo das telas de menu, configurações e créditos.
## O cenário fica numa CanvasLayer atrás da interface, e a "câmera" é a própria
## transformação da camada. Antes era um SubViewport, que não aparecia na Web.

## Ponto da vila no centro da tela, como a posição de uma Camera2D.
@export var foco := Vector2(720, 180)
@export var zoom := 1.25

@onready var _tela: CanvasLayer = $Tela
@onready var _efeitos: CanvasLayer = $EfeitosVisuais


func _ready() -> void:
	get_viewport().size_changed.connect(_enquadrar)
	visibility_changed.connect(_seguir_visibilidade)
	_enquadrar()
	_seguir_visibilidade()


func _enquadrar() -> void:
	var tela := get_viewport().get_visible_rect().size
	_tela.transform = Transform2D(0.0, Vector2(zoom, zoom), 0.0, tela * 0.5 - foco * zoom)


## Camadas não seguem a visibilidade do Control: esconder a paisagem esconde as duas.
func _seguir_visibilidade() -> void:
	var ver := is_visible_in_tree()
	_tela.visible = ver
	_efeitos.visible = ver
