# Glossário — Jogo da Aldeia

Termos do jogo e como aparecem no código. Use estes nomes de forma consistente.

## Mundo e personagens

| Termo | Significado | No código |
| --- | --- | --- |
| Velho mundo | A sociedade tecnológica que colapsou | — |
| Aldeia / Vila | A comunidade que se reconstrói; o mapa jogável | `Vila.tscn` |
| Grande Árvore | Árvore centenária no meio da vila; sua copa cobre a vila inteira | `GrandeArvore`, `Copa`, `Tronco` |
| Menino / Neto (João) | O personagem controlado pelo jogador; o nome dele nos balões é João | `Player` |
| Avô | Xamã doente que viveu o velho mundo; aparece só no início e no final | `Intro.tscn`, `Final.tscn` |
| NPC | Morador com um problema; relata o problema, dá dicas e comenta o resultado | `NPC`, `NPC_Irrigacao`… |
| Aparelho auricular | Dispositivo azul vibrante herdado do avô; mostra as 3 opções | `DecisionOverlay` |

## Jogabilidade

| Termo | Significado | No código |
| --- | --- | --- |
| Problema | Um dos 3 desafios da aldeia: irrigação, adubo, praga | `ProblemaData`, id `"irrigacao"` / `"adubo"` / `"praga"` |
| Opção | Uma das 3 soluções de um problema | `OpcaoData`, id `"cultural"` / `"equilibrada"` / `"extremista"` |
| Cultural | Solução só com o saber e as práticas da aldeia | `"cultural"` |
| Equilibrada | Tecnologia próxima da atual, a serviço das práticas da aldeia | `"equilibrada"` |
| Extremista | Tecnologia muito avançada que substitui as práticas | `"extremista"` |
| Escolha | A decisão do jogador por uma opção; é definitiva | `GameState.escolher()`, sinal `opcao_escolhida` |
| Objeto escondido | Item camuflado ligado a uma opção; são 9 (3 por problema) | `ObjetoEscondido` |
| Dica | Pista da opção ativa. Lina indica a posição, Bento o formato e Tião uma referência próxima | `dica_posicao`, `dica_formato`, `dica_referencia` |
| Entrega | Depois do clique no objeto, o jogador volta ao solicitante e entrega o que recolheu | `GameState.entregar()` |
| Puzzle da entrega | Mini puzzle no aparelho entre a entrega e a construção; um por problema, sem escolha | `Puzzle`, `PuzzleOverlay`, etapa `MONTANDO`, sinais `puzzle_iniciado` / `puzzle_resolvido` |
| Construção | Animação iniciada depois do puzzle da entrega | `LocalDeConstrucao`, sinal `construcao_concluida` |
| Local de construção | Lugar do problema na vila; tem 4 estados de arte | `LocalDeConstrucao` |
| Zoom da conversa | Câmera aproxima o menino e o NPC durante a conversa até a escolha | sinais `conversa_iniciada` / `opcao_escolhida` |
| Paralaxe da Grande Árvore | O tronco e a copa permanecem ao fundo enquanto o menino atravessa a vila | `GrandeArvore` |

## Parâmetros e finais

| Termo | Significado | No código |
| --- | --- | --- |
| Satisfação | Quanto a aldeia está contente com as soluções | `GameState.satisfacao` |
| Equilíbrio | Balança entre tradição (negativo) e tecnologia (positivo); ideal perto de 0 | `GameState.equilibrio` |
| Final Orgulhoso | Equilíbrio dentro do limite e satisfação mínima atingida | `final.gd` |
| Final Preocupado | Fora do Orgulhoso, pendendo para a tecnologia | `final.gd` |
| Final Decepcionado | Fora do Orgulhoso, pendendo para a tradição | `final.gd` |

## Interface

| Termo | Significado | No código |
| --- | --- | --- |
| Balão de diálogo | Falas dos personagens | `DialogueBox` |
| Overlay de decisão | As 3 opções mostradas pelo aparelho | `DecisionOverlay` |
| HUD de parâmetros | Satisfação e equilíbrio, sempre visíveis | `ParamsHUD` |
| Aviso de interação | Indica que um NPC pode ser abordado | `InteractPrompt` |

## Evitar

- "Ritual": a cultura da aldeia não tem rituais.
- "Missão" ou "quest" para os problemas: use **problema**.
- "Item" para o objeto da solução: use **objeto escondido**.
