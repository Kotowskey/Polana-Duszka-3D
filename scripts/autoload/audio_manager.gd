extends Node

const SAMPLE_RATE := 22050
const SFX_POOL_SIZE := 10

var _sfx_streams: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _bgm_player: AudioStreamPlayer

var sfx_enabled: bool = true
var music_enabled: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_players()
	_generate_all_sfx()
	_generate_and_play_bgm()


func _exit_tree() -> void:
	if _bgm_player:
		_bgm_player.stop()
		_bgm_player.stream = null
	for p in _sfx_pool:
		p.stop()
		p.stream = null
	_sfx_streams.clear()


func _setup_players() -> void:
	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.volume_db = -8.0
		add_child(player)
		_sfx_pool.append(player)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -18.0
	add_child(_bgm_player)


func play_sfx(sound_name: String, pitch_jitter: float = 0.06, volume_offset_db: float = 0.0) -> void:
	if not sfx_enabled or not _sfx_streams.has(sound_name):
		return
	var player := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % SFX_POOL_SIZE
	player.stream = _sfx_streams[sound_name]
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.volume_db = -8.0 + volume_offset_db
	player.play()


func set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	if _bgm_player == null:
		return
	if enabled and not _bgm_player.playing:
		_bgm_player.play()
	elif not enabled and _bgm_player.playing:
		_bgm_player.stop()


func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled


func _generate_all_sfx() -> void:
	_sfx_streams["shoot"] = _build_glide_tone(0.11, 680.0, 390.0, "triangle", 0.34, 0.008)
	_sfx_streams["shoot_heavy"] = _build_glide_tone(0.18, 420.0, 190.0, "triangle", 0.44, 0.01)
	_sfx_streams["special"] = _build_chord([329.63, 440.0, 523.25, 659.25], 0.45, 0.28, 0.015)
	_sfx_streams["hit"] = _build_glide_tone(0.09, 260.0, 110.0, "sine", 0.38, 0.004)
	_sfx_streams["enemy_defeat"] = _build_arpeggio([392.0, 523.25, 659.25], 0.065, 0.16, 0.28)
	_sfx_streams["player_hurt"] = _build_glide_tone(0.24, 210.0, 95.0, "triangle", 0.42, 0.01)
	_sfx_streams["dash"] = _build_whoosh(0.18, 0.28)
	_sfx_streams["jump"] = _build_glide_tone(0.14, 260.0, 520.0, "sine", 0.26, 0.01)
	_sfx_streams["pickup"] = _build_arpeggio([587.33, 880.0], 0.045, 0.12, 0.24)
	_sfx_streams["heal"] = _build_arpeggio([440.0, 554.37, 659.25, 880.0], 0.06, 0.18, 0.26)
	_sfx_streams["upgrade"] = _build_arpeggio([392.0, 493.88, 587.33, 783.99], 0.08, 0.28, 0.32)
	_sfx_streams["portal"] = _build_chord([261.63, 392.0, 493.88, 587.33], 0.55, 0.28, 0.06)
	_sfx_streams["boss_roar"] = _build_glide_tone(0.55, 165.0, 72.0, "triangle", 0.45, 0.04)


func _generate_and_play_bgm() -> void:
	var duration := 8.0
	var count := int(SAMPLE_RATE * duration)
	var buffer := PackedFloat32Array()
	buffer.resize(count)

	var melody := [
		523.25, 659.25, 587.33, 440.0,
		392.0, 440.0, 523.25, 0.0,
		587.33, 659.25, 783.99, 659.25,
		523.25, 440.0, 392.0, 0.0
	]
	var bass := [
		174.61, 0.0, 0.0, 0.0,
		196.00, 0.0, 0.0, 0.0,
		130.81, 0.0, 0.0, 0.0,
		220.00, 0.0, 196.00, 0.0
	]

	var step_sec := 0.5
	for idx in melody.size():
		var start_t := idx * step_sec
		var freq: float = melody[idx]
		if freq > 0.0:
			_add_kalimba_note(buffer, count, start_t, freq, 0.65, 0.14)
		var bass_freq: float = bass[idx]
		if bass_freq > 0.0:
			_add_kalimba_note(buffer, count, start_t, bass_freq, 1.25, 0.10)

	var stream := _samples_to_wav(buffer, true)
	_bgm_player.stream = stream
	if music_enabled:
		_bgm_player.play()


func _add_kalimba_note(buffer: PackedFloat32Array, total_samples: int, start_sec: float, freq: float, length_sec: float, amp: float) -> void:
	var start_idx := int(start_sec * SAMPLE_RATE)
	var note_samples := int(length_sec * SAMPLE_RATE)
	var attack_samples := maxi(1, int(0.015 * SAMPLE_RATE))

	for i in note_samples:
		var t := float(i) / SAMPLE_RATE
		var env := 1.0
		if i < attack_samples:
			env = float(i) / float(attack_samples)
		else:
			env = exp(-3.8 * t / length_sec)
		var wave := sin(TAU * freq * t) * 0.8 + sin(TAU * freq * 2.0 * t) * 0.2
		var target_idx := (start_idx + i) % total_samples
		buffer[target_idx] += wave * env * amp


func _build_glide_tone(duration: float, f_start: float, f_end: float, wave_type: String, amp: float, attack_sec: float) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * duration))
	var buffer := PackedFloat32Array()
	buffer.resize(count)
	var attack_samples := maxi(1, int(attack_sec * SAMPLE_RATE))
	var phase := 0.0

	for i in count:
		var progress := float(i) / float(count)
		var freq := lerpf(f_start, f_end, progress)
		phase += TAU * freq / SAMPLE_RATE
		var env := (float(i) / float(attack_samples)) if i < attack_samples else (1.0 - progress)
		env = clampf(env, 0.0, 1.0)
		var val := 0.0
		match wave_type:
			"triangle":
				var p := fmod(phase / TAU, 1.0)
				val = 4.0 * absf(p - 0.5) - 1.0
			_:
				val = sin(phase)
		buffer[i] = val * env * env * amp

	return _samples_to_wav(buffer, false)


func _build_chord(freqs: Array, duration: float, amp: float, attack_sec: float) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * duration))
	var buffer := PackedFloat32Array()
	buffer.resize(count)
	var attack_samples := maxi(1, int(attack_sec * SAMPLE_RATE))
	var per_voice := amp / maxf(1.0, float(freqs.size()))

	for i in count:
		var t := float(i) / SAMPLE_RATE
		var progress := float(i) / float(count)
		var env := (float(i) / float(attack_samples)) if i < attack_samples else exp(-3.2 * progress)
		var sum := 0.0
		for f in freqs:
			sum += sin(TAU * float(f) * t)
		buffer[i] = sum * env * per_voice

	return _samples_to_wav(buffer, false)


func _build_arpeggio(freqs: Array, step_sec: float, note_len: float, amp: float) -> AudioStreamWAV:
	var total_dur := float(freqs.size() - 1) * step_sec + note_len
	var count := maxi(1, int(SAMPLE_RATE * total_dur))
	var buffer := PackedFloat32Array()
	buffer.resize(count)
	for i in freqs.size():
		_add_kalimba_note(buffer, count, float(i) * step_sec, float(freqs[i]), note_len, amp)
	return _samples_to_wav(buffer, false)


func _build_whoosh(duration: float, amp: float) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * duration))
	var buffer := PackedFloat32Array()
	buffer.resize(count)
	var prev := 0.0
	for i in count:
		var progress := float(i) / float(count)
		var env := sin(PI * progress)
		var noise := randf_range(-1.0, 1.0)
		prev = lerpf(prev, noise, 0.22)
		buffer[i] = prev * env * amp
	return _samples_to_wav(buffer, false)


func _samples_to_wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var clamped := clampf(samples[i], -0.98, 0.98)
		bytes.encode_s16(i * 2, int(clamped * 32767.0))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav
