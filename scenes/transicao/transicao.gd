class_name Transicao
extends CanvasLayer

## Troca de cena com fade. Uso: Transicao.ir_para(get_tree(), "res://scenes/vila/vila.tscn")
## Para mudar o visual de todas as transições, ajuste os valores padrão abaixo.
const DURACAO_PADRAO := 0.45
const COR_PADRAO := Color(0.04, 0.07, 0.06)

static var _ativa: Transicao


static func ir_para(arvore: SceneTree, caminho: String, duracao := DURACAO_PADRAO, cor := COR_PADRAO) -> void:
	if _ativa:
		return
	var transicao := Transicao.new()
	transicao.layer = 100
	_ativa = transicao
	var cortina := ColorRect.new()
	cortina.color = Color(cor, 0.0)
	cortina.mouse_filter = Control.MOUSE_FILTER_STOP
	cortina.set_anchors_preset(Control.PRESET_FULL_RECT)
	transicao.add_child(cortina)
	arvore.root.add_child(transicao)

	var entrada := transicao.create_tween()
	entrada.tween_property(cortina, "color:a", 1.0, duracao)
	await entrada.finished
	arvore.change_scene_to_file(caminho)
	await arvore.process_frame
	await arvore.process_frame
	var saida := transicao.create_tween()
	saida.tween_property(cortina, "color:a", 0.0, duracao)
	await saida.finished
	transicao.queue_free()
	_ativa = null
