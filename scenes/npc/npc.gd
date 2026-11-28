class_name Morador
extends Area2D

enum TipoDica { POSICAO, FORMATO, REFERENCIA }
@export var problema: ProblemaData
@export var retrato: Texture2D
@export var tipo_dica: TipoDica

func _ready() -> void:
	$Visual.texture = retrato
	$Nome.text = problema.morador
	Events.conversa_iniciada.connect(func(p: ProblemaData) -> void: if p == problema: $Visual.pular())

func dica(opcao: OpcaoData) -> String:
	match tipo_dica:
		TipoDica.POSICAO: return opcao.dica_posicao
		TipoDica.FORMATO: return opcao.dica_formato
		_: return opcao.dica_referencia
