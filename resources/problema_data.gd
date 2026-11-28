class_name ProblemaData
extends Resource

@export var id: String
@export var morador: String
@export var relato: String
@export var opcoes: Array[OpcaoData]
## Mini puzzle aberto no aparelho depois da entrega, antes da construção.
## A raiz da cena precisa estender Puzzle. Vazio: a obra começa direto.
@export var puzzle: PackedScene
