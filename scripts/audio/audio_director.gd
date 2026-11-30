extends Node

const ReviewPolicy = preload("res://scripts/review_policy.gd")
const APPROVED_SFX := {
	"audio_armor": "res://assets/audio/sfx/explosion_crunch_1.ogg",
	"audio_execution": "res://assets/audio/sfx/explosion_crunch_2.ogg",
}
const POOL_SIZES := {"impact": 8, "stinger": 6, "ui": 4}

var review_policy
var streams: Dictionary = {}
var pools: Dictionary = {}
var cooldowns: Dictionary = {}
var queued_notes: Array[Dictionary] = []
var play_count := 0
var layer_play_count := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	review_policy = ReviewPolicy.new()
	for review_id in APPROVED_SFX:
		var path := str(APPROVED_SFX[review_id])
		if ResourceLoader.exists(path):
			streams[review_id] = load(path)
	for pool_name in POOL_SIZES:
		_create_pool(str(pool_name), int(POOL_SIZES[pool_name]))

func _process(delta: float) -> void:
	for key in cooldowns.keys():
		cooldowns[key] = maxf(0.0, float(cooldowns[key]) - delta)
	for note in queued_notes:
		note.delay = float(note.delay) - delta
	var ready := queued_notes.filter(func(note: Dictionary) -> bool: return float(note.delay) <= 0.0)
	queued_notes = queued_notes.filter(func(note: Dictionary) -> bool: return float(note.delay) > 0.0)
	for note in ready:
		_play_approved(str(note.review_id), str(note.pool), float(note.volume), float(note.pitch), str(note.key), 0.0)

func update_from_model(_model, _battle_speed: float = 1.0) -> void:
	# A trilha procedural e vozes antigas foram retiradas. Fontes pendentes tocam
	# para avaliacao; uma rejeicao explicita as remove do gameplay.
	pass

func play_event(event: Dictionary) -> void:
	var event_type := str(event.get("type", ""))
	var variant_id := str(event.get("audio_variant", _variant_for_event(event_type)))
	if review_policy != null and not variant_id.is_empty() and review_policy.is_rejected(variant_id):
		return
	match event_type:
		"shot":
			var bullets := maxi(1, int(event.get("bullets", 1)))
			var intensity := clampf(log(1.0 + bullets) / log(12.0), 0.0, 1.0)
			_play_approved("audio_armor", "impact", lerpf(-19.0, -12.0, intensity), 1.62 + intensity * 0.34, "weapon_shot", 0.055)
			if bool(event.get("critical", false)) or bool(event.get("jackpot", false)):
				_play_approved("audio_execution", "stinger", -13.0, 1.38, "critical_shot", 0.09)
		"kill":
			if bool(event.get("elite", false)):
				_play_approved("audio_execution", "impact", -9.0, 1.16, "elite_kill", 0.07)
			else:
				_play_approved("audio_armor", "impact", -16.0, 1.28 + float(play_count % 3) * 0.08, "enemy_hit", 0.045)
		"shield_break":
			_play_approved("audio_armor", "impact", -8.0, 1.46, "shield_break", 0.08)
		"armor_break":
			_play_approved("audio_armor", "impact", -5.0, 0.92, "armor_break", 0.07)
		"execution", "near_breach_kill":
			_play_approved("audio_execution", "impact", -4.0, 0.94, "execution", 0.08)
		"level", "draft", "card_evolution", "power_online":
			_play_approved("audio_armor", "ui", -13.0, 1.52, "reward_open", 0.10)
		"overdrive", "jackpot_ready", "high_stakes_unlocked":
			_play_approved("audio_execution", "stinger", -5.0, 1.12, "power_ready", 0.16)
			_queue_note("audio_armor", "ui", -11.0, 1.62, 0.08, "power_ready_tail")
		"portal_open", "invasion_portal":
			_play_approved("audio_armor", "stinger", -12.0, 0.72, "portal_open", 0.10)
			_queue_note("audio_execution", "impact", -14.0, 1.36, 0.07, "portal_open_tail")
		"portal_overcharge", "portal_power_echo":
			_play_approved("audio_execution", "stinger", -7.0, 0.78, "portal_charge", 0.12)
		"portal_volley":
			_play_approved("audio_armor", "impact", -14.0, 1.72, "portal_volley", 0.055)
		"mirror_open":
			_play_approved("audio_armor", "ui", -15.0, 1.48, "mirror_open", 0.10)
		"mirror_overcharge":
			_play_approved("audio_armor", "stinger", -8.0, 1.32, "mirror_charge", 0.10)
			_queue_note("audio_execution", "stinger", -12.0, 1.55, 0.075, "mirror_charge_tail")
		"mirror_volley":
			var mirror_count := (event.get("shots", []) as Array).size()
			_play_approved("audio_armor", "impact", -15.0, 1.42 + minf(0.20, mirror_count * 0.025), "mirror_ping", 0.045)
		"mirror_break":
			_play_approved("audio_execution", "impact", -5.0, 1.10, "mirror_break", 0.12)
		"combo_tier":
			var multiplier := maxf(2.0, float(event.get("multiplier", 2.0)))
			var pitch := clampf(1.0 + log(multiplier) / log(2.0) * 0.065, 1.0, 1.55)
			_queue_casino_rise(pitch, mini(5, 2 + int(log(multiplier) / log(2.0))))
		"rank_up", "score_overflow", "theme_shift":
			var stage := int(event.get("index", event.get("stage", 1)))
			_queue_casino_rise(1.08 + minf(0.24, stage * 0.035), 4)
		"record_broken", "boss_defeated", "invasion_success":
			_queue_celebration(1.0)
		"heroic_evolution", "boss_reward":
			_queue_celebration(0.86)
		"orbital_strike", "plasma_beam", "massacre", "boss_phase", "boss_segment_break":
			_play_approved("audio_execution", "stinger", -6.0, 0.78 + float(play_count % 3) * 0.07, "major_impact", 0.12)
		"temporal_reversal":
			_play_approved("audio_armor", "stinger", -9.0, 0.58, "temporal", 0.14)
			_queue_note("audio_armor", "ui", -14.0, 1.72, 0.09, "temporal_tail")
		"electric_circuit", "chain_reaction", "fusion":
			_play_approved("audio_armor", "impact", -10.0, 1.22 + float(play_count % 4) * 0.055, "energy_impact", 0.07)
		"card", "auto_upgrade", "sequence_guard":
			_play_approved("audio_armor", "ui", -18.0, 1.58, "ui_confirm", 0.08)
		"stage_break", "incubate", "emergency_shot", "projectile_spectrum":
			_play_approved("audio_armor", "impact", -12.0, 1.18, "secondary_impact", 0.07)
		"boss_convergence", "boss_spawn", "invasion_nemesis":
			_play_approved("audio_execution", "stinger", -3.0, 0.62, "boss_arrival", 0.28)
			_queue_note("audio_armor", "impact", -8.0, 0.76, 0.12, "boss_arrival_tail")
		"near_breach":
			_play_approved("audio_execution", "stinger", -8.0, 1.28, "danger", 0.24)
		"invasion_duplicate", "invasion_revive", "phase_dodge", "ghost_construct_hijack":
			_play_approved("audio_armor", "impact", -13.0, 1.36, "invasion_action", 0.07)
		"invasion_evolution", "close_evolution":
			_queue_casino_rise(1.05, 3)
		"invasion_failed":
			_play_approved("audio_execution", "stinger", -7.0, 0.58, "failure", 0.35)
		_:
			_play_approved("audio_armor", "ui", -21.0, 1.42, "generic_event", 0.10)
	play_count += 1

func _variant_for_event(event_type: String) -> String:
	match event_type:
		"shot", "emergency_shot", "projectile_spectrum": return "audio_variant_shot"
		"kill", "stage_break", "incubate", "fusion": return "audio_variant_kill"
		"shield_break", "phase_dodge": return "audio_variant_shield"
		"armor_break": return "audio_armor"
		"execution", "near_breach_kill": return "audio_execution"
		"portal_open", "portal_overcharge", "portal_volley", "portal_power_echo", "invasion_portal": return "audio_variant_portal"
		"mirror_open", "mirror_overcharge", "mirror_volley", "mirror_break", "ghost_construct_hijack": return "audio_variant_mirror"
		"combo_tier", "rank_up", "score_overflow", "theme_shift", "record_broken", "heroic_evolution", "invasion_evolution", "close_evolution": return "audio_variant_combo"
		"orbital_strike", "plasma_beam", "massacre", "electric_circuit", "chain_reaction": return "audio_variant_orbital"
		"temporal_reversal": return "audio_variant_temporal"
		"boss_convergence", "boss_spawn", "boss_phase", "boss_segment_break", "boss_defeated", "boss_reward", "invasion_nemesis", "invasion_success", "invasion_failed", "near_breach": return "audio_variant_boss"
		_: return "audio_variant_ui"

func _queue_casino_rise(base_pitch: float, steps: int) -> void:
	for index in steps:
		_queue_note("audio_armor", "ui", -15.0 + index * 0.8, base_pitch + index * 0.085, index * 0.07, "rise_%d" % index)
	_queue_note("audio_execution", "stinger", -9.0, base_pitch + steps * 0.06, steps * 0.07, "rise_finish")

func _queue_celebration(pitch: float) -> void:
	for index in 5:
		var review_id := "audio_execution" if index in [0, 4] else "audio_armor"
		var volume := -5.0 if index == 4 else -9.0 - index
		_queue_note(review_id, "stinger", volume, pitch + index * 0.105, index * 0.095, "celebration_%d" % index)

func _queue_note(review_id: String, pool: String, volume: float, pitch: float, delay: float, key: String) -> void:
	# Itens pendentes precisam tocar para que possam ser avaliados. Somente uma
	# rejeicao explicita remove a fonte do jogo.
	if review_policy == null or not review_policy.is_allowed(review_id):
		return
	queued_notes.append({"review_id": review_id, "pool": pool, "volume": volume, "pitch": pitch, "delay": delay, "key": key})

func _play_approved(review_id: String, pool_name: String, volume_db: float, pitch: float, cooldown_key: String, minimum_interval: float) -> void:
	if review_policy == null or not review_policy.is_allowed(review_id):
		return
	if float(cooldowns.get(cooldown_key, 0.0)) > 0.0 or not streams.has(review_id):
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
	selected.stream = streams[review_id]
	selected.volume_db = volume_db
	selected.pitch_scale = pitch
	if DisplayServer.get_name() != "headless":
		selected.play()
	layer_play_count += 1
	cooldowns[cooldown_key] = minimum_interval

func _create_pool(pool_name: String, size: int) -> void:
	var pool: Array[AudioStreamPlayer] = []
	for _index in size:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		pool.append(player)
	pools[pool_name] = pool
