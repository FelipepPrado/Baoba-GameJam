# Arte provisória da aldeia

Os PNGs em `placeholder/aldeia/` usam pixels inteiros. As cenas e os recursos das soluções apontam para as texturas no Inspector.

| Uso | Arquivo ou série | Tamanho | Estado |
| --- | --- | --- | --- |
| Planos da vila, com marcos de busca à frente da árvore | aldeia_frente.png (o céu é um degradê em `cenario.tscn`) | 1440×360 | Provisório |
| Nuvens móveis atrás da árvore e claras sobre a copa, com formatos diferentes | nuvens.png, nuvens_frente.png | 4 quadros de 148×62 cada | Provisório |
| Céu em pixels da conversa final à noite (substitui o horizonte só em `scenes/final/final.tscn`) | ceu_noturno.svg | 1440×360 | Provisório |
| Sol, separado do céu para andar a cada fase (`Cenario/Ceu/Sol`, posição em `resources/ceu/*.tres`) | sol.png | 97×97 | Provisório |
| Montanhas que cobrem a base da árvore | montanhas.png | 1440×360 | Provisório |
| Objetos de irrigação | enxada, bobina, antena | 16×16 | Provisório |
| Objetos de adubo | cesto, frasco, capsula | 16×16 | Provisório |
| Objetos de praga | ramo, placa, estojo | 16×16 | Provisório |
| Três construções por problema | obra_0 a obra_8 | 58×40 | Provisório |
| Moldura 9-patch de madeira da caixa de diálogo (pixels 2×2, margem 12 px), em `assets/ui/` | caixa_dialogo.png | 36×36 | Provisório |

Ao mudar a silhueta de um objeto ou sua posição na vila, atualize as pistas correspondentes no recurso do problema.

Os objetos, as obras, as iscas (`sprites/iscas/`) e os marcos de `aldeia_frente.png` foram ajustados à paleta das camadas do Figma: tons quentes e apagados, sem contorno de cor única (a borda é um tom mais escuro do próprio material, como nas casas), tecnologia em verde-azulado apagado até a menta do Figma, e luz vinda de cima e da esquerda. Arte nova provisória deve seguir a mesma paleta: desenhe e depois passe por `tools/estilizar_pixel_art.gd` (o uso está no topo do script).

## Vila — arte do Figma

As camadas abaixo vieram da página `Assets` do arquivo `GJ - Design`, no projeto Game Jam do Figma, e foram conferidas com o Figma em 28/11/2026. São PNGs em 1x com filtro Nearest. Todas ficam em `scenes/vila/cenario.tscn`, um nó `CamadaDoCenario` por camada, na mesma ordem do painel do Figma (de baixo para cima). O chão e a grama se repetem por `region` para cobrir os 1440 px do mapa. Camadas ocultas no Figma ficam com `visible = false`. O céu, o sol, as montanhas, o rio e os três marcos das pistas continuam como arte provisória até receberem arte própria.

| Ordem | Camada no Figma | Nó em Cenario | Arquivo | Tamanho | Estado |
| --- | --- | --- | --- | --- | --- |
| — | — | Ceu | Degradê `ceu_gradiente` em `cenario.tscn` (azul no alto, brilho quente no horizonte; cores editáveis no Inspector) | 1440×360 | Provisório |
| — | — | Nuvens | `placeholder/aldeia/nuvens.png` | 4 × 148×62 | Provisório |
| — | — | Ceu/Sol | `placeholder/aldeia/sol.png` | 97×97 | Provisório |
| — | — | Montanhas | `placeholder/aldeia/montanhas.png` | 1440×360 | Provisório |
| 1 | Tree_Pdistant 2 (oculta) | ArvoresDistantes | `sprites/vila/arvores_distantes.png` | 1440×167 | Figma |
| 2 | Tree_Pmedium 2 (escala 0.36, no lugar dos pinheiros antigos) | ArvoresMedias | `sprites/vila/arvores_medias.png` | 1440×167, repetida | Figma |
| 3 | Big_Tree 1 | GrandeArvore | `sprites/vila/grande_arvore.png` | 336×283 | Figma |
| — | — | NuvensFrente | `placeholder/aldeia/nuvens_frente.png` | 4 × 148×62 | Provisório |
| 4 | Tree_Pclose 2 | ArvoresProximas | `sprites/vila/arvores_proximas.png` | 1440×167 | Figma |
| 5 | Ground 1 | Chao | `tiles/vila/chao.png` | 817×32 | Figma |
| 6 | House1 1 | — | (removida; a vila usa `casa_1_flores.png`) | 121×69 | Sem uso |
| 7 | House3 1 | — | `sprites/vila/casa_3.png` (substituída por `casa_3_nova.png`) | 149×79 | Sem uso |
| 7 | House3_NEW 1 | Casas (CasaDoTiao) | `sprites/vila/casa_3_nova.png` | 149×79 | Figma |
| 8 | House2 1 | — | `sprites/vila/casa_2.png` | 121×69 | Sem uso |
| 8 | House4 1 | Casas (CasaDoBento) | `sprites/vila/casa_4.png` | 121×69 | Figma |
| 8 | House2N 1 | Casa do avô (CasaDoAvo e Cabana da intro/final) | `sprites/vila/casa_2n.png` | 121×69 | Figma |
| 9 | House1_Flower 1 | — | `sprites/vila/casa_1_flores.png` (substituída por `casa_1_nova.png`) | 121×69 | Sem uso |
| 9 | House1_NEW 1 | Casas (CasaDaLina) | `sprites/vila/casa_1_nova.png` | 121×69 | Figma |
| — | — | Marcos | `placeholder/aldeia/aldeia_frente.png` (regiões) | — | Provisório |
| 10 | GrassNew 1 | Grama | `tiles/vila/grama.png` | 818×13 | Figma |
| — | — | Rio | `placeholder/aldeia/aldeia_frente.png` (região) | 1440×55 | Provisório |

`Grass 1` (818×20) está oculta no Figma e foi substituída por `GrassNew 1`. As árvores `Tree_P* 1` também estão ocultas. Das versões `2`, só `Tree_Pclose 2` aparece no Figma. No jogo, `Tree_Pmedium 2` aparece com escala 0.36 no nó `Arte` (o PNG do Figma sem edição) na linha onde ficavam os pinheiros de `montanhas.png`, atrás da Grande Árvore e com a paralaxe lenta das montanhas (0.08). A distante continua oculta.

## Interface

| Uso | Arquivo | Estado |
| --- | --- | --- |
| Fonte pixel de títulos, botões, teclas, HUD e aparelho | `fonts/silkscreen.ttf` | Final; Silkscreen, SIL OFL 1.1 (`fonts/OFL-silkscreen.txt`) |
| Fonte pixel das falas, descrições narrativas e créditos | `fonts/pixelify_sans.ttf` | Final; Pixelify Sans, SIL OFL 1.1 (`fonts/OFL-pixelify-sans.txt`) |

## Arte do Figma (arquivo "GJ - Design", página Assets)

| Uso | Arquivo | Quadros | Estado |
| --- | --- | --- | --- |
| Folha final (`gaia-Sheet 3`), quadros de 32×32 com o pé na borda de baixo, usada por todos os personagens | sprites/personagens/personagens.png | 8 colunas × 11 linhas | Final |
| Folha revisada (`gaia-Sheet 2`), substituída pela `gaia-Sheet 3` e sem uso | sprites/personagens/personagens_atualizados.png | 8 colunas × 11 linhas | Figma |
| Neto: `idle` (linhas 1–2, 8 fps) e `run` (linha 11, 7 quadros, 12 fps) | sprites/personagens/neto.tres | 16 + 7 | Final |
| Avô: `idle` (linhas 3–4) | sprites/personagens/avo.tres | 16 | Final |
| Morador da praga: `idle` (linhas 5–6) | sprites/personagens/praga.tres | 16 | Final |
| Morador do adubo: `idle` (linhas 7–8) | sprites/personagens/adubo.tres | 16 | Final |
| Moradora da irrigação: `idle` (linhas 9–10) | sprites/personagens/irrigacao.tres | 16 | Final |

## Indicadores dos moradores

| Uso | Arquivo | Quadros | Estado |
| --- | --- | --- | --- |
| Conversa (`!` amarelo), dica (`?` azul) e entrega (estrela amarela), com filtro Nearest | `sprites/personagens/indicadores.png` | 3 de 12×12 px | Final |
