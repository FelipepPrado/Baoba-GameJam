extends Node2D

@export var problema: ProblemaData
@onready var visual: Sprite2D = $Visual

func _ready() -> void:
	Events.construcao_iniciada.connect(_construir)
	## Partida continuada: o que ja estava construido aparece pronto.
	var pronta: OpcaoData = GameState.resolvidos.get(problema.id)
	if pronta:
		visual.texture = pronta.construcao

func _construir(entregue: ProblemaData, opcao: OpcaoData) -> void:
	if entregue != problema:
		return
	visual.texture = opcao.construcao
	visual.position.y += 10
	visual.modulate.a = 0
	var obra := create_tween().set_parallel(true)
	obra.tween_property(visual, "modulate:a", 1.0, 0.8)
	obra.tween_property(visual, "position:y", -40.0, 0.8)
	await obra.finished
	GameState.aplicar_resultado(problema)
