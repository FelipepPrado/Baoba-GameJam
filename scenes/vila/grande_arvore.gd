extends Node2D

## Ajustes da árvore em Vila > GrandeArvore, no Inspector.
@export_group("Paralaxe")
@export_range(0.0, 1.0) var paralaxe := 0.12
@export_group("Enquadramento")
@export var centro_da_aldeia := 668.0
@export var altura_do_solo := 380.0
@export_range(0.8, 2.5) var largura_copa_na_tela := 1.5
@onready var player: Node2D = $"../Player"

func _process(_delta: float) -> void:
	var tela := get_viewport_rect().size
	var mundo_para_tela := get_canvas_transform()
	var tela_para_mundo := mundo_para_tela.affine_inverse()
	var centro := tela_para_mundo * (tela * 0.5)
	var zoom_base := mundo_para_tela.get_scale().x / float(player.get("aproximacao"))
	var largura_base := tela.x * largura_copa_na_tela
	var largura_textura: float = float(($Copa as Sprite2D).texture.get_width())
	var escala_mundo: float = largura_base / largura_textura / zoom_base
	var x := tela.x * 0.5 + (centro_da_aldeia - centro.x) * paralaxe * mundo_para_tela.get_scale().x
	position = Vector2((tela_para_mundo * Vector2(x, 0.0)).x, altura_do_solo)
	scale = Vector2.ONE * escala_mundo
