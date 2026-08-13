extends Node

const AudioFactory = preload("res://scripts/audio/procedural_audio_factory.gd")

const POOL_SIZES := {
	"shot": 6,
	"impact": 5,
	"stinger": 4,
	"ui": 3,
}

var streams: Dictionary = {}
var pools: Dictionary = {}
var music_players: Dictionary = {}
var music_targets := {"ambient": -24.0, "rhythm": -60.0, "power": -60.0, "bass": -60.0, "surge": -60.0}
var voice_player: AudioStreamPlayer
var cooldowns: Dictionary = {}
var danger_active := false
var danger_heartbeat_timer := 0.0
var shot_stream: AudioStreamWAV
var play_count := 0
var layer_play_count := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	streams = AudioFactory.build_sfx_library()
	shot_stream = streams.get("shot_light")
	for pool_name in POOL_SIZES:
		_create_pool(str(pool_name), int(POOL_SIZES[pool_name]))
	_create_music_players()
	voice_player = AudioStreamPlayer.new()
	voice_player.bus = "Master"
	add_child(voice_player)

func _process(delta: float) -> void:
	for key in cooldowns.keys():
		cooldowns[key] = maxf(0.0, float(cooldowns[key]) - delta)
	for layer_name in music_players:
		var player: AudioStreamPlayer = music_players[layer_name]
		player.volume_db = move_toward(player.volume_db, float(music_targets[layer_name]), delta * 18.0)
	if danger_active:
		danger_heartbeat_timer -= delta
		if danger_heartbeat_timer <= 0.0:
			_play("stinger", "danger_heartbeat", -8.0, 1.0, "heartbeat", 0.15)
			danger_heartbeat_timer = 0.72

func update_from_model(model, _battle_speed: float = 1.0) -> void:
	if model == null:
		return
	var combat := str(model.state) == "combat"
	var active_run := combat or (str(model.state) == "draft" and int(model.cards_chosen) > 0)
	var threat := clampf((float(model.current_level) - 1.0) / 18.0, 0.0, 1.0)
	var combo_energy := clampf(log(1.0 + float(model.combo_count)) / log(180.0), 0.0, 1.0)
	var build_power := clampf(float(model.get_visual_tier()) / 4.0, 0.0, 1.0)
	var construct_power := clampf(float(model.portals.size() + model.mirrors.size()) / 6.0, 0.0, 1.0)
	var heroic_power := clampf(float(model.get_heroic_count()) / 3.0, 0.0, 1.0)
	var boss_power := 1.0 if bool(model.boss_active) or bool(model.boss_pending) else 0.0
	music_targets.ambient = -25.0 if active_run else -34.0
	music_targets.rhythm = lerpf(-42.0, -15.0, maxf(threat, combo_energy)) if active_run else -60.0
	music_targets.power = lerpf(-44.0, -13.0, maxf(build_power, model.get_overdrive_progress())) if active_run else -60.0
	music_targets.bass = lerpf(-48.0, -8.0, maxf(boss_power, maxf(threat, heroic_power))) if active_run else -60.0
	music_targets.surge = lerpf(-52.0, -9.0, maxf(boss_power, maxf(combo_energy, maxf(construct_power, heroic_power)))) if active_run else -60.0
	var now_danger := combat and float(model.get_danger_ratio()) >= 0.85
	if now_danger and not danger_active:
		danger_heartbeat_timer = 0.0
		_play("stinger", "danger_siren", -7.0, 1.0, "danger_siren", 1.0)
	danger_active = now_danger

func play_event(event: Dictionary) -> void:
	var event_type := str(event.get("type", ""))
	match event_type:
		"shot": _play_shot(event)
		"kill":
			_play("impact", "kill", -13.0 if not bool(event.get("elite", false)) else -7.0, 0.92 if bool(event.get("elite", false)) else 1.05, "kill", 0.045)
		"shield_break": _play("impact", "shield_break", -5.0, 1.0, "shield_break", 0.08)
		"armor_break": _play("impact", "armor_break", -5.0, 1.0, "armor_break", 0.08)
		"execution": _play("impact", "execution", -4.0, 0.94, "execution", 0.1)
		"level": _play("ui", "level_up", -6.0, 1.0, "level_up", 0.18)
		"combo_tier":
			var multiplier := maxf(2.0, float(event.get("multiplier", 2.0)))
			_play("stinger", "combo", -5.0, clampf(0.86 + log(multiplier) / log(2.0) * 0.065, 0.9, 1.5), "combo", 0.12)
		"draft": _play_draft(event)
		"card":
			var card: Dictionary = event.get("card", {})
			var rarity := str(card.get("rarity", "common"))
			if rarity == "apex":
				rarity = "heroic"
			var selection_pitch := 0.94 if rarity == "common" else (1.07 if rarity == "rare" else 1.2)
			_play("ui", "card_select", -6.0, selection_pitch, "card_select", 0.08)
			_play("ui", "card_" + rarity, -12.0 if rarity != "legendary" else -8.0, 1.0, "card_select_accent", 0.08)
		"card_evolution":
			_play("stinger", "card_legendary", -4.0, 1.08, "evolution", 0.2)
		"heroic_evolution":
			_play("stinger", "heroic_evolution", -1.0, 1.0, "heroic_evolution", 0.4)
		"overdrive":
			_play("stinger", "overdrive", -3.0, 1.0, "overdrive", 0.25)
			_play_voice("overdrive")
		"chain_reaction":
			_play("stinger", "chain", -3.0, 1.0, "chain", 0.2)
			_play_voice("chain_reaction")
		"jackpot_ready": _play("stinger", "jackpot", -4.0, 1.0, "jackpot", 0.2)
		"fusion": _play("impact", "fusion", -5.0, 0.9, "fusion", 0.12)
		"stage_break": _play("impact", "stage_break", -5.0, 1.0, "stage", 0.08)
		"incubate": _play("impact", "incubate", -11.0, 1.0, "incubate", 0.12)
		"massacre": _play("stinger", "chain", -5.0, 0.86, "massacre", 0.18)
		"plasma_beam": _play("stinger", "plasma", -2.0, 1.0, "plasma", 0.2)
		"orbital_strike": _play("stinger", "orbital", -2.0, 1.0, "orbital", 0.25)
		"temporal_reversal": _play("stinger", "temporal", -3.0, 1.0, "temporal", 0.25)
		"score_overflow":
			var stage := int(event.get("stage", 0))
			var pitch := clampf(0.95 + stage * 0.06, 0.95, 1.45)
			_play("stinger", "score_overflow", -2.0, pitch, "score_overflow", 0.24)
			_play("ui", "score_rise", -8.0, 1.0 + minf(0.2, stage * 0.04), "score_rise", 0.08)
		"theme_shift": _play("stinger", "theme_shift", -2.0, 1.0 + int(event.get("stage", 1)) * 0.05, "theme_shift", 0.3)
		"power_online": _play("stinger", "card_legendary", -4.0, 1.12, "power_online", 0.2)
		"portal_open": _play("stinger", "portal_open", -5.0, 1.0, "portal_open", 0.12)
		"portal_overcharge":
			_play("stinger", "portal_open", -2.0, 1.22, "portal_overcharge", 0.1)
			_play("ui", "score_rise", -8.0, 1.18, "portal_overcharge_rise", 0.08)
		"portal_volley": _play("shot", "portal_shot", -10.0, 1.0 + minf(0.2, (event.get("shots", []) as Array).size() * 0.04), "portal_volley", 0.05)
		"portal_power_echo": _play("stinger", "portal_open", -3.0, 0.72, "portal_echo", 0.18)
		"mirror_open": _play("stinger", "mirror_reflect", -8.0, 0.82, "mirror_open", 0.1)
		"mirror_overcharge":
			_play("stinger", "mirror_reflect", -3.0, 1.24, "mirror_overcharge", 0.1)
			_play("shot", "electric_hum", -9.0, 1.12, "mirror_overcharge_hum", 0.12)
		"mirror_volley": _play("shot", "mirror_reflect", -8.0, 1.0 + minf(0.25, (event.get("shots", []) as Array).size() * 0.05), "mirror_volley", 0.045)
		"mirror_break": _play("impact", "mirror_break", -2.0, 1.0, "mirror_break", 0.14)
		"electric_circuit":
			_play("stinger", "electric_circuit", -2.0, 1.0, "electric_circuit", 0.13)
			_play("impact", "electric_hum", -8.0, 0.9, "electric_hum", 0.16)
			_play("shot", "electric_crackle", -6.0, 0.92, "electric_crackle", 0.05)
		"auto_upgrade": _play("ui", "auto_upgrade", -4.0, 1.0, "auto_upgrade", 0.12)
		"sequence_guard": _play("stinger", "sequence_guard", -6.0, 1.0, "sequence_guard", 0.12)
		"combo_decay": _play("stinger", "combo", -9.0, 0.72, "combo_decay", 0.1)
		"emergency_shot": _play("shot", "emergency_shot", -3.0, 1.0, "emergency_shot", 0.12)
		"projectile_spectrum":
			_play("shot", "shot_heavy", -3.0, 1.24, "projectile_spectrum", 0.12)
			_play("ui", "score_rise", -5.0, 1.32, "projectile_spectrum_rise", 0.1)
		"high_stakes_unlocked":
			_play("stinger", "heroic_evolution", -1.0, 0.82, "high_stakes", 0.4)
			_play("impact", "danger_siren", -4.0, 0.78, "high_stakes_siren", 0.2)
		"enemy_rule_escalation":
			_play("impact", "armor_break", -4.0, 0.72, "enemy_rule", 0.12)
			_play("stinger", "danger_heartbeat", -9.0, 0.82, "enemy_rule_heartbeat", 0.1)
		"rank_up":
			_play("stinger", "rank_up", -1.0, 0.92 + minf(0.42, int(event.get("index", 0)) * 0.065), "rank_up", 0.18)
			_play("ui", "score_rise", -7.0, 1.32, "rank_rise", 0.1)
		"record_broken":
			_play("stinger", "record_break", -1.0, 1.0, "record_break", 0.5)
			_play("ui", "rank_up", -7.0, 1.3, "record_accent", 0.2)
		"boss_convergence":
			_play("stinger", "boss_convergence", -1.0, 1.0, "boss_convergence", 0.5)
			_play("impact", "danger_siren", -6.0, 0.62, "boss_alarm", 0.5)
		"boss_spawn":
			_play("stinger", "boss_spawn", 0.0, 1.0, "boss_spawn", 0.7)
			_play("impact", "boss_convergence", -6.0, 0.72, "boss_spawn_body", 0.5)
		"boss_segment_break":
			_play("impact", "boss_segment", -2.0, 0.94 + int(event.get("segment", 0)) * 0.035, "boss_segment", 0.07)
		"boss_phase":
			_play("stinger", "boss_phase", -1.0, 1.0 + int(event.get("phase", 2)) * 0.04, "boss_phase", 0.25)
			_play("impact", "armor_break", -5.0, 0.64, "boss_phase_break", 0.15)
		"boss_defeated":
			_play("stinger", "boss_defeated", 0.0, 1.0, "boss_defeated", 0.8)
			_play("ui", "rank_up", -5.0, 1.22, "boss_victory_accent", 0.3)
		"boss_reward": _play("stinger", "boss_reward", -2.0, 1.0, "boss_reward", 0.4)
		"near_breach":
			_play("stinger", "danger_siren", -4.0, 1.18, "near_breach", 0.3)
			_play("impact", "danger_heartbeat", -6.0, 1.25, "near_breach_beat", 0.15)
		"near_breach_kill": _play("impact", "execution", -2.0, 0.82, "near_breach_kill", 0.16)
		"invasion_portal": _play("stinger", "portal_open", -6.0, 0.88, "invasion_portal", 0.08)
		"invasion_duplicate": _play("impact", "incubate", -8.0, 1.22, "invasion_duplicate", 0.06)
		"invasion_revive": _play("impact", "fusion", -8.0, 1.28, "invasion_revive", 0.08)
		"phase_dodge": _play("impact", "shield_break", -12.0, 1.35, "phase_dodge", 0.04)
		"invasion_nemesis":
			_play("stinger", "boss_spawn", 0.0, 0.72, "invasion_nemesis", 0.65)
			_play("impact", "danger_siren", -4.0, 0.62, "invasion_nemesis_body", 0.4)
		"invasion_evolution", "close_evolution": _play("stinger", "heroic_evolution", -2.0, 0.82, "invasion_evolution", 0.24)
		"ghost_construct_hijack": _play("stinger", "portal_open", -1.0, 0.58, "ghost_hijack", 0.4)
		"invasion_success":
			_play("stinger", "boss_defeated", 0.0, 1.18, "invasion_success", 0.8)
			_play("ui", "rank_up", -2.0, 1.35, "invasion_success_accent", 0.3)
		"invasion_failed": _play("stinger", "danger_siren", -2.0, 0.58, "invasion_failed", 0.8)

func _play_shot(event: Dictionary) -> void:
	if float(cooldowns.get("shot_event", 0.0)) > 0.0:
		return
	var bullets := maxi(1, int(event.get("bullets", 1)))
	var intensity := clampf(log(1.0 + bullets) / log(10.0), 0.0, 4.0)
	var stream_id := "shot_light"
	if bool(event.get("railgun", false)):
		stream_id = "shot_railgun"
	elif bool(event.get("explosive", false)):
		stream_id = "shot_explosive"
	elif int(event.get("projectiles", 1)) >= 3 or float(event.get("attack_rate", 0.0)) >= 8.0:
		stream_id = "shot_heavy"
	_play("shot", stream_id, clampf(-12.0 + intensity * 1.8, -12.0, -4.0), clampf(0.92 + intensity * 0.055, 0.9, 1.28), "shot_base", 0.0)
	_play("impact", "impact", -17.0 + minf(3.0, intensity), 0.96 + minf(0.18, intensity * 0.035), "life_impact", 0.055)
	if bool(event.get("critical", false)):
		_play("shot", "critical", -9.0 if not bool(event.get("jackpot", false)) else -4.0, 1.18 if bool(event.get("jackpot", false)) else 1.0, "critical", 0.035)
	var chain_count := (event.get("chain_targets", []) as Array).size()
	if chain_count > 0:
		_play("shot", "electric_crackle", -13.0 + minf(6.0, chain_count * 1.2), 0.98 + minf(0.22, chain_count * 0.025), "shot_electric", 0.055)
	if chain_count >= 3:
		_play("impact", "electric_hum", -13.0, 1.0, "shot_electric_hum", 0.16)
	if not (event.get("return_targets", []) as Array).is_empty():
		_play("shot", "return_volley", -7.0, 1.0, "return_volley", 0.08)
	if not (event.get("portal_shots", []) as Array).is_empty():
		_play("shot", "portal_shot", -11.0, 1.08, "shot_portal", 0.055)
	if not (event.get("mirror_shots", []) as Array).is_empty():
		_play("shot", "mirror_reflect", -10.0, 1.0, "shot_mirror", 0.045)
	play_count += 1
	cooldowns.shot_event = clampf(0.115 - intensity * 0.015, 0.045, 0.115)

func _play_draft(event: Dictionary) -> void:
	var highest := "common"
	for card in event.get("offers", []):
		var rarity := str(card.get("rarity", "common"))
		if rarity == "apex":
			highest = "heroic"
			break
		if rarity == "heroic":
			highest = "heroic"
			break
		if rarity == "legendary":
			highest = "legendary"
			break
		if rarity == "rare":
			highest = "rare"
	_play("ui", "card_" + highest, -5.0, 1.0, "draft", 0.15)
	if highest == "legendary":
		_play_voice("legendary")

func _play(pool_name: String, stream_id: String, volume_db: float, pitch: float, cooldown_key: String, minimum_interval: float) -> void:
	if float(cooldowns.get(cooldown_key, 0.0)) > 0.0 or not streams.has(stream_id):
		return
	var pool: Array = pools.get(pool_name, [])
	if pool.is_empty():
		return
	var selected: AudioStreamPlayer = pool[0]
	for player in pool:
		if not player.playing:
			selected = player
			break
	selected.stop()
	selected.stream = streams[stream_id]
	selected.volume_db = volume_db
	selected.pitch_scale = pitch
	if DisplayServer.get_name() != "headless":
		selected.play()
	layer_play_count += 1
	cooldowns[cooldown_key] = minimum_interval

func _play_voice(callout: String) -> void:
	if voice_player == null or voice_player.playing or float(cooldowns.get("voice", 0.0)) > 0.0:
		return
	var path := "res://assets/audio/voice/%s.wav" % callout
	var stream = load(path)
	if stream == null:
		return
	voice_player.stream = stream
	voice_player.volume_db = -4.0
	voice_player.pitch_scale = 0.92
	if DisplayServer.get_name() != "headless":
		voice_player.play()
	cooldowns.voice = 1.8

func _create_pool(pool_name: String, size: int) -> void:
	var pool: Array[AudioStreamPlayer] = []
	for _index in size:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		pool.append(player)
	pools[pool_name] = pool

func _create_music_players() -> void:
	var music_streams := AudioFactory.build_music_layers()
	for layer_name in music_streams:
		var player := AudioStreamPlayer.new()
		player.stream = music_streams[layer_name]
		player.bus = "Master"
		player.volume_db = -60.0
		add_child(player)
		music_players[layer_name] = player
		if DisplayServer.get_name() != "headless":
			player.play()
