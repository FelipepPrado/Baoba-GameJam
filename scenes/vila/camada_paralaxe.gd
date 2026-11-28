extends Sprite2D

## Paralaxe horizontal ancorada no centro da tela (compatível com o zoom de conversa).
@export_group("Paralaxe")
@export_range(0.0, 1.0) var paralaxe: float = 0.05
@export var centro_da_aldeia: float = 720.0

func _process(_delta: float) -> void:
	var tela: Vector2 = get_viewport_rect().size
	var tela_para_mundo: Transform2D = get_canvas_transform().affine_inverse()
	var centro: Vector2 = tela_para_mundo * (tela * 0.5)
	position.x = centro.x * (1.0 - paralaxe) + centro_da_aldeia * paralaxe
