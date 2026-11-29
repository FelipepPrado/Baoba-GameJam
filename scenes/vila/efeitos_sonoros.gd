class_name EfeitosSonoros
extends Node

const TAXA := 44100
const CENA_VILA := "res://scenes/vila/vila.tscn"
const DB_SILENCIO := -80.0

## Opcional: arraste arquivos .wav/.ogg aqui no Inspector para substituir qualquer som procedural.
@export_group("Substituir por áudio próprio (opcional)")
@export var som_passo: AudioStream
@export var som_isca: AudioStream
@export var som_vestigio: AudioStream
@export var som_conversa: AudioStream
@export var som_dica: AudioStream
@export var som_escolha: AudioStream
@export var som_recolher: AudioStream
@export var som_construcao: AudioStream
@export var som_blueprint: AudioStream
@export var som_foco: AudioStream
@export var som_clique: AudioStream
@export var som_martelada: AudioStream
@export var som_aparelho_abrir: AudioStream
@export var som_aparelho_fechar: AudioStream
@export_group("Obra")
## Batidas durante a animação de construção (ela dura cerca de 1,4 s).
@export var marteladas_na_obra := 5
@export var intervalo_martelada := 0.24
@export_group("")
@export var som_ambiente: AudioStream
@export var musica_natureza: AudioStream
@export var musica_tech: AudioStream

static var _instancia: EfeitosSonoros

var _sons: Dictionary[String, AudioStream] = {}
var _canais: Array[AudioStreamPlayer] = []
var _proximo_canal := 0
var _passo_alternar := false
var _ambiente_vento: AudioStreamPlayer
var _ambiente_tech: AudioStreamPlayer
var _musica_nat_player: AudioStreamPlayer
var _musica_tech_player: AudioStreamPlayer
var _timer_passaro := 5.0
var _tween_ambiente: Tween
var _na_vila := false
var _ultimo_foco := 0
## Satisfação antes da obra, para saber se o resultado subiu ou desceu.
var _satisfacao_antes := 0


## Garante um único nó de áudio persistente na raiz, cobrindo Menu, Intro, Vila e Finais.
static func garantir(arvore: SceneTree) -> EfeitosSonoros:
	if is_instance_valid(_instancia):
		_instancia._atualizar_ambiente(false)
		return _instancia
	var sfx := EfeitosSonoros.new()
	sfx.name = "EfeitosSonorosGlobal"
	arvore.root.add_child.call_deferred(sfx)
	return sfx


func _ready() -> void:
	if is_instance_valid(_instancia) and _instancia != self:
		_instancia._aplicar_substituicoes(self)
		_instancia._atualizar_ambiente(false)
		queue_free()
		return
	_instancia = self
	Opcoes.garantir_barramentos()
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("sfx")
	for i in range(10):
		var player := AudioStreamPlayer.new()
		# Na web sem threads, o modo stream mistura o som na thread principal: um clique que
		# troca de tela trava essa thread e o som some. O modo padrão da web (sample) toca
		# direto no navegador; no desktop o padrão continua sendo stream.
		player.playback_type = AudioServer.PLAYBACK_TYPE_DEFAULT
		player.bus = Opcoes.BARRAMENTO_EFEITOS
		add_child(player)
		_canais.append(player)

	_sons["passo"] = som_passo if som_passo else _gerar_passo_organico()
	_sons["isca"] = som_isca if som_isca else _gerar_folhagem()
	_sons["vestigio"] = som_vestigio if som_vestigio else _gerar_kalimba_sobreposta([523.25, 659.25], 0.07, 0.42, 0.18)
	_sons["conversa"] = som_conversa if som_conversa else _gerar_pop_madeira(250.0, 410.0, 0.075, 0.24)
	_sons["dica"] = som_dica if som_dica else _gerar_kalimba_sobreposta([440.0, 587.33], 0.055, 0.32, 0.22)
	_sons["escolha"] = som_escolha if som_escolha else _gerar_kalimba_sobreposta([392.0, 587.33, 783.99], 0.045, 0.42, 0.22)
	_sons["recolher"] = som_recolher if som_recolher else _gerar_kalimba_sobreposta([587.33, 739.99, 880.0, 1174.66], 0.055, 0.55, 0.24)
	_sons["construcao"] = som_construcao if som_construcao else _gerar_kalimba_sobreposta([293.66, 440.0, 554.37, 659.25, 880.0], 0.04, 0.85, 0.22)
	_sons["blueprint"] = som_blueprint if som_blueprint else _gerar_folha_blueprint()
	_sons["foco"] = som_foco if som_foco else _gerar_pop_madeira(520.0, 640.0, 0.032, 0.14)
	_sons["passaro"] = _gerar_passaro()
	_sons["voz"] = _gerar_voz()
	_sons["giro"] = _gerar_pop_madeira(380.0, 560.0, 0.045, 0.18)
	_sons["terra"] = _gerar_passo_organico()
	_sons["clique"] = som_clique if som_clique else _gerar_pop_madeira(460.0, 300.0, 0.05, 0.22)
	_sons["martelada"] = som_martelada if som_martelada else _gerar_martelada()
	_sons["aparelho_abrir"] = som_aparelho_abrir if som_aparelho_abrir else _gerar_bip([880.0, 1318.5])
	_sons["aparelho_fechar"] = som_aparelho_fechar if som_aparelho_fechar else _gerar_bip([1318.5, 880.0])
	_sons["subiu"] = _gerar_kalimba_sobreposta([523.25, 659.25, 783.99], 0.07, 0.4, 0.2)
	_sons["desceu"] = _gerar_kalimba_sobreposta([493.88, 415.30, 349.23], 0.09, 0.45, 0.2)
	_sons["erro"] = _gerar_pop_madeira(210.0, 130.0, 0.09, 0.20)

	_ambiente_vento = AudioStreamPlayer.new()
	_ambiente_vento.bus = Opcoes.BARRAMENTO_EFEITOS
	_ambiente_vento.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_ambiente_vento.stream = som_ambiente if som_ambiente else _gerar_brisa_loop()
	_ambiente_vento.volume_db = -24.0
	add_child(_ambiente_vento)
	_ambiente_vento.play()

	_ambiente_tech = AudioStreamPlayer.new()
	_ambiente_tech.bus = Opcoes.BARRAMENTO_EFEITOS
	_ambiente_tech.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_ambiente_tech.stream = _gerar_zumbido_tech_loop()
	_ambiente_tech.volume_db = -60.0
	add_child(_ambiente_tech)
	_ambiente_tech.play()

	if not _musica_autoload_ativa():
		_musica_nat_player = AudioStreamPlayer.new()
		_musica_nat_player.bus = Opcoes.BARRAMENTO_MUSICA
		_musica_nat_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		_musica_nat_player.stream = musica_natureza if musica_natureza else _gerar_musica_natureza_loop()
		_musica_nat_player.volume_db = -22.0
		add_child(_musica_nat_player)
		_musica_nat_player.play()

		_musica_tech_player = AudioStreamPlayer.new()
		_musica_tech_player.bus = Opcoes.BARRAMENTO_MUSICA
		_musica_tech_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		_musica_tech_player.stream = musica_tech if musica_tech else _gerar_musica_tech_loop()
		_musica_tech_player.volume_db = -60.0
		add_child(_musica_tech_player)
		_musica_tech_player.play()

	Events.conversa_iniciada.connect(func(_p: ProblemaData) -> void: _tocar("conversa", randf_range(0.96, 1.05), -6.0))
	Events.dica_pedida.connect(func(_f: String, _p: String) -> void: _tocar("dica", randf_range(0.98, 1.03), -6.0))
	Events.opcao_escolhida.connect(func(_p: ProblemaData, _o: OpcaoData) -> void: _tocar("escolha", 1.0, -5.0))
	Events.objeto_encontrado.connect(func() -> void: _tocar("recolher", 1.0, -4.0))
	Events.construcao_concluida.connect(func(_p: ProblemaData) -> void: _tocar("construcao", 1.0, -3.5))
	Events.parametros_mudaram.connect(_atualizar_ambiente)
	Events.construcao_iniciada.connect(_tocar_obra)
	Events.parametros_mudaram.connect(_tocar_resultado)
	# Todo botão do jogo, de qualquer tela, faz o clique ao ser apertado.
	get_tree().node_added.connect(_ligar_botao)
	for botao in get_tree().root.find_children("*", "BaseButton", true, false):
		_ligar_botao(botao)
	_na_vila = _esta_na_vila()
	_atualizar_ambiente(true)


func _aplicar_substituicoes(outro: EfeitosSonoros) -> void:
	if outro.som_passo: _sons["passo"] = outro.som_passo
	if outro.som_isca: _sons["isca"] = outro.som_isca
	if outro.som_vestigio: _sons["vestigio"] = outro.som_vestigio
	if outro.som_conversa: _sons["conversa"] = outro.som_conversa
	if outro.som_dica: _sons["dica"] = outro.som_dica
	if outro.som_escolha: _sons["escolha"] = outro.som_escolha
	if outro.som_recolher: _sons["recolher"] = outro.som_recolher
	if outro.som_construcao: _sons["construcao"] = outro.som_construcao
	if outro.som_blueprint: _sons["blueprint"] = outro.som_blueprint
	if outro.som_foco: _sons["foco"] = outro.som_foco
	if outro.som_clique: _sons["clique"] = outro.som_clique
	if outro.som_martelada: _sons["martelada"] = outro.som_martelada
	if outro.som_aparelho_abrir: _sons["aparelho_abrir"] = outro.som_aparelho_abrir
	if outro.som_aparelho_fechar: _sons["aparelho_fechar"] = outro.som_aparelho_fechar
	marteladas_na_obra = outro.marteladas_na_obra
	intervalo_martelada = outro.intervalo_martelada
	if outro.som_ambiente and _ambiente_vento:
		_ambiente_vento.stream = outro.som_ambiente
		_ambiente_vento.play()
	if outro.musica_natureza and _musica_nat_player:
		_musica_nat_player.stream = outro.musica_natureza
		_musica_nat_player.play()
	if outro.musica_tech and _musica_tech_player:
		_musica_tech_player.stream = outro.musica_tech
		_musica_tech_player.play()


func _exit_tree() -> void:
	if _instancia == self:
		_instancia = null


func _musica_autoload_ativa() -> bool:
	var gerenciador := get_node_or_null("/root/Musica")
	return gerenciador != null and gerenciador.has_method("esta_tocando") and bool(gerenciador.call("esta_tocando"))

func _esta_na_vila() -> bool:
	var cena := get_tree().current_scene
	return cena != null and cena.scene_file_path == CENA_VILA

func _process(_delta: float) -> void:
	var agora := _esta_na_vila()
	if agora != _na_vila:
		_na_vila = agora
		_atualizar_ambiente(false)

func _atualizar_ambiente(imediato := false) -> void:
	if not _ambiente_vento or not _ambiente_tech:
		return
	var t_tech := clampf(float(GameState.equilibrio) / 24.0, 0.0, 1.0)
	var db_vento := lerpf(-23.0, -30.0, t_tech) if _na_vila else DB_SILENCIO
	var db_tech := (DB_SILENCIO if t_tech <= 0.05 else lerpf(-34.0, -21.0, t_tech)) if _na_vila else DB_SILENCIO
	var db_mus_nat := lerpf(-21.0, -34.0, t_tech)
	var db_mus_tech := DB_SILENCIO if t_tech <= 0.05 else lerpf(-34.0, -22.0, t_tech)
	if imediato:
		_ambiente_vento.volume_db = db_vento
		_ambiente_tech.volume_db = db_tech
		if _musica_nat_player: _musica_nat_player.volume_db = db_mus_nat
		if _musica_tech_player: _musica_tech_player.volume_db = db_mus_tech
		return
	if _tween_ambiente:
		_tween_ambiente.kill()
	_tween_ambiente = create_tween().set_parallel(true)
	_tween_ambiente.tween_property(_ambiente_vento, "volume_db", db_vento, 1.2)
	_tween_ambiente.tween_property(_ambiente_tech, "volume_db", db_tech, 1.2)
	if _musica_nat_player:
		_tween_ambiente.tween_property(_musica_nat_player, "volume_db", db_mus_nat, 1.4)
	if _musica_tech_player:
		_tween_ambiente.tween_property(_musica_tech_player, "volume_db", db_mus_tech, 1.4)

func tocar_passo() -> void:
	_passo_alternar = not _passo_alternar
	var pitch := randf_range(0.90, 0.98) if _passo_alternar else randf_range(1.02, 1.10)
	_tocar("passo", pitch, -13.0)

func tocar_isca() -> void:
	_tocar("isca", randf_range(0.90, 1.12), -8.0)

func tocar_vestigio() -> void:
	_tocar("vestigio", randf_range(0.95, 1.05), -7.0)

func tocar_blueprint() -> void:
	_tocar("blueprint", randf_range(0.96, 1.04), -9.0)
	tocar_aparelho_abrir()

## Bip do aparelho: sobe ao abrir uma prancheta, desce ao fechar.
func tocar_aparelho_abrir() -> void:
	_tocar("aparelho_abrir", 1.0, -14.0)

func tocar_aparelho_fechar() -> void:
	_tocar("aparelho_fechar", 1.0, -15.0)

## Marteladas enquanto a obra sobe. A extremista soa mais aguda e metálica.
func _tocar_obra(_problema: ProblemaData, opcao: OpcaoData) -> void:
	_satisfacao_antes = GameState.satisfacao
	var tom := 1.0
	match opcao.id:
		"extremista": tom = 1.45
		"equilibrada": tom = 1.18
	for i in marteladas_na_obra:
		var atraso := intervalo_martelada * i
		if atraso <= 0.0:
			_tocar("martelada", tom * randf_range(0.94, 1.06), -9.0)
		else:
			get_tree().create_timer(atraso).timeout.connect(func() -> void:
				_tocar("martelada", tom * randf_range(0.94, 1.06), -9.0))

## Depois da obra: notas subindo se a aldeia ficou mais satisfeita, descendo se ficou menos.
func _tocar_resultado() -> void:
	var diferenca := GameState.satisfacao - _satisfacao_antes
	_satisfacao_antes = GameState.satisfacao
	if diferenca > 0:
		get_tree().create_timer(0.5).timeout.connect(func() -> void: _tocar("subiu", 1.0, -8.0))
	elif diferenca < 0:
		get_tree().create_timer(0.5).timeout.connect(func() -> void: _tocar("desceu", 1.0, -8.0))

func tocar_foco() -> void:
	# Mouse e teclado podem focar o mesmo botão no mesmo instante: toca uma vez só.
	var agora := Time.get_ticks_msec()
	if agora - _ultimo_foco < 70:
		return
	_ultimo_foco = agora
	_tocar("foco", randf_range(0.97, 1.04), -13.0)

func tocar_dica() -> void:
	_tocar("dica", randf_range(0.98, 1.04), -6.5)

## Planta montada no mini puzzle da entrega.
func tocar_puzzle_resolvido() -> void:
	_tocar("escolha", 1.12, -5.0)

## Pulso suave de fala durante o texto letra a letra, afinado por personagem.
func tocar_voz(falante: String) -> void:
	var pitch := 1.0
	match falante:
		"Avô": pitch = randf_range(0.72, 0.78)
		"João": pitch = randf_range(1.12, 1.20)
		"Lina": pitch = randf_range(1.02, 1.08)
		"Bento": pitch = randf_range(0.84, 0.90)
		"Tião": pitch = randf_range(0.78, 0.84)
		"Aparelho": pitch = randf_range(1.36, 1.44)
		_: pitch = randf_range(0.95, 1.05)
	_tocar("voz", pitch, -19.0)

func tocar_clique() -> void:
	_tocar("clique", randf_range(0.96, 1.06), -9.0)

func _ligar_botao(no: Node) -> void:
	var botao := no as BaseButton
	if not botao or botao.pressed.is_connected(tocar_clique):
		return
	botao.pressed.connect(tocar_clique)

func tocar_giro() -> void:
	_tocar("giro", randf_range(0.92, 1.08), -11.0)

func tocar_terra() -> void:
	_tocar("terra", randf_range(0.84, 1.02), -10.0)

func tocar_erro() -> void:
	_tocar("erro", randf_range(0.94, 1.04), -13.0)

func _tocar(nome: String, pitch := 1.0, volume_db := -6.0) -> void:
	var stream: AudioStream = _sons.get(nome)
	if not stream or _canais.is_empty():
		return
	var canal := _canais[_proximo_canal]
	_proximo_canal = (_proximo_canal + 1) % _canais.size()
	canal.stream = stream
	canal.pitch_scale = pitch
	canal.volume_db = volume_db
	canal.play()

## Pop suave de madeira/bolha (estilo UI indie moderno).
func _gerar_pop_madeira(freq_ini: float, freq_fim: float, duracao: float, ganho: float) -> AudioStreamWAV:
	var total := int(TAXA * duracao)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var fase := 0.0
	for i in range(total):
		var u := float(i) / float(total)
		var freq := lerpf(freq_ini, freq_fim, 1.0 - pow(1.0 - u, 2.5))
		fase += TAU * freq / float(TAXA)
		var env := sin(minf(u * 8.0, 1.0) * PI * 0.5) * pow(1.0 - u, 2.2)
		var corpo := sin(fase) * 0.85 + sin(fase * 2.0) * 0.15 * (1.0 - u)
		buf[i] = corpo * env * ganho
	return _empacotar_wav(buf)

## Notas estilo kalimba/marimba que se sobrepõem com decaimento natural e leve eco de sala.
func _gerar_kalimba_sobreposta(frequencias: Array[float], atraso: float, cauda: float, ganho: float) -> AudioStreamWAV:
	var duracao_total := atraso * float(maxi(0, frequencias.size() - 1)) + cauda + 0.12
	var total := int(TAXA * duracao_total)
	var buf := PackedFloat32Array()
	buf.resize(total)

	for idx in range(frequencias.size()):
		var freq := frequencias[idx]
		var inicio := int(TAXA * atraso * float(idx))
		var tam_nota := int(TAXA * cauda)
		var fase := 0.0
		var fase_h := 0.0
		for i in range(tam_nota):
			var pos := inicio + i
			if pos >= total:
				break
			var u := float(i) / float(tam_nota)
			# Leve assentamento de afinação no ataque (característica de percussão de madeira).
			var bend := 1.0 + 0.015 * exp(-u * 35.0)
			fase += TAU * freq * bend / float(TAXA)
			fase_h += TAU * freq * 2.756 / float(TAXA) # harmônico de barra de madeira/kalimba
			var ataque := minf(1.0, float(i) / (float(TAXA) * 0.004))
			var decaimento := exp(-u * 5.2)
			var brilho := exp(-u * 18.0)
			var amostra := (sin(fase) * 0.78 + sin(fase * 2.0) * 0.16 * exp(-u * 9.0) + sin(fase_h) * 0.12 * brilho)
			buf[pos] += amostra * ataque * decaimento * ganho

	# Eco sutil de sala (90ms) para soar quente e espacial.
	var delay_samples := int(TAXA * 0.09)
	for i in range(delay_samples, total):
		buf[i] += buf[i - delay_samples] * 0.22

	return _empacotar_wav(buf)

## Batida seca de madeira: ataque com ruído e um corpo grave curto.
func _gerar_martelada() -> AudioStreamWAV:
	var total := int(TAXA * 0.12)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var fase := 0.0
	for i in range(total):
		var u := float(i) / float(total)
		fase += TAU * lerpf(190.0, 120.0, u) / float(TAXA)
		var corpo := sin(fase) * exp(-u * 9.0)
		var estalo := randf_range(-1.0, 1.0) * exp(-u * 60.0)
		buf[i] = (corpo * 0.7 + estalo * 0.45) * 0.4
	return _empacotar_wav(buf)

## Bip curto e limpo do aparelho, uma nota por frequência.
func _gerar_bip(frequencias: Array[float]) -> AudioStreamWAV:
	var nota := int(TAXA * 0.06)
	var buf := PackedFloat32Array()
	buf.resize(nota * frequencias.size())
	for n in frequencias.size():
		var fase := 0.0
		for i in range(nota):
			var u := float(i) / float(nota)
			fase += TAU * frequencias[n] / float(TAXA)
			var env := minf(1.0, u * 20.0) * pow(1.0 - u, 1.5)
			buf[n * nota + i] = (sin(fase) * 0.8 + sin(fase * 3.0) * 0.08) * env * 0.18
	return _empacotar_wav(buf)

## Passo suave na terra/grama: pequeno baque grave + leve roçar de folhas.
func _gerar_passo_organico() -> AudioStreamWAV:
	var total := int(TAXA * 0.065)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var fase := 0.0
	var lp1 := 0.0
	var lp2 := 0.0
	for i in range(total):
		var u := float(i) / float(total)
		var freq := lerpf(135.0, 58.0, u)
		fase += TAU * freq / float(TAXA)
		var env_baque := minf(1.0, u * 16.0) * exp(-u * 8.5)
		var baque := sin(fase) * env_baque * 0.32
		# Ruído duplamente filtrado para textura suave de grama/terra.
		var ruido := randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, ruido, 0.14)
		lp2 = lerpf(lp2, lp1, 0.20)
		var env_folha := sin(u * PI) * pow(1.0 - u, 1.4)
		buf[i] = baque + lp2 * env_folha * 0.28
	return _empacotar_wav(buf)

## Farfalhar suave de moita/palha com dois micro-pulsos orgânicos.
func _gerar_folhagem() -> AudioStreamWAV:
	var total := int(TAXA * 0.14)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var lp1 := 0.0
	var lp2 := 0.0
	var fase_pop := 0.0
	for i in range(total):
		var u := float(i) / float(total)
		var ruido := randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, ruido, 0.22)
		lp2 = lerpf(lp2, lp1, 0.26)
		var pulso1 := sin(clampf(u * 2.2, 0.0, 1.0) * PI)
		var pulso2 := sin(clampf((u - 0.35) * 2.0, 0.0, 1.0) * PI) * 0.65
		var env := maxf(pulso1, pulso2) * (1.0 - u * 0.5)
		# Micro-estalo suave de galho no início.
		fase_pop += TAU * lerpf(320.0, 190.0, u) / float(TAXA)
		var galho := sin(fase_pop) * exp(-u * 24.0) * 0.12
		buf[i] = lp2 * env * 0.34 + galho
	return _empacotar_wav(buf)

func _empacotar_wav(amostras: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var dados := PackedByteArray()
	dados.resize(amostras.size() * 2)
	for i in range(amostras.size()):
		# Soft-clipping suave (tanh) evita qualquer distorção áspera.
		var v := int(clampf(tanh(amostras[i]), -1.0, 1.0) * 32767.0)
		dados.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = TAXA
	wav.stereo = false
	wav.data = dados
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = amostras.size()
	return wav

## Sopro suave de papel/grade desenhando no aparelho (Blueprint).
func _gerar_folha_blueprint() -> AudioStreamWAV:
	var total := int(TAXA * 0.28)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var lp1 := 0.0
	var lp2 := 0.0
	var fase := 0.0
	for i in range(total):
		var u := float(i) / float(total)
		lp1 = lerpf(lp1, randf_range(-1.0, 1.0), 0.16)
		lp2 = lerpf(lp2, lp1, 0.22)
		var env := sin(u * PI) * pow(1.0 - u, 0.7)
		fase += TAU * lerpf(620.0, 940.0, u) / float(TAXA)
		buf[i] = lp2 * env * 0.24 + sin(fase) * env * 0.05
	return _empacotar_wav(buf)

## Gorjeio curto e distante de pássaro na copa da Grande Árvore.
func _gerar_passaro() -> AudioStreamWAV:
	var total := int(TAXA * 0.26)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var fase := 0.0
	for i in range(total):
		var u := float(i) / float(total)
		var pulso := 0.0
		var freq := 1600.0
		if u < 0.42:
			var a := u / 0.42
			pulso = sin(a * PI)
			freq = lerpf(1550.0, 2250.0, a)
		elif u > 0.54:
			var b := (u - 0.54) / 0.46
			pulso = sin(b * PI) * 0.85
			freq = lerpf(2100.0, 1720.0, b)
		fase += TAU * freq / float(TAXA)
		buf[i] = sin(fase) * pulso * 0.16
	return _empacotar_wav(buf)

## Brisa contínua suave em loop (crossfade nas pontas para não estalar).
func _gerar_brisa_loop() -> AudioStreamWAV:
	var total := int(TAXA * 2.8)
	var bruto := PackedFloat32Array()
	bruto.resize(total)
	var lp1 := 0.0
	var lp2 := 0.0
	var lp3 := 0.0
	for i in range(total):
		var u := float(i) / float(total)
		var lfo := 0.75 + 0.25 * sin(TAU * u)
		lp1 = lerpf(lp1, randf_range(-1.0, 1.0), 0.025)
		lp2 = lerpf(lp2, lp1, 0.04)
		lp3 = lerpf(lp3, lp2, 0.06)
		bruto[i] = lp3 * lfo * 0.65
	var fade := int(TAXA * 0.25)
	for i in range(fade):
		var k := float(i) / float(fade)
		bruto[i] = lerpf(bruto[total - fade + i], bruto[i], k)
	return _empacotar_wav(bruto, true)

## Zumbido eletrônico sutil em loop quando a aldeia pende para tecnologia.
func _gerar_zumbido_tech_loop() -> AudioStreamWAV:
	var total := int(TAXA * 2.0)
	var buf := PackedFloat32Array()
	buf.resize(total)
	for i in range(total):
		var t := float(i) / float(TAXA)
		var lfo := 0.85 + 0.15 * sin(TAU * 0.5 * t)
		var onda := sin(TAU * 110.0 * t) * 0.55 + sin(TAU * 165.0 * t) * 0.25 + sin(TAU * 220.0 * t) * 0.20
		buf[i] = onda * lfo * 0.14
	return _empacotar_wav(buf, true)

## Sopro curtinho e macio de fala para diálogos.
func _gerar_voz() -> AudioStreamWAV:
	var total := int(TAXA * 0.038)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var fase := 0.0
	for i in range(total):
		var u := float(i) / float(total)
		var freq := lerpf(340.0, 390.0, u)
		fase += TAU * freq / float(TAXA)
		var env := sin(u * PI) * pow(1.0 - u, 1.3)
		buf[i] = (sin(fase) * 0.8 + sin(fase * 2.0) * 0.2) * env * 0.22
	return _empacotar_wav(buf)

## Acorde ambiente calmo em Ré maior (natureza/aldeia), loop contínuo de 6s.
func _gerar_musica_natureza_loop() -> AudioStreamWAV:
	var duracao := 6.0
	var total := int(TAXA * duracao)
	var buf := PackedFloat32Array()
	buf.resize(total)
	# Frequências ajustadas a múltiplos inteiros de 1/6 Hz para loop sem clique.
	var notas := [146.833, 220.0, 293.667, 370.0]
	for i in range(total):
		var t := float(i) / float(TAXA)
		var u := t / duracao
		var respiracao := 0.72 + 0.28 * sin(TAU * u)
		var pulso := 0.85 + 0.15 * sin(TAU * 2.0 * u + 1.1)
		var soma := 0.0
		soma += sin(TAU * notas[0] * t) * 0.34
		soma += sin(TAU * notas[1] * t) * 0.26 * pulso
		soma += sin(TAU * notas[2] * t) * 0.22
		soma += sin(TAU * notas[3] * t) * 0.14 * (0.6 + 0.4 * sin(TAU * u + 2.0))
		buf[i] = soma * respiracao * 0.16
	return _empacotar_wav(buf, true)

## Pad cristalino sutil que entra quando a aldeia pende para tecnologia, loop de 6s.
func _gerar_musica_tech_loop() -> AudioStreamWAV:
	var duracao := 6.0
	var total := int(TAXA * duracao)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var notas := [220.0, 330.0, 440.0, 554.333]
	for i in range(total):
		var t := float(i) / float(TAXA)
		var u := t / duracao
		var onda := 0.78 + 0.22 * sin(TAU * u + 0.5)
		var brilho := 0.5 + 0.5 * sin(TAU * 3.0 * u)
		var soma := 0.0
		soma += sin(TAU * notas[0] * t) * 0.30
		soma += sin(TAU * notas[1] * t) * 0.24
		soma += sin(TAU * notas[2] * t) * 0.18 * brilho
		soma += sin(TAU * notas[3] * t) * 0.10 * (1.0 - brilho)
		buf[i] = soma * onda * 0.14
	return _empacotar_wav(buf, true)
