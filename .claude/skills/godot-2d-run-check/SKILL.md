---
name: godot-2d-run-check
description: Rodar, importar e checar erros do projeto Godot pela linha de comando. Use depois de editar scripts/cenas, antes de dizer que uma funcionalidade está pronta, ao importar assets novos, ou quando o usuário pedir para rodar/testar/exportar o jogo.
---

# Rodar e checar o projeto

Versão do projeto: Godot 4.7. Cada pessoa do time tem o Godot num lugar diferente, então descubra o binário assim
(respeita a variável `GODOT` se a pessoa já definiu):
```bash
GODOT="${GODOT:-$(command -v godot || command -v godot4)}"
[ -z "$GODOT" ] && APP="$(mdfind "kMDItemCFBundleIdentifier == 'org.godotengine.godot'" | head -1)" && GODOT="$APP/Contents/MacOS/Godot"
"$GODOT" --version
```
No Windows/Linux, peça o caminho ao usuário se não achar. Confira que a versão começa com `4.7`.
Sempre rode a partir da raiz do projeto (`--path .`).

## Importar assets novos (gera .import / .godot/)
```bash
"$GODOT" --headless --path . --import
```

## Checar erros de script sem abrir janela
```bash
"$GODOT" --headless --path . --quit-after 5 2>&1 | grep -iE "error|parse|script" 
```
Para um script específico: `"$GODOT" --headless --path . --check-only --script res://caminho/arquivo.gd`.
Considere pronto só se não houver `SCRIPT ERROR`, `Parse Error` ou `Failed to load`.

## Rodar o jogo (janela, para o usuário ver)
```bash
"$GODOT" --path . &            # cena principal
"$GODOT" --path . res://scenes/levels/level_01.tscn &   # cena específica
```
Rode em background e leia a saída para erros em tempo de execução.

## Testes automáticos (opcional)
Se o projeto tiver GUT (`addons/gut`), rode:
`"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gexit`.
Para game jam, prefira checagem headless + jogar a cena a escrever muitos testes.

## Exportar para Web (itch.io)
Precisa de `export_presets.cfg` com preset "Web" e os export templates instalados no editor.
```bash
mkdir -p build/web && "$GODOT" --headless --path . --export-release "Web" build/web/index.html
```
Zipe `build/web` e suba no itch.io marcando "This file will be played in the browser" e ativando
"SharedArrayBuffer support" se exportou com threads. Adicione `build/` ao `.gitignore`.
