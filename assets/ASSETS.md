# Arte provisória da aldeia

Os PNGs em `placeholder/aldeia/` usam pixels inteiros. As cenas e os recursos das soluções apontam para as texturas no Inspector.

| Uso | Arquivo ou série | Tamanho | Estado |
| --- | --- | --- | --- |
| Vila com poço a oeste, pedra ao centro e cestos a leste (sem uso; os menus mostram `paisagem.tscn`) | vila.png | 1440×360 | Substituído |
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

As camadas abaixo vieram da página `Assets` do arquivo `GJ - Design`, no projeto Game Jam do Figma, e foram conferidas com o Figma em 28/11/2026. São PNGs em 1x com filtro Nearest. Todas ficam em `scenes/vila/cenario.tscn`, um nó `CamadaDoCenario` por camada, na mesma ordem do painel do Figma (de baixo para cima). O chão e a grama se repetem por `region` para cobrir os 1440 px do mapa. Camadas ocultas no Figma ficam com `visible = false`. O céu, as montanhas, o rio e os três marcos das pistas continuam como arte provisória até receberem arte própria.

| Ordem | Camada no Figma | Nó em Cenario | Arquivo | Tamanho | Estado |
| --- | --- | --- | --- | --- | --- |
| — | — | Ceu | `placeholder/aldeia/horizonte.png` | 1440×360 | Provisório |
| — | — | Montanhas | `placeholder/aldeia/montanhas.png` | 1440×360 | Provisório |
| 1 | Tree_Pdistant 1 (oculta) | ArvoresDistantes | `sprites/vila/arvores_distantes.png` | 1440×210 | Figma |
| 2 | Tree_Pmedium 1 (oculta) | ArvoresMedias | `sprites/vila/arvores_medias.png` | 1440×179 | Figma |
| 3 | Big_Tree 1 | GrandeArvore | `sprites/vila/grande_arvore.png` | 336×283 | Figma |
| 4 | Tree_Pclose 1 | ArvoresProximas | `sprites/vila/arvores_proximas.png` | 1440×167 | Figma |
| 5 | Ground 1 | Chao | `tiles/vila/chao.png` | 817×32 | Figma |
| 6 | House1 1 | Casas | `sprites/vila/casa_1.png` | 121×69 | Figma |
| 7 | House3 1 | Casas | `sprites/vila/casa_3.png` | 149×79 | Figma |
| 8 | House2 1 | Casas | `sprites/vila/casa_2.png` | 121×69 | Figma |
| 9 | House1_Flower 1 | Casas | `sprites/vila/casa_1_flores.png` | 121×69 | Figma |
| — | — | Marcos | `placeholder/aldeia/aldeia_frente.png` (regiões) | — | Provisório |
| 10 | GrassNew 1 | Grama | `tiles/vila/grama.png` | 818×13 | Figma |
| — | — | Rio | `placeholder/aldeia/aldeia_frente.png` (região) | 1440×55 | Provisório |

`Grass 1` (818×20) está oculta no Figma e foi substituída por `GrassNew 1`.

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
