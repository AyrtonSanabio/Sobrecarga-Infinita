extends RefCounted

const MIX_RATE := 22050

static func build_sfx_library() -> Dictionary:
	return {
		"shot_light": _sweep(0.075, 1180.0, 310.0, 0.62, 0.18, 0.28),
		"shot_heavy": _sweep(0.105, 760.0, 145.0, 0.72, 0.22, 0.36),
		"shot_railgun": _sweep(0.19, 2280.0, 92.0, 0.82, 0.12, 0.48),
		"shot_explosive": _sweep(0.16, 520.0, 72.0, 0.86, 0.34, 0.56),
		"critical": _chime(0.13, 1760.0, 2.0, 0.62),
		"impact": _sweep(0.055, 340.0, 120.0, 0.5, 0.5, 0.24),
		"kill": _sweep(0.1, 620.0, 86.0, 0.68, 0.42, 0.38),
		"shield_break": _chime(0.24, 1320.0, 1.51, 0.72),
		"armor_break": _sweep(0.18, 410.0, 96.0, 0.78, 0.62, 0.48),
		"execution": _sweep(0.24, 980.0, 58.0, 0.9, 0.28, 0.64),
		"combo": _chime(0.17, 520.0, 1.5, 0.62),
		"card_common": _chime(0.22, 460.0, 1.25, 0.48),
		"card_rare": _chime(0.3, 620.0, 1.5, 0.58),
		"card_legendary": _chime(0.48, 420.0, 2.0, 0.72),
		"card_select": _sweep(0.16, 360.0, 920.0, 0.58, 0.08, 0.42),
		"overdrive": _sweep(0.42, 170.0, 1180.0, 0.74, 0.16, 0.6),
		"chain": _chime(0.36, 740.0, 1.618, 0.68),
		"jackpot": _chime(0.42, 880.0, 2.0, 0.72),
		"danger_heartbeat": _heartbeat(),
		"danger_siren": _siren(),
		"fusion": _sweep(0.35, 180.0, 680.0, 0.76, 0.2, 0.56),
		"stage_break": _sweep(0.2, 540.0, 84.0, 0.76, 0.52, 0.46),
		"incubate": _chime(0.18, 310.0, 1.18, 0.42),
		"plasma": _sweep(0.46, 3200.0, 118.0, 0.86, 0.08, 0.66),
		"orbital": _sweep(0.58, 140.0, 44.0, 0.92, 0.42, 0.72),
		"temporal": _sweep(0.52, 180.0, 1480.0, 0.7, 0.1, 0.58),
		"theme_shift": _chime(0.62, 330.0, 1.618, 0.74),
		"level_up": _chime(0.24, 760.0, 1.25, 0.66),
		"score_rise": _chime(0.18, 1180.0, 1.62, 0.62),
		"score_overflow": _sweep(0.48, 1860.0, 92.0, 0.76, 0.16, 0.7),
		"ui_scan": _sweep(0.08, 2160.0, 1260.0, 0.4, 0.06, 0.22),
		"return_volley": _sweep(0.28, 210.0, 1780.0, 0.72, 0.12, 0.56),
		"portal_open": _chime(0.42, 235.0, 2.42, 0.62),
		"portal_shot": _sweep(0.12, 1380.0, 285.0, 0.62, 0.10, 0.42),
		"mirror_reflect": _chime(0.16, 1420.0, 1.414, 0.50),
		"mirror_break": _sweep(0.4, 2820.0, 74.0, 0.70, 0.55, 0.66),
		"electric_crackle": _sweep(0.09, 3600.0, 440.0, 0.38, 0.72, 0.38),
		"electric_hum": _chime(0.32, 92.0, 3.0, 0.56),
		"electric_circuit": _sweep(0.44, 96.0, 1860.0, 0.68, 0.30, 0.68),
		"auto_upgrade": _chime(0.34, 740.0, 1.5, 0.66),
		"sequence_guard": _chime(0.28, 330.0, 2.0, 0.56),
		"emergency_shot": _sweep(0.2, 1180.0, 68.0, 0.88, 0.22, 0.62),
		"card_heroic": _chime(0.78, 82.5, 5.0, 0.78),
		"heroic_evolution": _sweep(0.72, 74.0, 2640.0, 0.72, 0.18, 0.74),
		"rank_up": _chime(0.62, 246.0, 2.5, 0.78),
		"record_break": _sweep(0.68, 180.0, 3260.0, 0.76, 0.12, 0.78),
		"boss_convergence": _sweep(0.86, 58.0, 420.0, 0.9, 0.28, 0.72),
		"boss_spawn": _sweep(0.92, 46.0, 920.0, 0.92, 0.34, 0.8),
		"boss_segment": _sweep(0.25, 860.0, 62.0, 0.86, 0.48, 0.68),
		"boss_phase": _chime(0.7, 96.0, 6.0, 0.82),
		"boss_defeated": _sweep(1.15, 72.0, 3520.0, 0.82, 0.22, 0.84),
		"boss_reward": _chime(0.82, 164.0, 3.0, 0.8),
	}

static func build_music_layers() -> Dictionary:
	return {
		"ambient": _music_ambient(4.0),
		"rhythm": _music_rhythm(2.0),
		"power": _music_power(2.0),
		"bass": _music_bass(2.0),
		"surge": _music_surge(2.0),
	}

static func _sweep(duration: float, start_frequency: float, end_frequency: float, body: float, noise: float, gain: float) -> AudioStreamWAV:
	return _build_wave(duration, func(time: float, progress: float, index: int) -> float:
		var frequency := lerpf(start_frequency, end_frequency, progress)
		var fundamental := sin(TAU * frequency * time)
		var harmonic := sin(TAU * frequency * 2.03 * time) * 0.24
		var deterministic_noise := sin(index * 12.9898 + index * index * 0.00031) * noise
		var click := sin(TAU * 4800.0 * time) * pow(1.0 - progress, 11.0) * 0.3
		var envelope := pow(1.0 - progress, 2.8)
		return (fundamental * body + harmonic + deterministic_noise + click) * envelope * gain
	)

static func _chime(duration: float, frequency: float, ratio: float, gain: float) -> AudioStreamWAV:
	return _build_wave(duration, func(time: float, progress: float, _index: int) -> float:
		var attack := minf(1.0, progress * 18.0)
		var envelope := attack * pow(1.0 - progress, 2.1)
		var tone := sin(TAU * frequency * time) * 0.7
		tone += sin(TAU * frequency * ratio * time) * 0.28
		tone += sin(TAU * frequency * 2.01 * time) * 0.12
		return tone * envelope * gain
	)

static func _heartbeat() -> AudioStreamWAV:
	return _build_wave(0.38, func(time: float, _progress: float, _index: int) -> float:
		var first := exp(-pow((time - 0.055) * 32.0, 2.0))
		var second := exp(-pow((time - 0.19) * 38.0, 2.0)) * 0.68
		return sin(TAU * 72.0 * time) * (first + second) * 0.72
	)

static func _siren() -> AudioStreamWAV:
	return _build_wave(0.72, func(time: float, progress: float, _index: int) -> float:
		var frequency := 430.0 + sin(time * TAU * 2.2) * 145.0
		return sin(TAU * frequency * time) * sin(PI * progress) * 0.46
	)

static func _music_ambient(duration: float) -> AudioStreamWAV:
	var stream := _build_wave(duration, func(time: float, _progress: float, _index: int) -> float:
		var pad := sin(TAU * 55.0 * time) * 0.44
		pad += sin(TAU * 82.5 * time) * 0.27
		pad += sin(TAU * 110.0 * time) * 0.15
		return pad * (0.42 + sin(TAU * 0.25 * time) * 0.08)
	)
	_set_loop(stream)
	return stream

static func _music_rhythm(duration: float) -> AudioStreamWAV:
	var stream := _build_wave(duration, func(time: float, _progress: float, _index: int) -> float:
		var beat_phase := fmod(time * 4.0, 1.0)
		var pulse := exp(-beat_phase * 11.0)
		var click := sin(TAU * 124.0 * time) * pulse * 0.46
		var hat := sin(TAU * 3100.0 * time) * exp(-fmod(time * 8.0, 1.0) * 17.0) * 0.08
		return click + hat
	)
	_set_loop(stream)
	return stream

static func _music_power(duration: float) -> AudioStreamWAV:
	var notes := [110.0, 138.75, 165.0, 220.0, 165.0, 138.75, 123.75, 165.0]
	var stream := _build_wave(duration, func(time: float, _progress: float, _index: int) -> float:
		var note_index := mini(notes.size() - 1, floori(fmod(time, duration) / duration * notes.size()))
		var frequency: float = notes[note_index]
		var local_phase := fmod(time * notes.size() / duration, 1.0)
		var envelope := 0.28 + exp(-local_phase * 5.0) * 0.38
		return (sin(TAU * frequency * time) * 0.5 + sin(TAU * frequency * 2.0 * time) * 0.16) * envelope
	)
	_set_loop(stream)
	return stream

static func _music_bass(duration: float) -> AudioStreamWAV:
	var stream := _build_wave(duration, func(time: float, _progress: float, _index: int) -> float:
		var beat := fmod(time * 2.0, 1.0)
		var envelope := 0.18 + exp(-beat * 8.0) * 0.68
		var frequency := 41.25 if fmod(time, duration) < duration * 0.5 else 55.0
		return (sin(TAU * frequency * time) * 0.66 + sin(TAU * frequency * 2.0 * time) * 0.18) * envelope
	)
	_set_loop(stream)
	return stream

static func _music_surge(duration: float) -> AudioStreamWAV:
	var notes := [220.0, 277.5, 330.0, 440.0, 554.0, 440.0, 660.0, 880.0]
	var stream := _build_wave(duration, func(time: float, _progress: float, _index: int) -> float:
		var note_index := floori(fmod(time * 8.0 / duration, float(notes.size())))
		var local_phase := fmod(time * 8.0 / duration, 1.0)
		var gate := exp(-local_phase * 7.0)
		var frequency: float = notes[note_index]
		return (sin(TAU * frequency * time) * 0.42 + sin(TAU * frequency * 1.5 * time) * 0.16) * gate
	)
	_set_loop(stream)
	return stream

static func _build_wave(duration: float, sample_function: Callable) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	var sample_count := roundi(MIX_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for index in sample_count:
		var time := float(index) / MIX_RATE
		var progress := float(index) / maxf(1.0, sample_count - 1.0)
		var sample := clampf(float(sample_function.call(time, progress, index)), -1.0, 1.0)
		bytes.encode_s16(index * 2, roundi(sample * 32767.0))
	stream.data = bytes
	return stream

static func _set_loop(stream: AudioStreamWAV) -> void:
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = stream.data.size() / 2
