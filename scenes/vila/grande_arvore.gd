extends CamadaDoCenario

## A Grande Árvore é a camada "Big_Tree 1" do cenário. Vive no mundo, como em
## Kingdom: o zoom da câmera a aumenta junto com o resto da vila. A paralaxe
## horizontal vem de CamadaDoCenario; a altura do solo é position.y e o
## tamanho é scale, ambos no nó raiz de grande_arvore.tscn (vale para todas as cenas).
## Quanto a copa balança com o vento (radianos). Árvore gigante: bem pouco.
@export_range(0.0, 0.05) var balanco := 0.002
@export_group("Névoa")
## Cor do ar que cobre a árvore e a deixa chapada, como algo distante.
@export var nevoa_cor := Color(0.66, 0.8, 0.78)
## 0 = sem névoa, 1 = só a cor da névoa.
@export_range(0.0, 1.0) var nevoa := 0.35
## Névoa extra na base (tronco e raízes), subindo do chão da floresta.
@export_range(0.0, 1.0) var nevoa_embaixo := 0.25
@onready var copa: Sprite2D = $Copa
@onready var tronco: Sprite2D = $Tronco

var _tempo := 0.0
var _balanco_forca := 1.0
var _tween_cor: Tween

func _ready() -> void:
	super()
	var material := copa.material as ShaderMaterial
	if material:
		material.set_shader_parameter("cor_nevoa", nevoa_cor)
		material.set_shader_parameter("intensidade", nevoa)
		material.set_shader_parameter("mais_embaixo", nevoa_embaixo)
	Events.parametros_mudaram.connect(_atualizar_arvore)
	_atualizar_arvore(true)

func _process(delta: float) -> void:
	super(delta)
	_tempo += delta
	copa.rotation = sin(_tempo * 0.6) * balanco * _balanco_forca
	var material := copa.material as ShaderMaterial
	if material:
		material.set_shader_parameter("tinta", modulate * copa.modulate)

func _atualizar_arvore(imediato := false) -> void:
	var t := clampf(float(GameState.equilibrio) / 24.0, -1.0, 1.0)
	var cor_copa := Color.WHITE
	var cor_tronco := Color.WHITE
	if t > 0.0:
		# Pende para tecnologia: copa esfria e perde um pouco do viço.
		cor_copa = Color.WHITE.lerp(Color(0.76, 0.87, 0.96, 1.0), t)
		cor_tronco = Color.WHITE.lerp(Color(0.84, 0.88, 0.94, 1.0), t)
		_balanco_forca = lerpf(1.0, 0.35, t)
	elif t < 0.0:
		# Pende para tradição: copa mais dourada e viva.
		cor_copa = Color.WHITE.lerp(Color(1.06, 1.02, 0.86, 1.0), -t)
		cor_tronco = Color.WHITE.lerp(Color(1.04, 0.98, 0.90, 1.0), -t)
		_balanco_forca = lerpf(1.0, 1.35, -t)
	else:
		if not GameState.resolvidos.is_empty():
			cor_copa = Color(1.02, 1.06, 0.97, 1.0)
		_balanco_forca = 1.0
	if imediato:
		copa.modulate = cor_copa
		tronco.modulate = cor_tronco
		return
	if _tween_cor:
		_tween_cor.kill()
	_tween_cor = create_tween().set_parallel(true)
	_tween_cor.tween_property(copa, "modulate", cor_copa, 0.9)
	_tween_cor.tween_property(tronco, "modulate", cor_tronco, 0.9)
