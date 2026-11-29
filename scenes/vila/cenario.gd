extends Node2D

## Cenário da aldeia montado com as camadas do Figma (página Assets de "GJ - Design").
## Para adicionar uma camada: duplique uma camada parecida, troque a textura do
## Sprite2D e arraste o nó para a mesma posição que ela tem no painel do Figma.
## O z_index sai da ordem dos filhos: camadas comuns ficam atrás dos personagens
## (z negativo) e as marcadas com `na_frente` ficam na frente (z a partir de z_frente).

@export var z_frente := 2


func _ready() -> void:
	var atras: Array[CamadaDoCenario] = []
	var frente: Array[CamadaDoCenario] = []
	for filho: Node in get_children():
		var camada := filho as CamadaDoCenario
		if not camada:
			continue
		if camada.na_frente:
			frente.append(camada)
		else:
			atras.append(camada)
	for i: int in atras.size():
		atras[i].z_index = i - atras.size()
	for i: int in frente.size():
		frente[i].z_index = z_frente + i
