class_name FaseDoCeu
extends Resource

## Uma etapa do ciclo do céu. Crie um .tres em resources/ceu/ e adicione em
## Vila > CicloDoCeu > fases. A fase usada é o número de problemas resolvidos.
@export var nome := "Manhã"
## Tinge as camadas do cenário com luz CEU.
@export var cor_ceu := Color.WHITE
## Tinge as camadas com luz DISTANTE (montanhas e florestas).
@export var cor_distante := Color.WHITE
## Tinge as camadas com luz ARVORE (a Grande Árvore).
@export var cor_arvore := Color.WHITE
## Tinge as camadas com luz MUNDO (chão, casas, grama, rio). Personagens não são afetados.
@export var cor_mundo := Color.WHITE
## Onde fica o centro do sol, relativo à camada Ceu (0, 0 = centro da tela da aldeia).
## O sol fica atrás das montanhas: um y alto o esconde (pôr do sol, noite).
@export var posicao_do_sol := Vector2(100, -30)


func cor(luz: CamadaDoCenario.Luz) -> Color:
	match luz:
		CamadaDoCenario.Luz.CEU:
			return cor_ceu
		CamadaDoCenario.Luz.DISTANTE:
			return cor_distante
		CamadaDoCenario.Luz.ARVORE:
			return cor_arvore
	return cor_mundo
