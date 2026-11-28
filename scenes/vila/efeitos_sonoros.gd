class_name EfeitosSonoros
extends Node

const TAXA := 44100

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

var _sons: Dictionary[String, AudioStream] = {}
var _canais: Array[AudioStreamPlayer] = []
var _proximo_canal := 0
var _passo_alternar := false

func _ready() -> void:
	add_to_group("sfx")
	for i in range(8):
		var player := AudioStreamPlayer.new()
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

	Events.conversa_iniciada.connect(func(_p: ProblemaData) -> void: _tocar("conversa", randf_range(0.96, 1.05), -6.0))
	Events.dica_pedida.connect(func(_t: String) -> void: _tocar("dica", randf_range(0.98, 1.03), -6.0))
	Events.opcao_escolhida.connect(func(_p: ProblemaData, _o: OpcaoData) -> void: _tocar("escolha", 1.0, -5.0))
	Events.objeto_encontrado.connect(func() -> void: _tocar("recolher", 1.0, -4.0))
	Events.construcao_concluida.connect(func(_p: ProblemaData) -> void: _tocar("construcao", 1.0, -3.5))

func tocar_passo() -> void:
	_passo_alternar = not _passo_alternar
	var pitch := randf_range(0.90, 0.98) if _passo_alternar else randf_range(1.02, 1.10)
	_tocar("passo", pitch, -13.0)

func tocar_isca() -> void:
	_tocar("isca", randf_range(0.90, 1.12), -8.0)

func tocar_vestigio() -> void:
	_tocar("vestigio", randf_range(0.95, 1.05), -7.0)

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

func _empacotar_wav(amostras: PackedFloat32Array) -> AudioStreamWAV:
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
	return wav
