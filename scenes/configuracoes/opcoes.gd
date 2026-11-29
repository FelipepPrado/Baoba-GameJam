class_name Opcoes
extends RefCounted

## Opções do jogador (comandos, som, tamanho da letra), salvas em user://configuracoes.cfg.
## Fica separado do progresso: "Novo jogo" não apaga estas opções.
## Não é autoload: o menu inicial chama Opcoes.iniciar(get_tree()) uma vez, ao abrir o jogo.

enum Comandos { SETAS, WASD }
enum Letra { PEQUENA, MEDIA, GRANDE, MUITO_GRANDE }
enum Efeitos { COMPLETOS, SUAVES, DESLIGADOS }

const BARRAMENTO_MUSICA := &"Musica"
const BARRAMENTO_EFEITOS := &"Efeitos"
const ARQUIVO := "user://configuracoes.cfg"
const GRUPO_EFEITOS := &"efeitos_visuais"
const META_FONTE_BASE := &"fonte_base"
const NOMES_COMANDOS: Array[String] = ["Setas", "A / D"]
const NOMES_LETRA: Array[String] = ["Pequena", "Média", "Grande", "Muito grande"]
const NOMES_EFEITOS: Array[String] = ["Completos", "Suaves", "Desligados"]
## Quanto cada tamanho multiplica as fontes do jogo. Calibre aqui.
const ESCALA_LETRA: Array[float] = [0.85, 1.0, 1.3, 1.5]
const ESCALA_EFEITOS: Array[float] = [1.0, 0.52, 0.0]

static var comandos: Comandos = Comandos.SETAS
static var letra: Letra = Letra.MEDIA
static var efeitos: Efeitos = Efeitos.COMPLETOS
static var volume := 1.0
static var volume_musica := 1.0
static var volume_efeitos := 1.0
static var mudo := false

static var _arvore: SceneTree

## Carrega o arquivo, aplica som e letra, e passa a escalar toda tela nova que entrar na árvore.
static func iniciar(arvore: SceneTree) -> void:
	_arvore = arvore
	_carregar()
	aplicar_som()
	if not arvore.node_added.is_connected(_no_adicionado):
		arvore.node_added.connect(_no_adicionado)
	_escalar_fontes(arvore.root)

static func usa_setas() -> bool:
	return comandos == Comandos.SETAS

static func usa_wasd() -> bool:
	return comandos == Comandos.WASD

static func definir_comandos(valor: Comandos) -> void:
	comandos = valor
	_salvar()

static func definir_volume(valor: float) -> void:
	volume = clampf(valor, 0.0, 1.0)
	aplicar_som()
	_salvar()

static func definir_volume_musica(valor: float) -> void:
	volume_musica = clampf(valor, 0.0, 1.0)
	aplicar_som()
	_salvar()

static func definir_volume_efeitos(valor: float) -> void:
	volume_efeitos = clampf(valor, 0.0, 1.0)
	aplicar_som()
	_salvar()

static func definir_mudo(valor: bool) -> void:
	mudo = valor
	aplicar_som()
	_salvar()

static func definir_letra(valor: Letra) -> void:
	letra = valor
	_salvar()
	if _arvore:
		_escalar_fontes(_arvore.root)

static func definir_efeitos(valor: Efeitos) -> void:
	efeitos = valor
	_salvar()
	if _arvore:
		_arvore.call_group(GRUPO_EFEITOS, "aplicar_opcoes")

static func escala_efeitos() -> float:
	return ESCALA_EFEITOS[efeitos]

static func tamanho_da_letra(base: int) -> int:
	return maxi(1, roundi(base * ESCALA_LETRA[letra]))

static func aplicar_som() -> void:
	garantir_barramentos()
	_volume_do_barramento(&"Master", 0.0 if mudo else volume)
	_volume_do_barramento(BARRAMENTO_MUSICA, volume_musica)
	_volume_do_barramento(BARRAMENTO_EFEITOS, volume_efeitos)

## Os barramentos Musica e Efeitos vêm de default_bus_layout.tres: na web eles precisam
## existir desde a abertura, senão o navegador não toca o que vai para eles.
## Isto só os cria como reserva, caso o layout falte.
static func garantir_barramentos() -> void:
	for nome: StringName in [BARRAMENTO_MUSICA, BARRAMENTO_EFEITOS]:
		if AudioServer.get_bus_index(nome) == -1:
			AudioServer.add_bus()
			var indice := AudioServer.bus_count - 1
			AudioServer.set_bus_name(indice, nome)
			AudioServer.set_bus_send(indice, &"Master")

static func _volume_do_barramento(nome: StringName, valor: float) -> void:
	var indice := AudioServer.get_bus_index(nome)
	if indice == -1:
		return
	AudioServer.set_bus_mute(indice, valor <= 0.0)
	AudioServer.set_bus_volume_db(indice, linear_to_db(maxf(valor, 0.0001)))

## ---- Letra ----
## Guarda o tamanho original de cada texto numa meta e aplica original x escala.
## Assim vale também para os textos com tamanho próprio na cena e não acumula ao trocar de opção.

static func _no_adicionado(no: Node) -> void:
	if no is Control:
		_escalar(no as Control)

static func _escalar_fontes(no: Node) -> void:
	if no is Control:
		_escalar(no as Control)
	for filho in no.get_children():
		_escalar_fontes(filho)

static func _escalar(controle: Control) -> void:
	var tema_item := &"font_size"
	if controle is RichTextLabel:
		tema_item = &"normal_font_size"
	elif not (controle is Label or controle is Button):
		return
	if not controle.has_meta(META_FONTE_BASE):
		controle.set_meta(META_FONTE_BASE, controle.get_theme_font_size(tema_item))
	var base: int = controle.get_meta(META_FONTE_BASE)
	controle.add_theme_font_size_override(tema_item, tamanho_da_letra(base))

## ---- Arquivo ----

static func _carregar() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(ARQUIVO) != OK:
		return
	comandos = clampi(cfg.get_value("jogo", "comandos", Comandos.SETAS), 0, Comandos.size() - 1) as Comandos
	letra = clampi(cfg.get_value("jogo", "letra", Letra.MEDIA), 0, Letra.size() - 1) as Letra
	efeitos = clampi(cfg.get_value("video", "efeitos", Efeitos.COMPLETOS), 0, Efeitos.size() - 1) as Efeitos
	volume = clampf(cfg.get_value("som", "volume", 1.0), 0.0, 1.0)
	volume_musica = clampf(cfg.get_value("som", "musica", 1.0), 0.0, 1.0)
	volume_efeitos = clampf(cfg.get_value("som", "efeitos", 1.0), 0.0, 1.0)
	mudo = cfg.get_value("som", "mudo", false)

static func _salvar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jogo", "comandos", comandos)
	cfg.set_value("jogo", "letra", letra)
	cfg.set_value("video", "efeitos", efeitos)
	cfg.set_value("som", "volume", volume)
	cfg.set_value("som", "musica", volume_musica)
	cfg.set_value("som", "efeitos", volume_efeitos)
	cfg.set_value("som", "mudo", mudo)
	cfg.save(ARQUIVO)
