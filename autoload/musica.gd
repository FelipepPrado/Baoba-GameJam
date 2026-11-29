extends Node

## Gerenciador de música adaptativa com 4 níveis de intensidade sincronizados.
## As 4 faixas tocam em paralelo desde o início e fazem crossfade suave conforme
## a cena atual, pausa, conversas e o avanço dos problemas resolvidos na vila.

signal intensidade_mudou(nova_intensidade: Intensidade)

enum Intensidade {
	CALMA = 0, ## Cutscene, pausa, menus, introdução e final.
	INICIO = 1, ## Início do jogo na vila (0 problemas resolvidos).
	PROGRESSO = 2, ## Meio do jogo na vila (1 problema resolvido).
	CLIMAX = 3, ## Reta final na vila (2 ou mais problemas resolvidos).
}

const PASTA_MUSICAS := "res://assets/audio/music/"
const CENA_VILA := "res://scenes/vila/vila.tscn"
const EXTENSOES_AUDIO: Array[String] = ["ogg", "wav", "mp3"]
const NOMES_PADRAO: Array[Array] = [
	["musica_0_calma", "nivel_0", "calma", "level_0", "layer_0", "0"],
	["musica_1_inicio", "nivel_1", "inicio", "level_1", "layer_1", "1"],
	["musica_2_progresso", "nivel_2", "progresso", "level_2", "layer_2", "2"],
	["musica_3_climax", "nivel_3", "climax", "level_3", "layer_3", "3"],
]
const DB_SILENCIO := -80.0
const GANHO_MINIMO := 0.0001

@export_group("Faixas de música")
## Arraste aqui os 4 arquivos de áudio no Inspector (ou coloque-os em res://assets/audio/music/).
@export var faixa_calma: AudioStream
@export var faixa_inicio: AudioStream
@export var faixa_progresso: AudioStream
@export var faixa_climax: AudioStream

@export_group("Transição e mixagem")
@export_range(0.1, 8.0, 0.1) var duracao_transicao: float = 1.8
@export_range(-30.0, 6.0, 0.5) var volume_base_db: float = -6.0
## Se verdadeiro, volta suavemente para o nível CALMA durante conversas/puzzles na vila.
@export var acalmar_em_conversa: bool = false

var _players: Array[AudioStreamPlayer] = []
var _ganhos: Array[float] = [1.0, 0.0, 0.0, 0.0]
var _alvo: Intensidade = Intensidade.CALMA
var _override_ativo: bool = false
var _override_intensidade: Intensidade = Intensidade.CALMA
var _em_conversa: bool = false
var _caminho_cena_atual: String = ""
var _tocando: bool = false
var _timer_sincronia: float = 1.5
var _web_desbloqueado: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_configurar_players()
	Events.conversa_iniciada.connect(_on_conversa_iniciada)
	Events.conversa_terminada.connect(_on_conversa_terminada)
	_atualizar_cena_atual()
	_alvo = _calcular_intensidade_automatica()
	_aplicar_ganhos_imediatos(_alvo)
	tocar()


func _exit_tree() -> void:
	parar()
	for player in _players:
		player.stream = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _tocando:
		_timer_sincronia = 0.15


func _input(event: InputEvent) -> void:
	if _web_desbloqueado or not OS.has_feature("web") or not _tocando:
		return
	var gesto: bool = (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventKey and event.pressed) \
		or (event is InputEventScreenTouch and event.pressed)
	if gesto:
		_web_desbloqueado = true
		_timer_sincronia = 0.1


func _process(delta: float) -> void:
	_atualizar_cena_atual()
	var desejada := _override_intensidade if _override_ativo else _calcular_intensidade_automatica()
	if desejada != _alvo:
		_alvo = desejada
		intensidade_mudou.emit(_alvo)

	if not _tocando:
		return

	_timer_sincronia -= delta
	if _timer_sincronia <= 0.0:
		_timer_sincronia = 2.0
		_sincronizar_camadas()

	var passo := 1.0 if duracao_transicao <= 0.0 else delta / duracao_transicao
	for i in range(_players.size()):
		var ganho_alvo := 1.0 if i == int(_alvo) else 0.0
		if not is_equal_approx(_ganhos[i], ganho_alvo):
			_ganhos[i] = move_toward(_ganhos[i], ganho_alvo, passo)
			_atualizar_volume_player(i)


## Inicia todas as camadas sincronizadas a partir do mesmo ponto.
func tocar() -> void:
	var tem_alguma_faixa := false
	for i in range(_players.size()):
		var player := _players[i]
		if player.stream:
			tem_alguma_faixa = true
			_atualizar_volume_player(i)
			if not player.playing:
				player.play()
	_tocando = tem_alguma_faixa


## Para todas as camadas de música.
func parar() -> void:
	_tocando = false
	for player in _players:
		player.stop()


## Força manualmente uma intensidade (ex.: evento especial). Chame limpar_override() para voltar ao modo automático.
func definir_intensidade(nivel: Intensidade, imediato: bool = false) -> void:
	_override_ativo = true
	_override_intensidade = nivel
	if _alvo != nivel:
		_alvo = nivel
		intensidade_mudou.emit(_alvo)
	if imediato:
		_aplicar_ganhos_imediatos(nivel)


## Remove o override manual e volta a acompanhar o estado do jogo automaticamente.
func limpar_override() -> void:
	_override_ativo = false


func intensidade_atual() -> Intensidade:
	return _alvo


func esta_tocando() -> bool:
	return _tocando


func _configurar_players() -> void:
	var faixas: Array[AudioStream] = [
		faixa_calma if faixa_calma else _carregar_faixa_padrao(0),
		faixa_inicio if faixa_inicio else _carregar_faixa_padrao(1),
		faixa_progresso if faixa_progresso else _carregar_faixa_padrao(2),
		faixa_climax if faixa_climax else _carregar_faixa_padrao(3),
	]
	for i in range(faixas.size()):
		var player := AudioStreamPlayer.new()
		player.name = "Camada_%d" % i
		Opcoes.garantir_barramentos()
		player.bus = Opcoes.BARRAMENTO_MUSICA
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		player.volume_db = DB_SILENCIO
		var stream := faixas[i]
		if stream:
			_garantir_loop(stream)
			player.stream = stream
			player.finished.connect(_on_camada_terminou.bind(i))
		add_child(player)
		_players.append(player)


func _carregar_faixa_padrao(indice: int) -> AudioStream:
	if indice < 0 or indice >= NOMES_PADRAO.size():
		return null
	for nome: String in NOMES_PADRAO[indice]:
		for ext: String in EXTENSOES_AUDIO:
			var caminho := "%s%s.%s" % [PASTA_MUSICAS, nome, ext]
			if ResourceLoader.exists(caminho):
				var recurso := load(caminho)
				if recurso is AudioStream:
					return recurso as AudioStream
	return null


func _garantir_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true


func _on_camada_terminou(indice: int) -> void:
	## Fallback caso um .wav tenha sido importado sem loop ativado.
	if _tocando and indice >= 0 and indice < _players.size() and _players[indice].stream:
		_players[indice].play()


func _on_conversa_iniciada(_problema: ProblemaData) -> void:
	_em_conversa = true


func _on_conversa_terminada() -> void:
	_em_conversa = false


func _atualizar_cena_atual() -> void:
	var cena := get_tree().current_scene
	var novo_caminho := cena.scene_file_path if cena else ""
	if novo_caminho != _caminho_cena_atual:
		_caminho_cena_atual = novo_caminho
		if _caminho_cena_atual != CENA_VILA:
			_em_conversa = false


func _calcular_intensidade_automatica() -> Intensidade:
	if get_tree().paused:
		return Intensidade.CALMA
	if _caminho_cena_atual != CENA_VILA:
		return Intensidade.CALMA
	if acalmar_em_conversa and _em_conversa:
		return Intensidade.CALMA

	var resolvidos := GameState.resolvidos.size()
	if resolvidos <= 0:
		return Intensidade.INICIO
	if resolvidos == 1:
		return Intensidade.PROGRESSO
	return Intensidade.CLIMAX


func _aplicar_ganhos_imediatos(nivel: Intensidade) -> void:
	for i in range(_players.size()):
		_ganhos[i] = 1.0 if i == int(nivel) else 0.0
		_atualizar_volume_player(i)


func _atualizar_volume_player(indice: int) -> void:
	var ganho := _ganhos[indice]
	var player := _players[indice]
	if ganho <= GANHO_MINIMO:
		player.volume_db = DB_SILENCIO
	else:
		player.volume_db = linear_to_db(ganho) + volume_base_db


## Mantém as 4 camadas cravadas no mesmo compasso (mesmo entre faixas de 8 e 16 compassos)
## caso o navegador segure/retome o WebAudio ao trocar de aba ou no primeiro clique.
func _sincronizar_camadas() -> void:
	var mestre: AudioStreamPlayer = null
	var maior_duracao := 0.0
	for p in _players:
		if p.stream and p.playing:
			var d := p.stream.get_length()
			if d > maior_duracao:
				maior_duracao = d
				mestre = p
	if not mestre or maior_duracao <= 0.1:
		return
	var pos_mestre := mestre.get_playback_position()
	for p in _players:
		if not p.stream:
			continue
		if not p.playing:
			var dur_parada := p.stream.get_length()
			p.play(fmod(pos_mestre, dur_parada) if dur_parada > 0.1 else 0.0)
			continue
		if p == mestre:
			continue
		var dur := p.stream.get_length()
		if dur <= 0.1:
			continue
		var alvo := fmod(pos_mestre, dur)
		var atual := p.get_playback_position()
		var desvio := absf(atual - alvo)
		desvio = minf(desvio, dur - desvio)
		if desvio > 0.055:
			p.seek(alvo)
