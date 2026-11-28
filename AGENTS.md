# AGENTS.md — Game Jam Cuca

Instruções para qualquer agente de IA (Codex, Claude Code, Cursor, etc.) trabalhando neste repositório.

## Projeto
- Jogo **2D** feito em **Godot 4.7** (renderer GL Compatibility, alvo principal: Web/itch.io).
- Game jam de 24 horas com duas pessoas programando em paralelo.
- Fluxo de arte: funcionalidades primeiro com **placeholders**; a arte final vem do **Figma** e é trocada depois,
  sem mudar código.
- Estado atual: só a estrutura de pastas existe. Ainda não há cenas, scripts ou autoloads — não crie
  arquitetura (autoloads, sistemas globais, cena principal) sem o time pedir.

## Leia a skill antes de agir
As regras detalhadas estão em `.claude/skills/<nome>/SKILL.md`. Abra e siga a skill correspondente **antes** da tarefa:

| Quando | Skill |
|---|---|
| Escrever/editar qualquer `.gd` | `.claude/skills/godot-2d-gdscript/SKILL.md` |
| Criar cena, entidade, fase, UI ou decidir onde um arquivo fica | `.claude/skills/godot-2d-architecture/SKILL.md` |
| Qualquer coisa visual, placeholders ou assets do Figma | `.claude/skills/godot-2d-assets-pipeline/SKILL.md` |
| Rodar, importar, checar erros ou exportar | `.claude/skills/godot-2d-run-check/SKILL.md` |
| Dividir trabalho, integrar branches, mexer em arquivos compartilhados | `.claude/skills/godot-jam-collaboration/SKILL.md` |

## Pastas
```
scenes/       cenas (.tscn) e seus scripts (.gd), uma subpasta por coisa
autoload/     scripts globais (singletons) — vazio por enquanto
resources/    recursos de dados (.tres)
assets/       arte e som
  sprites/ tiles/ ui/ fonts/ audio/sfx/ audio/music/
  placeholder/  arte provisória, será substituída
```
Os arquivos `.gitkeep` só mantêm as pastas vazias no Git; apague o de uma pasta quando ela tiver conteúdo.

## Regras rápidas
- GDScript do Godot 4 com tipagem estática; nunca sintaxe do Godot 3.
- Nomes de arquivos e pastas em `snake_case`.
- Não edite `project.godot`, Input Map ou autoloads sem combinar com o time (ver skill de colaboração).
- Imagens, áudio e fontes vão pelo **Git LFS** (configurado em `.gitattributes`).
- Não commite `.godot/` nem `build/` (já no `.gitignore`).
- Antes de dizer que terminou, rode a checagem headless da skill `godot-2d-run-check`.
- Não faça commit, push, merge ou rebase sem o pedido de uma pessoa do time.
