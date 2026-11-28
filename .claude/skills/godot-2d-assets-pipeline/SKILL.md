---
name: godot-2d-assets-pipeline
description: Fluxo de "funcionalidade primeiro, arte depois" — criar entidades 2D com placeholders trocáveis e depois substituí-los pelos assets exportados do Figma. Use ao criar qualquer coisa visual sem arte pronta, quando o usuário trouxer/exportar assets do Figma, ou pedir para trocar placeholder por arte final.
---

# Placeholders agora, assets do Figma depois

Objetivo: gameplay pronto sem arte; trocar a arte deve exigir **zero mudanças em código**.

## 1. Criando com placeholder
- Coloque o visual num nó `Visual` (Node2D) separado do corpo físico. Dentro dele, use o nó que a arte final vai usar:
  - estático → `Sprite2D`; animado → `AnimatedSprite2D` com `SpriteFrames` (crie as animações com os nomes finais:
    `idle`, `run`, `jump`, `hurt`, `die`), mesmo que cada uma tenha 1 frame placeholder.
- Placeholder: retângulo colorido ou `res://icon.svg` com `modulate`. Se quiser PNG, gere em
  `res://assets/placeholder/` (ex.: 32×32 cor sólida). Use uma cor por tipo (player azul, inimigo vermelho,
  pickup amarelo) para ler a cena.
- O **tamanho do jogo** vem do `CollisionShape2D`, nunca do sprite. Defina a colisão pelo tamanho planejado da arte.
- UI: `TextureButton`/`TextureRect`/`NinePatchRect` ou `Button` com um `Theme` em `res://assets/ui/theme.tres` —
  trocar o tema troca o visual de todos os botões.
- Registre cada placeholder em `res://assets/ASSETS.md` (tabela: entidade · arquivo esperado · tamanho · animações
  · status `placeholder`/`final`). Essa é a lista que o time vai preencher a partir do Figma.

## 2. Exportando do Figma
- Defina um tamanho base (ex.: personagem 64×64). Exporte PNG em **1x** no tamanho real de jogo
  (ou 2x se a resolução do jogo for maior — decida uma vez e anote no ASSETS.md).
- Nome do frame no Figma = nome do arquivo: `player_run_01.png`, `enemy_slime_idle_01.png`, `ui_button_play.png`.
- Animações: frames separados numerados ou uma spritesheet em grade de tamanho fixo.
- Fundo transparente; sem margem extra (ou margem igual em todos os frames, para o pivô não pular).
- Se o Figma MCP estiver conectado, dá para ler os frames com ele; caso contrário o usuário exporta e coloca em
  `assets/`. PNGs ficam no Git LFS (já configurado em `.gitattributes`).

## 3. Trocando placeholder por arte final
1. Coloque o PNG na pasta certa (`assets/sprites/<entidade>/`). Abra o editor ou rode o import headless
   (skill `godot-2d-run-check`) para gerar o `.import`.
2. Filtro: arte pixel → `Project Settings > Rendering > Textures > Default Texture Filter = Nearest`;
   arte vetorial/lisa do Figma → `Linear` (padrão). Escolha uma vez para o projeto.
3. Na cena, troque só a `texture` do `Sprite2D` ou os frames do `SpriteFrames` (mantendo os nomes de animação).
   Para spritesheet: `hframes`/`vframes` no Sprite2D, ou "Add frames from sprite sheet" no SpriteFrames.
4. Ajuste `Visual.position`/`scale` para alinhar a arte à colisão (pés no chão = offset). Não mexa na colisão
   a não ser que o design tenha mudado.
5. Atualize o status no `ASSETS.md` para `final`.
6. Rode o jogo e confira; não edite scripts nessa etapa — se precisar, o código estava acoplado à arte e deve ser
   corrigido para ler de `@export`.

## Edição de .tscn por texto
Ao trocar textura direto no `.tscn`, adicione um `[ext_resource type="Texture2D" path="res://..." id="..."]` e
referencie com `ExtResource("id")`. Prefira deixar o `uid` ser gerado pelo editor; se escrever à mão, omita o `uid`.
