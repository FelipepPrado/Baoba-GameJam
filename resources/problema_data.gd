class_name ProblemaData
extends Resource

@export var id: String
@export var morador: String
## Título da prancheta do aparelho na hora da escolha.
@export var titulo: String
## Resumo do problema mostrado na prancheta do aparelho.
@export var relato: String
## Conversa inicial com o morador, uma fala por linha.
## Linhas que começam com "Neto: " são do neto; as outras, do morador.
@export var conversa: Array[String] = []
@export var opcoes: Array[OpcaoData]
## Mini puzzle aberto no aparelho depois da entrega, antes da construção.
## A raiz da cena precisa estender Puzzle. Vazio: a obra começa direto.
@export var puzzle: PackedScene
