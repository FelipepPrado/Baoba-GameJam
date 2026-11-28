class_name FaseDoCeu
extends Resource

## Uma etapa do ciclo do céu. Crie um .tres em resources/ceu/ e adicione em
## Vila > CicloDoCeu > fases. A fase usada é o número de problemas resolvidos.
@export var nome := "Manhã"
## Tinge o céu (nó Fundo).
@export var cor_ceu := Color.WHITE
## Tinge as montanhas e a floresta distante.
@export var cor_distante := Color.WHITE
## Tinge a Grande Árvore.
@export var cor_arvore := Color.WHITE
## Tinge o primeiro plano (chão e casas). Personagens não são afetados.
@export var cor_mundo := Color.WHITE
