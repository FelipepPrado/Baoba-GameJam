# Arte provisória da aldeia

Os PNGs em `placeholder/aldeia/` usam pixels inteiros. As cenas e os recursos das soluções apontam para as texturas no Inspector.

| Uso | Arquivo ou série | Tamanho | Estado |
| --- | --- | --- | --- |
| Vila com poço a oeste, pedra ao centro e cestos a leste | vila.png | 1440×360 | Provisório |
| Planos da vila, com marcos de busca à frente da árvore | horizonte.png, aldeia_frente.png | 1440×360 | Provisório |
| Montanhas que cobrem a base da árvore | montanhas.png | 1440×360 | Provisório |
| Tronco da Grande Árvore | tronco.png | 110×230 | Provisório |
| Copa monumental da Grande Árvore | copa.png | 450×260 | Provisório |
| Neto, avô e três moradores (antigos, sem uso nas cenas) | neto, avo, lina, bento, rosa | 32×32 | Substituído |
| Objetos de irrigação | enxada, bobina, antena | 16×16 | Provisório |
| Objetos de adubo | cesto, frasco, capsula | 16×16 | Provisório |
| Objetos de praga | ramo, placa, estojo | 16×16 | Provisório |
| Três construções por problema | obra_0 a obra_8 | 58×40 | Provisório |
| Moldura 9-patch de madeira da caixa de diálogo (pixels 2×2, margem 12 px), em `assets/ui/` | caixa_dialogo.png | 36×36 | Provisório |

Ao mudar a silhueta de um objeto ou sua posição na vila, atualize as pistas correspondentes no recurso do problema.

## Vila — arte do Figma

As camadas abaixo vieram da página `Assets` do arquivo `GJ - Design`, no projeto Game Jam do Figma. São PNGs em 1x com filtro Nearest. O chão e a grama se repetem para cobrir os 1440 px do mapa. O bosque usa três planos com paralaxe na vila e na cabana. O rio e os três marcos das pistas continuam como regiões da arte provisória até receberem arte própria.

| Camada | Arquivo | Tamanho | Estado |
| --- | --- | --- | --- |
| Grass 1 | `tiles/vila/grama.png` | 818×20 | Figma |
| Ground 1 | `tiles/vila/chao.png` | 817×32 | Figma |
| House2 1 | `sprites/vila/casa_2.png` | 121×69 | Figma |
| House1 1 | `sprites/vila/casa_1.png` | 121×69 | Figma |
| House3 1 | `sprites/vila/casa_3.png` | 149×79 | Figma |
| Tree_Pdistant 1 | `sprites/vila/arvores_distantes.png` | 1440×210 | Figma |
| Tree_Pmedium 1 | `sprites/vila/arvores_medias.png` | 1440×179 | Figma |
| Tree_Pclose 1 | `sprites/vila/arvores_proximas.png` | 1440×167 | Figma |

## Interface

| Uso | Arquivo | Estado |
| --- | --- | --- |
| Fonte pixel da HUD, diálogos, menus e avisos | `fonts/pixelify_sans.ttf` | Final; Pixelify Sans, SIL OFL 1.1 (`fonts/OFL-pixelify-sans.txt`) |

## Arte do Figma (arquivo "GJ - Design", página Assets)

| Uso | Arquivo | Quadros | Estado |
| --- | --- | --- | --- |
| Folha original (`gaia-Sheet 1`), quadros de 32×32 com o pé na borda de baixo | sprites/personagens/personagens.png | 8 colunas × 11 linhas | Final |
| Folha revisada (`gaia-Sheet 2`), usada pela Lina. O primeiro quadro alternativo do Neto aguarda os outros quadros do seu visual novo. | sprites/personagens/personagens_atualizados.png | 8 colunas × 11 linhas | Figma |
| Neto: `idle` (linhas 1–2, 8 fps) e `run` (linha 11, 7 quadros, 12 fps) | sprites/personagens/neto.tres | 16 + 7 | Final |
| Avô: `idle` (linhas 3–4) | sprites/personagens/avo.tres | 16 | Final |
| Morador da praga: `idle` (linhas 5–6) | sprites/personagens/praga.tres | 16 | Final |
| Morador do adubo: `idle` (linhas 7–8) | sprites/personagens/adubo.tres | 16 | Final |
| Moradora da irrigação: `idle` (linhas 9–10) | sprites/personagens/irrigacao.tres | 16 | Final |
