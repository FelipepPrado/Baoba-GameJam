class_name Morador
extends Area2D

enum TipoDica { POSICAO, FORMATO, REFERENCIA }
@export var problema: ProblemaData
@export var retrato: Texture2D
@export var tipo_dica: TipoDica

func _ready() -> void:
	$Visual.texture = retrato
	$Nome.text = problema.morador
	Events.conversa_iniciada.connect(func(p: ProblemaData) -> void: if p == problema: _pular())

## Pulinho quando o jogador puxa conversa (só mexe em position.y do Visual).
func _pular() -> void:
	var base: float = $Visual.position.y
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property($Visual, "position:y", base - 5.0, 0.11).set_ease(Tween.EASE_OUT)
	tween.tween_property($Visual, "position:y", base, 0.11).set_ease(Tween.EASE_IN)

func dica(opcao: OpcaoData) -> String:
	match tipo_dica:
		TipoDica.POSICAO: return opcao.dica_posicao
		TipoDica.FORMATO: return opcao.dica_formato
		_: return opcao.dica_referencia
