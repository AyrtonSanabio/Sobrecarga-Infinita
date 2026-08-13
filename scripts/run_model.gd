extends RefCounted

const CORRIDOR_LENGTH := 1000.0
const DIFFICULTY_SECONDS := 20.0
const FIRST_CARD_SCORE := 40
const CARD_GAP_BASE := 115
const MAX_WEAPON_RANGE := 900.0
const OVERDRIVE_THRESHOLD := 18.0
const DRAFT_INTERVAL_FIRST := 8.0
const DRAFT_INTERVAL_NORMAL := 8.0
const DRAFT_INTERVAL_LATE := 18.0
const HEROIC_DRAFT_INTERVAL := 45.0
const HEROIC_EVOLUTION_KILLS := 250
const HEROIC_LIMIT := 3
const MAX_ACTIVE_ENEMIES := 180
const MAX_PORTAL_CONSTRUCTS := 24
const MAX_MIRROR_CONSTRUCTS := 12
const HIGH_STAKES_SCORE := 1_000_000_000.0
const HIGH_STAKES_MULTIPLIER := 64.0
const MAX_SCORE := 999_999_999_999_999_999.0
const BOSS_FIRST_SCORE := 1.0e12
const BOSS_SCORE_GROWTH := 1.0e6
const BOSS_CONVERGENCE_TIME := 1.35
const BOSS_MIN_TRAVEL := 180.0
const BOSS_MAX_TRAVEL := 260.0
const OFFENSE_HEAT_HALF_LIFE := 4.0
const SAFE_FLOAT_LIMIT := 1.0e280
const SCORE_RANKS := [
	{"id": "legendary", "name": "LENDARIO", "threshold": 1.0e6, "color": "#FFB547"},
	{"id": "heroic", "name": "HEROICO", "threshold": 1.0e9, "color": "#E8FFFF"},
	{"id": "solar", "name": "NIVEL SOLAR", "threshold": 1.0e12, "color": "#FFF27A"},
	{"id": "galactic", "name": "GALACTICO", "threshold": 1.0e18, "color": "#70D7FF"},
	{"id": "singularity", "name": "SINGULARIDADE", "threshold": 1.0e30, "color": "#FF6EB4"},
	{"id": "impossible", "name": "IMPOSSIVEL", "threshold": 1.0e60, "color": "#FF674D"},
	{"id": "transfinite", "name": "TRANSFINITO", "threshold": 1.0e100, "color": "#FFFFFF"},
]
const SCORE_MAGNITUDE_THRESHOLDS := [1_000_000.0, 1_000_000_000.0, 1_000_000_000_000.0, 1_000_000_000_000_000.0, 1_000_000_000_000_000_000.0]
const SCORE_SUFFIXES := ["K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
const SCORE_THEME_THRESHOLDS := [0, 100_000, 10_000_000, 1_000_000_000, 100_000_000_000]

const BASE_STATS := {
	"damage": 18.0,
	"attack_rate": 2.6,
	"weapon_range": 540.0,
	"projectiles": 1.0,
	"pierce": 0.0,
	"area_radius": 0.0,
	"area_ratio": 0.0,
	"ricochet": 0.0,
	"ricochet_ratio": 0.55,
	"chain": 0.0,
	"chain_ratio": 0.42,
	"crit_chance": 0.05,
	"crit_multiplier": 1.75,
	"execute_threshold": 0.0,
	"score_gain": 1.0,
	"combo_timeout": 2.0,
	"combo_score_mult": 1.0,
	"overkill_ratio": 0.0,
	"death_explosion_ratio": 0.0,
	"execution_explosion_ratio": 0.0,
	"overdrive_charge_per_kill": 1.0,
	"overdrive_duration": 4.0,
	"overdrive_attack_multiplier": 1.4,
	"overdrive_projectile_bonus": 1.0,
	"overkill_bank_ratio": 0.35,
	"jackpot_threshold": 3.0,
	"echo_volley_every": 0.0,
	"plasma_enabled": 0.0,
	"plasma_cooldown": 14.0,
	"plasma_damage_multiplier": 5.0,
	"orbital_enabled": 0.0,
	"orbital_cooldown": 12.0,
	"orbital_damage_multiplier": 8.0,
	"orbital_radius": 135.0,
	"temporal_enabled": 0.0,
	"temporal_cooldown": 20.0,
	"temporal_rewind": 120.0,
	"return_enabled": 0.0,
	"return_damage_ratio": 0.0,
	"return_retrigger": 0.0,
	"portal_periodic_enabled": 0.0,
	"portal_periodic_cooldown": 12.0,
	"portal_kill_threshold": 0.0,
	"portal_kill_burst": 0.0,
	"portal_combo_enabled": 0.0,
	"portal_duration": 8.0,
	"portal_damage_ratio": 0.32,
	"portal_max_count": 24.0,
	"portal_global_copy": 0.0,
	"portal_permanent": 0.0,
	"mirror_enabled": 0.0,
	"mirror_spawn_cooldown": 10.0,
	"mirror_duration": 9.0,
	"mirror_max_count": 12.0,
	"mirror_damage_ratio": 0.18,
	"mirror_growth": 0.0,
	"mirror_breakable": 0.0,
	"mirror_break_threshold": 18.0,
	"mirror_release_ratio": 0.5,
	"mirror_permanent": 0.0,
	"mirror_retrigger": 0.0,
	"electric_visual_layers": 1.0,
	"electric_circuit_enabled": 0.0,
	"electric_circuit_ratio": 0.0,
	"combo_interest_per_tier": 0.0,
	"overkill_interest_per_tier": 0.0,
	"living_enemy_score_bonus": 0.0,
	"living_enemy_power_charge": 0.0,
	"card_gap_multiplier": 1.0,
	"elite_upgrade_interval": 0.0,
	"combo_upgrade_interval": 0.0,
	"sequence_guard_enabled": 0.0,
	"sequence_guard_cooldown": 24.0,
	"combo_decay_enabled": 0.0,
	"emergency_shot_enabled": 0.0,
	"emergency_shot_damage_multiplier": 4.0,
	"emergency_shot_cooldown": 7.0,
	"risk_spawn_multiplier": 1.0,
	"risk_elite_bonus": 0.0,
	"enemy_hp_multiplier": 1.0,
	"enemy_speed_multiplier": 1.0,
	"enemy_defense_multiplier": 1.0,
	"enemy_shield_ratio": 0.0,
}

var catalog
var enemy_data: Dictionary = {}
var rng := RandomNumberGenerator.new()
var state := "draft"
var stats: Dictionary = {}
var levels: Dictionary = {}
var card_evolutions: Dictionary = {}
var offers: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var events: Array[Dictionary] = []
var portals: Array[Dictionary] = []
var mirrors: Array[Dictionary] = []

var elapsed := 0.0
var current_level := 1
var score := 0.0
var next_card_score := float(FIRST_CARD_SCORE)
var earned_cards := 0
var cards_chosen := 0
var kills := 0
var elite_kills := 0
var total_damage := 0.0
var combo_count := 0
var max_combo := 0
var combo_remaining := 0.0
var spawn_timer := 0.0
var elite_drought := 0.0
var attack_charge := 0.0
var next_enemy_id := 1
var shot_serial := 0
var last_card_id := ""
var defeat_enemy_name := ""
var pending_death_explosions: Array[Dictionary] = []
var pending_card_choices := 0
var combat_since_draft := 0.0
var score_theme_stage := 0
var score_magnitude_stage := 0
var overdrive_charge := 0.0
var overdrive_active_remaining := 0.0
var overkill_bank := 0.0
var jackpot_streak := 0
var jackpot_ready := false
var plasma_timer := 0.0
var orbital_timer := 0.0
var temporal_timer := 0.0
var portal_timer := 0.0
var portal_kill_charge := 0
var next_portal_id := 1
var mirror_timer := 0.0
var next_mirror_id := 1
var sequence_guard_timer := 0.0
var emergency_shot_timer := 0.0
var elite_upgrade_progress := 0
var next_combo_upgrade := 0
var automatic_upgrades := 0
var draft_kind := "normal"
var heroic_cards_chosen: Array[String] = []
var heroic_evolved: Dictionary = {}
var heroic_kill_baselines: Dictionary = {}
var heroic_draft_cooldown := 0.0
var high_stakes_unlocked := false
var score_rank_index := -1
var previous_best_score := 0.0
var record_broken := false
var next_boss_score := BOSS_FIRST_SCORE
var boss_pending := false
var boss_convergence_remaining := 0.0
var boss_active := false
var boss_count := 0
var bosses_defeated := 0
var boss_multiplier_bonus := 1.0
var active_boss_id := 0
var active_boss_name := ""
var active_boss_kind := ""
var damage_recent_heat := 0.0
var offense_recent_heat := 0.0
var offense_peak_volley := 0.0
var active_boss_spawn_x := 0.0
var active_boss_target_travel := 0.0
var active_boss_estimated_dps := 0.0
var last_boss_travel := 0.0
var boss_travel_total := 0.0
var boss_min_travel := INF

func _init(catalog_value = null, seed_value: int = 1) -> void:
	catalog = catalog_value
	_load_enemy_data()
	reset(seed_value)

func reset(seed_value: int = 1) -> void:
	rng.seed = seed_value
	state = "draft"
	stats = BASE_STATS.duplicate(true)
	levels.clear()
	card_evolutions.clear()
	offers.clear()
	enemies.clear()
	events.clear()
	portals.clear()
	mirrors.clear()
	elapsed = 0.0
	current_level = 1
	score = 0.0
	next_card_score = float(FIRST_CARD_SCORE)
	earned_cards = 0
	cards_chosen = 0
	kills = 0
	elite_kills = 0
	total_damage = 0.0
	combo_count = 0
	max_combo = 0
	combo_remaining = 0.0
	spawn_timer = 0.0
	elite_drought = 0.0
	attack_charge = 0.0
	next_enemy_id = 1
	shot_serial = 0
	last_card_id = ""
	defeat_enemy_name = ""
	pending_death_explosions.clear()
	pending_card_choices = 0
	combat_since_draft = 0.0
	score_theme_stage = 0
	score_magnitude_stage = 0
	overdrive_charge = 0.0
	overdrive_active_remaining = 0.0
	overkill_bank = 0.0
	jackpot_streak = 0
	jackpot_ready = false
	plasma_timer = 0.0
	orbital_timer = 0.0
	temporal_timer = 0.0
	portal_timer = 0.0
	portal_kill_charge = 0
	next_portal_id = 1
	mirror_timer = 0.0
	next_mirror_id = 1
	sequence_guard_timer = 0.0
	emergency_shot_timer = 0.0
	elite_upgrade_progress = 0
	next_combo_upgrade = 0
	automatic_upgrades = 0
	draft_kind = "normal"
	heroic_cards_chosen.clear()
	heroic_evolved.clear()
	heroic_kill_baselines.clear()
	heroic_draft_cooldown = 0.0
	high_stakes_unlocked = false
	score_rank_index = -1
	record_broken = false
	next_boss_score = BOSS_FIRST_SCORE
	boss_pending = false
	boss_convergence_remaining = 0.0
	boss_active = false
	boss_count = 0
	bosses_defeated = 0
	boss_multiplier_bonus = 1.0
	active_boss_id = 0
	active_boss_name = ""
	active_boss_kind = ""
	damage_recent_heat = 0.0
	offense_recent_heat = 0.0
	offense_peak_volley = 0.0
	active_boss_spawn_x = 0.0
	active_boss_target_travel = 0.0
	active_boss_estimated_dps = 0.0
	last_boss_travel = 0.0
	boss_travel_total = 0.0
	boss_min_travel = INF
	_open_draft(true)

func step(delta: float) -> void:
	if state != "combat" or delta <= 0.0:
		return
	elapsed += delta
	elite_drought += delta
	combat_since_draft += delta
	heroic_draft_cooldown = maxf(0.0, heroic_draft_cooldown - delta)
	damage_recent_heat *= pow(0.5, delta / 4.0)
	offense_recent_heat *= pow(0.5, delta / OFFENSE_HEAT_HALF_LIFE)
	offense_peak_volley *= pow(0.5, delta / 2.0)
	_step_player_systems(delta)
	_step_combo(delta)
	_step_difficulty()
	_step_boss_system(delta)
	_step_spawning(delta)
	_step_attack(delta)
	_cleanup_dead()
	_step_enemies(delta)
	if state == "combat":
		_check_heroic_draft()
		if state == "combat":
			_check_score_milestone()

func select_offer(index: int) -> bool:
	if state != "draft" or index < 0 or index >= offers.size():
		return false
	var card: Dictionary = offers[index]
	var selected_draft_kind := draft_kind
	_apply_card(card)
	last_card_id = str(card.id)
	cards_chosen += 1
	if selected_draft_kind == "heroic":
		heroic_cards_chosen.append(str(card.id))
		heroic_kill_baselines[str(card.id)] = kills
		heroic_draft_cooldown = HEROIC_DRAFT_INTERVAL
	state = "combat"
	draft_kind = "normal"
	events.append({"type": "card", "card": card.duplicate(true), "level": int(levels[card.id]), "draft_kind": selected_draft_kind})
	return true

func drain_events() -> Array[Dictionary]:
	var drained := events.duplicate(true)
	events.clear()
	return drained

func get_progress_to_card() -> float:
	var previous_score := next_card_score - _card_gap(maxi(0, earned_cards)) if earned_cards > 0 else 0.0
	var span := maxf(1.0, next_card_score - previous_score)
	return clampf((score - previous_score) / span, 0.0, 1.0)

func get_current_multiplier() -> float:
	var tier := get_combo_tier()
	if tier <= 0:
		return boss_multiplier_bonus
	var interest := 1.0 + tier * float(stats.combo_interest_per_tier)
	return maxf(1.0, pow(2.0, tier) * float(stats.combo_score_mult) * interest * boss_multiplier_bonus)

func get_combo_tier() -> int:
	if combo_count < 10:
		return 0
	return maxi(0, floori(log(1.0 + combo_count / 10.0) / log(1.75)))

func get_visual_tier() -> int:
	var highest := 0
	for level in levels.values():
		highest = maxi(highest, int(level))
	if highest >= 50: return 4
	if highest >= 20: return 3
	if highest >= 10: return 2
	if highest >= 5: return 1
	return 0

func get_attack_boundary() -> float:
	return CORRIDOR_LENGTH - clampf(float(stats.weapon_range), 1.0, MAX_WEAPON_RANGE)

func get_effective_attack_rate() -> float:
	var multiplier := float(stats.overdrive_attack_multiplier) if overdrive_active_remaining > 0.0 else 1.0
	return float(stats.attack_rate) * multiplier

func get_effective_projectiles() -> int:
	var bonus := float(stats.overdrive_projectile_bonus) if overdrive_active_remaining > 0.0 else 0.0
	return maxi(1, roundi(float(stats.projectiles) + bonus))

func get_overdrive_progress() -> float:
	return 1.0 if overdrive_active_remaining > 0.0 else clampf(overdrive_charge / OVERDRIVE_THRESHOLD, 0.0, 1.0)

func get_danger_ratio() -> float:
	var front := _front_enemy()
	return 0.0 if front.is_empty() else clampf(float(front.x) / CORRIDOR_LENGTH, 0.0, 1.0)

func get_card_queue_size() -> int:
	return pending_card_choices

func get_heroic_count() -> int:
	return heroic_cards_chosen.size()

func set_personal_best(value: float) -> void:
	previous_best_score = maxf(0.0, value) if is_finite(value) else 0.0

func export_ghost_snapshot(ghost_name: String = "FANTASMA DA SUA RUN", source: String = "player") -> Dictionary:
	var construct_summary := get_construct_summary()
	return {
		"version": 1,
		"name": ghost_name,
		"source": source,
		"seed": int(rng.seed),
		"score": minf(SAFE_FLOAT_LIMIT, maxf(0.0, score)),
		"elapsed": elapsed,
		"rank": get_score_rank(),
		"offense": get_offense_estimate(12),
		"cards_chosen": cards_chosen,
		"kills": kills,
		"max_combo": max_combo,
		"bosses_defeated": bosses_defeated,
		"levels": levels.duplicate(true),
		"stats": stats.duplicate(true),
		"constructs": construct_summary.duplicate(true),
		"saved_unix": Time.get_unix_time_from_system(),
	}

func get_score_rank() -> Dictionary:
	if score_rank_index < 0 or score_rank_index >= SCORE_RANKS.size():
		return {"id": "recruit", "name": "RECRUTA", "threshold": 0.0, "color": "#81A6A8"}
	return (SCORE_RANKS[score_rank_index] as Dictionary).duplicate(true)

func get_boss_summary() -> Dictionary:
	if not boss_active or active_boss_id <= 0:
		return {}
	var durability := 0.0
	var maximum := 0.0
	var parts := 0
	var phase := 1
	var travel := 0.0
	for enemy in enemies:
		if bool(enemy.get("dead", false)) or int(enemy.get("boss_id", 0)) != active_boss_id:
			continue
		durability += _enemy_durability(enemy)
		maximum += float(enemy.max_hp) + float(enemy.get("max_shield", 0.0)) + float(enemy.get("armor_plate_max", 0.0)) * int(enemy.get("max_armor_plates", 0))
		parts += 1
		if bool(enemy.get("boss_core", false)):
			phase = int(enemy.get("stage", 0)) + 1
			travel = maxf(0.0, float(enemy.x) - float(enemy.get("boss_origin_x", active_boss_spawn_x)))
	return {"id": active_boss_id, "name": active_boss_name, "kind": active_boss_kind, "durability": durability, "maximum": maximum, "parts": parts, "phase": phase, "travel": travel, "target_travel": active_boss_target_travel, "estimated_dps": active_boss_estimated_dps}

func get_offense_estimate(part_count: int = 6) -> float:
	var targets := maxi(1, part_count)
	var expected_critical := 1.0 + float(stats.crit_chance) * (float(stats.crit_multiplier) - 1.0)
	var raw_volley := _safe_product([float(stats.damage), float(get_effective_projectiles()), expected_critical])
	var direct_dps := _safe_product([raw_volley, get_effective_attack_rate(), _offense_spread_factor(targets)])
	var global_dps := 0.0
	if float(stats.plasma_enabled) > 0.0:
		var plasma_hit := _safe_product([float(stats.damage), float(get_effective_projectiles()), float(stats.plasma_damage_multiplier), 1.0 + sqrt(get_effective_attack_rate()) * 0.16])
		global_dps += _safe_product([plasma_hit, float(targets), 1.0 / maxf(0.25, float(stats.plasma_cooldown))])
	if float(stats.orbital_enabled) > 0.0:
		var orbital_hit := _safe_product([float(stats.damage), float(get_effective_projectiles()), float(stats.orbital_damage_multiplier)])
		global_dps += _safe_product([orbital_hit, float(mini(targets, 5)), 1.0 / maxf(0.25, float(stats.orbital_cooldown))])
	return minf(SAFE_FLOAT_LIMIT, direct_dps + global_dps)

func _offense_spread_factor(part_count: int) -> float:
	var targets := maxi(1, part_count)
	var factor := 1.0
	if float(stats.area_radius) > 0.0 and float(stats.area_ratio) > 0.0:
		factor += float(stats.area_ratio) * targets
	factor += _falloff_sum(mini(targets, maxi(0, roundi(float(stats.pierce)))), 0.72)
	factor += _falloff_sum(mini(targets, maxi(0, roundi(float(stats.ricochet)))), float(stats.ricochet_ratio))
	var chain_count := mini(targets, maxi(0, roundi(float(stats.chain))))
	factor += _falloff_sum(chain_count, float(stats.chain_ratio))
	if float(stats.return_enabled) > 0.0:
		var return_count := targets if float(stats.return_retrigger) > 0.0 else mini(targets, maxi(1, roundi(float(stats.pierce)) + 1))
		factor += float(stats.return_damage_ratio) * _falloff_sum(return_count, 0.88, true)
	var constructs := get_construct_summary()
	factor += float(constructs.portal_charge) * float(stats.portal_damage_ratio)
	factor += float(constructs.mirror_charge) * float(stats.mirror_damage_ratio) * maxf(1.0, float(stats.mirror_growth))
	if float(stats.electric_circuit_enabled) > 0.0 and chain_count >= 2:
		factor += float(stats.electric_circuit_ratio) * (chain_count + 1)
	return clampf(factor, 1.0, 1.0e12)

func _falloff_sum(count: int, falloff: float, include_first: bool = false) -> float:
	var result := 0.0
	var safe_falloff := clampf(falloff, 0.0, 0.99)
	for index in maxi(0, count):
		result += pow(safe_falloff, index if include_first else index + 1)
	return result

func _safe_product(values: Array) -> float:
	var result := 1.0
	for raw_value in values:
		var value := maxf(0.0, float(raw_value))
		if value <= 0.0:
			return 0.0
		if result >= SAFE_FLOAT_LIMIT / value:
			return SAFE_FLOAT_LIMIT
		result *= value
	return minf(SAFE_FLOAT_LIMIT, result)

func get_construct_summary() -> Dictionary:
	var portal_charge := 0
	for portal in portals:
		portal_charge += maxi(1, int(portal.get("power", 1)))
	var mirror_charge := 0
	for mirror in mirrors:
		mirror_charge += maxi(1, int(mirror.get("power", 1)))
	return {
		"portals": portals.size(),
		"portal_charge": portal_charge,
		"permanent_portals": portals.filter(func(portal: Dictionary) -> bool: return bool(portal.permanent)).size(),
		"mirrors": mirrors.size(),
		"mirror_charge": mirror_charge,
		"permanent_mirrors": mirrors.filter(func(mirror: Dictionary) -> bool: return bool(mirror.permanent)).size(),
	}

func get_reactive_pressure() -> float:
	var construct_charge := 0
	for portal in portals:
		construct_charge += maxi(1, int(portal.get("power", 1)))
	for mirror in mirrors:
		construct_charge += maxi(1, int(mirror.get("power", 1)))
	var card_pressure := pow(1.012, maxi(0, cards_chosen - 5))
	var construct_pressure := pow(1.02, maxi(0, construct_charge - 2))
	return minf(1_000_000_000.0, card_pressure * construct_pressure)

func get_build_summary(limit: int = 6) -> Array[Dictionary]:
	var summary: Array[Dictionary] = []
	for card_id in levels:
		var card: Dictionary = catalog.get_card(str(card_id))
		if card.is_empty():
			continue
		summary.append({"name": str(card.name), "level": int(levels[card_id]), "id": str(card_id)})
	summary.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return int(left.level) > int(right.level))
	return summary.slice(0, mini(limit, summary.size()))

func difficulty_snapshot(level_value: int = current_level) -> Dictionary:
	var level_index := maxi(0, level_value - 1)
	var base: Dictionary = enemy_data.get("base", {})
	var late_pressure := pow(1.145, maxi(0, level_index - 10))
	var endless_pressure := pow(1.25, maxi(0, level_index - 23))
	var upgrade_pressure := pow(1.05, automatic_upgrades)
	var reactive_pressure := get_reactive_pressure()
	return {
		"hp": float(base.get("hp", 38.0)) * pow(1.24, level_index) * late_pressure * endless_pressure * upgrade_pressure * reactive_pressure * float(stats.enemy_hp_multiplier),
		"defense": (float(base.get("defense", 0.0)) + level_index * 0.95 * sqrt(late_pressure * endless_pressure * upgrade_pressure * reactive_pressure)) * float(stats.enemy_defense_multiplier),
		"speed": float(base.get("speed", 72.0)) * minf(1.48, 1.0 + level_index * 0.02) * float(stats.enemy_speed_multiplier),
		"spawn_interval": maxf(0.10, 0.82 * pow(0.945, level_index) / pow(reactive_pressure, 0.08)),
		"elite_chance": minf(0.92, 0.02 + level_index * 0.012 + float(stats.risk_elite_bonus)),
		"reactive_pressure": reactive_pressure,
	}

func points_for_enemy(enemy: Dictionary) -> int:
	var armor_value := float(enemy.get("armor_plate_max", 0.0)) * int(enemy.get("max_armor_plates", 0))
	var value := maxi(5, roundi(float(enemy.max_hp) * 0.22 + float(enemy.get("max_shield", 0.0)) * 0.16 + armor_value * 0.12 + float(enemy.defense) * 1.8))
	value = roundi(value * float(enemy.get("points_multiplier", 1.0)))
	if bool(enemy.get("elite", false)):
		value = roundi(value * float(enemy_data.get("elite", {}).get("points_multiplier", 2.5)))
	return value

func _load_enemy_data() -> void:
	var file := FileAccess.open("res://data/enemies.json", FileAccess.READ)
	if file == null:
		enemy_data = {}
		return
	var parsed = JSON.parse_string(file.get_as_text())
	enemy_data = parsed if parsed is Dictionary else {}

func _open_draft(starter: bool = false) -> void:
	state = "draft"
	draft_kind = "normal"
	offers = catalog.draw_high_stakes_offer(levels, rng) if high_stakes_unlocked and not starter else catalog.draw_offer(levels, rng, starter, cards_chosen)
	events.append({"type": "draft", "starter": starter, "kind": draft_kind, "offers": offers.duplicate(true)})

func _apply_card(card: Dictionary) -> void:
	var card_id := str(card.id)
	var plasma_was_enabled := float(stats.plasma_enabled) > 0.0
	var orbital_was_enabled := float(stats.orbital_enabled) > 0.0
	var temporal_was_enabled := float(stats.temporal_enabled) > 0.0
	var portals_were_enabled := _portals_enabled()
	var mirrors_were_enabled := float(stats.mirror_enabled) > 0.0
	var permanent_portals_before := float(stats.portal_permanent) > 0.0
	var permanent_mirrors_before := float(stats.mirror_permanent) > 0.0
	var combo_upgrade_before := float(stats.combo_upgrade_interval)
	var projectiles_before := get_effective_projectiles()
	var enemy_rules_before := stats.duplicate(true)
	levels[card_id] = int(levels.get(card_id, 0)) + 1
	var card_level := int(levels[card_id])
	_apply_effects(card.get("effects", []))
	_clamp_stats()
	_apply_enemy_rule_changes(enemy_rules_before)
	if not plasma_was_enabled and float(stats.plasma_enabled) > 0.0:
		plasma_timer = 0.35
		events.append({"type": "power_online", "power": "plasma"})
	if not orbital_was_enabled and float(stats.orbital_enabled) > 0.0:
		orbital_timer = 0.5
		events.append({"type": "power_online", "power": "orbital"})
	if not temporal_was_enabled and float(stats.temporal_enabled) > 0.0:
		temporal_timer = 1.0
		events.append({"type": "power_online", "power": "temporal"})
	if not portals_were_enabled and _portals_enabled():
		portal_timer = 0.35
		_spawn_portal("online")
		events.append({"type": "mechanic_online", "mechanic": "portal"})
	if not mirrors_were_enabled and float(stats.mirror_enabled) > 0.0:
		mirror_timer = 0.5
		_spawn_mirror("online")
		events.append({"type": "mechanic_online", "mechanic": "mirror"})
	if not permanent_portals_before and float(stats.portal_permanent) > 0.0:
		_ensure_permanent_portals(8)
	if not permanent_mirrors_before and float(stats.mirror_permanent) > 0.0:
		_ensure_permanent_mirrors(6)
	if combo_upgrade_before <= 0.0 and float(stats.combo_upgrade_interval) > 0.0:
		next_combo_upgrade = combo_count + maxi(25, roundi(float(stats.combo_upgrade_interval)))
	if str(card.get("rarity", "common")) == "heroic":
		events.append({"type": "heroic_online", "card": card.duplicate(true)})
	if str(card.get("rarity", "common")) != "heroic" and (card_level == 5 or card_level == 10):
		_apply_card_evolution(card, card_level)
	var projectiles_after := get_effective_projectiles()
	if projectiles_after > projectiles_before:
		events.append({"type": "projectile_spectrum", "before": projectiles_before, "after": projectiles_after, "gain": projectiles_after - projectiles_before})

func _apply_effects(effects: Array) -> void:
	for effect in effects:
		var stat := str(effect.get("stat", ""))
		if not stats.has(stat):
			continue
		var value := float(effect.get("value", 0.0))
		match str(effect.get("op", "add")):
			"multiply": stats[stat] = float(stats[stat]) * value
			"set": stats[stat] = value
			_: stats[stat] = float(stats[stat]) + value

func _apply_enemy_rule_changes(previous_stats: Dictionary) -> void:
	var hp_ratio := float(stats.enemy_hp_multiplier) / maxf(0.001, float(previous_stats.enemy_hp_multiplier))
	var speed_ratio := float(stats.enemy_speed_multiplier) / maxf(0.001, float(previous_stats.enemy_speed_multiplier))
	var defense_ratio := float(stats.enemy_defense_multiplier) / maxf(0.001, float(previous_stats.enemy_defense_multiplier))
	var shield_delta := maxf(0.0, float(stats.enemy_shield_ratio) - float(previous_stats.enemy_shield_ratio))
	if is_equal_approx(hp_ratio, 1.0) and is_equal_approx(speed_ratio, 1.0) and is_equal_approx(defense_ratio, 1.0) and shield_delta <= 0.0:
		return
	for enemy in enemies:
		if bool(enemy.get("dead", false)):
			continue
		enemy.max_hp = float(enemy.max_hp) * hp_ratio
		enemy.hp = float(enemy.hp) * hp_ratio
		enemy.defense = float(enemy.defense) * defense_ratio
		enemy.speed = float(enemy.speed) * speed_ratio
		enemy.base_speed = float(enemy.get("base_speed", enemy.speed)) * speed_ratio
		if shield_delta > 0.0:
			var added_shield := float(enemy.max_hp) * shield_delta
			enemy.max_shield = float(enemy.get("max_shield", 0.0)) + added_shield
			enemy.shield = float(enemy.get("shield", 0.0)) + added_shield
	events.append({
		"type": "enemy_rule_escalation",
		"hp_factor": hp_ratio,
		"speed_factor": speed_ratio,
		"defense_factor": defense_ratio,
		"shield_added": shield_delta,
	})

func _clamp_stats() -> void:
	stats.projectiles = maxf(1.0, float(stats.projectiles))
	stats.attack_rate = maxf(0.2, float(stats.attack_rate))
	stats.damage = maxf(0.5, float(stats.damage))
	stats.weapon_range = clampf(float(stats.weapon_range), 1.0, MAX_WEAPON_RANGE)
	stats.crit_chance = clampf(float(stats.crit_chance), 0.0, 1.0)
	stats.execute_threshold = clampf(float(stats.execute_threshold), 0.0, 0.85)
	stats.overkill_ratio = clampf(float(stats.overkill_ratio), 0.0, 1.0)
	stats.card_gap_multiplier = clampf(float(stats.card_gap_multiplier), 0.28, 1.0)
	stats.portal_max_count = clampf(float(stats.portal_max_count), 1.0, MAX_PORTAL_CONSTRUCTS)
	stats.mirror_max_count = clampf(float(stats.mirror_max_count), 1.0, MAX_MIRROR_CONSTRUCTS)
	stats.risk_spawn_multiplier = maxf(1.0, float(stats.risk_spawn_multiplier))
	stats.risk_elite_bonus = maxf(0.0, float(stats.risk_elite_bonus))
	stats.enemy_hp_multiplier = maxf(1.0, float(stats.enemy_hp_multiplier))
	stats.enemy_speed_multiplier = clampf(float(stats.enemy_speed_multiplier), 1.0, 4.0)
	stats.enemy_defense_multiplier = maxf(1.0, float(stats.enemy_defense_multiplier))
	stats.enemy_shield_ratio = maxf(0.0, float(stats.enemy_shield_ratio))

func _apply_card_evolution(card: Dictionary, card_level: int) -> void:
	var card_id := str(card.id)
	var tags: Array = card.get("tags", [])
	var title := "PROTOCOLO EVOLUIDO"
	var description := ""
	if tags.has("area") or tags.has("chain") or tags.has("ricochet"):
		var gain := 0.10 if card_level == 5 else 0.20
		stats.death_explosion_ratio = float(stats.death_explosion_ratio) + gain
		title = "RESSONANCIA DE ANIQUILACAO"
		description = "Abates agora alimentam explosoes em cadeia."
	elif tags.has("score") or tags.has("combo"):
		stats.overdrive_charge_per_kill = float(stats.overdrive_charge_per_kill) + (0.35 if card_level == 5 else 0.65)
		stats.overkill_bank_ratio = float(stats.overkill_bank_ratio) + (0.10 if card_level == 5 else 0.18)
		title = "MOTOR DE SEQUENCIA"
		description = "Combos carregam Sobrecarga e Banco de Excesso mais rapido."
	elif tags.has("damage") or tags.has("critical") or tags.has("execute") or tags.has("overkill"):
		stats.execution_explosion_ratio = float(stats.execution_explosion_ratio) + (0.12 if card_level == 5 else 0.22)
		title = "COLAPSO TERMINAL"
		description = "Execucoes detonam parte da vida maxima do alvo."
	else:
		var interval := 6.0 if card_level == 5 else 4.0
		var current := float(stats.echo_volley_every)
		stats.echo_volley_every = interval if current <= 0.0 else minf(current, interval)
		title = "RAJADA ECO"
		description = "Disparos periodicos repetem toda a potencia da rajada."
	card_evolutions[card_id] = card_level
	events.append({
		"type": "card_evolution",
		"card": card.duplicate(true),
		"level": card_level,
		"title": title,
		"description": description,
	})

func _step_player_systems(delta: float) -> void:
	if overdrive_active_remaining <= 0.0:
		if combo_count <= 0:
			overdrive_charge = maxf(0.0, overdrive_charge - delta * 3.0)
	else:
		overdrive_active_remaining = maxf(0.0, overdrive_active_remaining - delta)
		if overdrive_active_remaining <= 0.0:
			events.append({"type": "overdrive_end"})
	sequence_guard_timer = maxf(0.0, sequence_guard_timer - delta)
	emergency_shot_timer = maxf(0.0, emergency_shot_timer - delta)
	_step_global_powers(delta)
	_step_constructs(delta)
	_step_emergency_shot()

func _step_global_powers(delta: float) -> void:
	var living_charge := 1.0 + enemies.size() * float(stats.living_enemy_power_charge)
	if float(stats.plasma_enabled) > 0.0:
		plasma_timer = maxf(0.0, plasma_timer - delta * living_charge)
		if plasma_timer <= 0.0 and _has_live_enemies():
			_fire_plasma()
			plasma_timer = maxf(3.0, float(stats.plasma_cooldown))
	if float(stats.orbital_enabled) > 0.0:
		orbital_timer = maxf(0.0, orbital_timer - delta * living_charge)
		if orbital_timer <= 0.0 and _has_live_enemies():
			_fire_orbital()
			orbital_timer = maxf(3.0, float(stats.orbital_cooldown))
	if float(stats.temporal_enabled) > 0.0:
		temporal_timer = maxf(0.0, temporal_timer - delta * living_charge)
		if temporal_timer <= 0.0 and _has_live_enemies():
			_fire_temporal_reversal()
			temporal_timer = maxf(5.0, float(stats.temporal_cooldown))

func _portals_enabled() -> bool:
	return float(stats.portal_periodic_enabled) > 0.0 or float(stats.portal_kill_threshold) > 0.0 or float(stats.portal_combo_enabled) > 0.0 or float(stats.portal_permanent) > 0.0

func _step_constructs(delta: float) -> void:
	for portal in portals:
		if not bool(portal.permanent):
			portal.remaining = float(portal.remaining) - delta
	var closed_portals: Array[Dictionary] = portals.filter(func(portal: Dictionary) -> bool: return not bool(portal.permanent) and float(portal.remaining) <= 0.0)
	portals = portals.filter(func(portal: Dictionary) -> bool: return bool(portal.permanent) or float(portal.remaining) > 0.0)
	for portal in closed_portals:
		events.append({"type": "portal_close", "x": float(portal.x), "portal_id": int(portal.id)})
	for mirror in mirrors:
		if not bool(mirror.permanent):
			mirror.remaining = float(mirror.remaining) - delta
	var closed_mirrors: Array[Dictionary] = mirrors.filter(func(mirror: Dictionary) -> bool: return not bool(mirror.permanent) and float(mirror.remaining) <= 0.0)
	mirrors = mirrors.filter(func(mirror: Dictionary) -> bool: return bool(mirror.permanent) or float(mirror.remaining) > 0.0)
	for mirror in closed_mirrors:
		events.append({"type": "mirror_fade", "x": float(mirror.x), "mirror_id": int(mirror.id)})
	if float(stats.portal_periodic_enabled) > 0.0:
		portal_timer = maxf(0.0, portal_timer - delta)
		if portal_timer <= 0.0:
			_spawn_portal("periodic")
			portal_timer = maxf(3.0, float(stats.portal_periodic_cooldown))
	if float(stats.mirror_enabled) > 0.0:
		mirror_timer = maxf(0.0, mirror_timer - delta)
		if mirror_timer <= 0.0:
			_spawn_mirror("periodic")
			mirror_timer = maxf(3.0, float(stats.mirror_spawn_cooldown))

func _spawn_portal(reason: String, permanent_override: bool = false) -> Dictionary:
	var permanent := true
	var heroic := permanent_override or float(stats.portal_permanent) > 0.0
	var maximum := maxi(1, roundi(float(stats.portal_max_count)))
	if portals.size() >= maximum:
		var reinforced: Dictionary = portals[next_portal_id % portals.size()]
		reinforced.power = int(reinforced.get("power", 1)) + 1
		reinforced.heroic = bool(reinforced.get("heroic", false)) or heroic
		next_portal_id += 1
		events.append({"type": "portal_overcharge", "portal": reinforced.duplicate(true), "count": portals.size(), "reason": reason})
		return reinforced
	var slot := _next_construct_slot(portals, MAX_PORTAL_CONSTRUCTS, next_portal_id)
	var column := slot % 12
	var portal := {
		"id": next_portal_id,
		"slot": slot,
		"lane": floori(float(slot) / 12.0),
		"x": 160.0 + column * (720.0 / 11.0),
		"direction": 1 if rng.randf() >= 0.5 else -1,
		"remaining": -1.0 if permanent else float(stats.portal_duration),
		"permanent": permanent,
		"heroic": heroic,
		"power": 1,
		"reason": reason,
	}
	next_portal_id += 1
	portals.append(portal)
	events.append({"type": "portal_open", "portal": portal.duplicate(true), "count": portals.size(), "reason": reason})
	return portal

func _spawn_mirror(reason: String, permanent_override: bool = false) -> Dictionary:
	var permanent := true
	var heroic := permanent_override or float(stats.mirror_permanent) > 0.0
	var maximum := maxi(1, roundi(float(stats.mirror_max_count)))
	if mirrors.size() >= maximum:
		var reinforced: Dictionary = mirrors[next_mirror_id % mirrors.size()]
		reinforced.power = int(reinforced.get("power", 1)) + 1
		reinforced.heroic = bool(reinforced.get("heroic", false)) or heroic
		next_mirror_id += 1
		events.append({"type": "mirror_overcharge", "mirror": reinforced.duplicate(true), "count": mirrors.size(), "reason": reason})
		return reinforced
	var slot := _next_construct_slot(mirrors, MAX_MIRROR_CONSTRUCTS, next_mirror_id)
	var column := slot % 6
	var mirror := {
		"id": next_mirror_id,
		"slot": slot,
		"lane": floori(float(slot) / 6.0),
		"x": 260.0 + column * (580.0 / 5.0),
		"tilt": rng.randf_range(-0.7, 0.7),
		"remaining": -1.0 if permanent else float(stats.mirror_duration),
		"permanent": permanent,
		"heroic": heroic,
		"power": 1,
		"reflections": 0,
		"stored_damage": 0.0,
		"reason": reason,
	}
	next_mirror_id += 1
	mirrors.append(mirror)
	events.append({"type": "mirror_open", "mirror": mirror.duplicate(true), "count": mirrors.size(), "reason": reason})
	return mirror

func _next_construct_slot(constructs: Array[Dictionary], slot_count: int, serial: int) -> int:
	var occupied := {}
	for construct in constructs:
		occupied[int(construct.get("slot", -1))] = true
	var start := posmod(serial * 7, slot_count)
	for offset in slot_count:
		var candidate := posmod(start + offset, slot_count)
		if not occupied.has(candidate):
			return candidate
	return start

func _ensure_permanent_portals(count: int) -> void:
	while portals.filter(func(portal: Dictionary) -> bool: return bool(portal.permanent)).size() < mini(count, roundi(float(stats.portal_max_count))):
		if _spawn_portal("heroic", true).is_empty():
			break

func _ensure_permanent_mirrors(count: int) -> void:
	while mirrors.filter(func(mirror: Dictionary) -> bool: return bool(mirror.permanent)).size() < mini(count, roundi(float(stats.mirror_max_count))):
		if _spawn_mirror("heroic", true).is_empty():
			break

func _step_emergency_shot() -> void:
	if float(stats.emergency_shot_enabled) <= 0.0 or emergency_shot_timer > 0.0 or combo_count <= 0:
		return
	if combo_remaining > minf(0.42, float(stats.combo_timeout) * 0.22):
		return
	var front := _front_enemy_in_range()
	if front.is_empty():
		return
	var raw_damage := float(stats.damage) * get_effective_projectiles() * float(stats.emergency_shot_damage_multiplier)
	_record_offense_budget(raw_damage)
	var kills_before := kills
	_apply_primary_budget(raw_damage)
	_resolve_death_explosions()
	emergency_shot_timer = maxf(2.0, float(stats.emergency_shot_cooldown))
	events.append({"type": "emergency_shot", "x": float(front.x), "damage": raw_damage, "kills": kills - kills_before})

func _has_live_enemies() -> bool:
	return enemies.any(func(enemy: Dictionary) -> bool: return not bool(enemy.dead))

func _fire_plasma() -> void:
	var raw_damage := float(stats.damage) * get_effective_projectiles() * float(stats.plasma_damage_multiplier)
	raw_damage *= 1.0 + sqrt(get_effective_attack_rate()) * 0.16
	_record_offense_budget(_safe_product([raw_damage, float(maxi(1, mini(12, enemies.size())))]))
	var targets: Array[float] = []
	var kills_before := kills
	for enemy in enemies.duplicate():
		if bool(enemy.dead):
			continue
		targets.append(float(enemy.x))
		_apply_secondary_hit(enemy, raw_damage)
	_echo_global_power("plasma", raw_damage)
	_resolve_death_explosions()
	events.append({"type": "plasma_beam", "damage": raw_damage, "targets": targets, "kills": kills - kills_before})

func _fire_orbital() -> void:
	var target: Dictionary = {}
	var highest_durability := -1.0
	for enemy in enemies:
		if bool(enemy.dead):
			continue
		var durability := _enemy_durability(enemy)
		if durability > highest_durability:
			highest_durability = durability
			target = enemy
	if target.is_empty():
		return
	var center_x := float(target.x)
	var radius := float(stats.orbital_radius)
	var raw_damage := float(stats.damage) * get_effective_projectiles() * float(stats.orbital_damage_multiplier)
	_record_offense_budget(_safe_product([raw_damage, float(maxi(1, mini(5, enemies.size())))]))
	var kills_before := kills
	for enemy in enemies.duplicate():
		if not bool(enemy.dead) and absf(float(enemy.x) - center_x) <= radius:
			_apply_secondary_hit(enemy, raw_damage)
	_echo_global_power("orbital", raw_damage, center_x, radius)
	_resolve_death_explosions()
	events.append({"type": "orbital_strike", "x": center_x, "radius": radius, "damage": raw_damage, "kills": kills - kills_before})

func _fire_temporal_reversal() -> void:
	var rewind := float(stats.temporal_rewind)
	var affected := 0
	for enemy in enemies:
		if bool(enemy.dead):
			continue
		enemy.x = maxf(0.0, float(enemy.x) - rewind)
		affected += 1
	_echo_global_power("temporal", rewind)
	events.append({"type": "temporal_reversal", "rewind": rewind, "affected": affected})

func _echo_global_power(power: String, value: float, center_x: float = 0.0, radius: float = 0.0) -> void:
	if float(stats.portal_global_copy) <= 0.0 or portals.is_empty():
		return
	var echo_count := portals.size()
	var ratio := float(stats.portal_damage_ratio) * float(stats.portal_global_copy)
	match power:
		"plasma":
			for enemy in enemies.duplicate():
				if not bool(enemy.dead):
					_apply_secondary_hit(enemy, value * ratio * echo_count)
		"orbital":
			for portal in portals:
				for enemy in enemies.duplicate():
					if not bool(enemy.dead) and absf(float(enemy.x) - float(portal.x)) <= maxf(90.0, radius):
						_apply_secondary_hit(enemy, value * ratio)
		"temporal":
			for enemy in enemies:
				if not bool(enemy.dead):
					enemy.x = maxf(0.0, float(enemy.x) - value * ratio * echo_count)
	events.append({"type": "portal_power_echo", "power": power, "count": echo_count, "value": value * ratio, "center_x": center_x})

func _step_combo(delta: float) -> void:
	if combo_count <= 0:
		return
	combo_remaining = maxf(0.0, combo_remaining - delta)
	if combo_remaining <= 0.0:
		if float(stats.sequence_guard_enabled) > 0.0 and sequence_guard_timer <= 0.0:
			combo_remaining = float(stats.combo_timeout)
			sequence_guard_timer = maxf(6.0, float(stats.sequence_guard_cooldown))
			events.append({"type": "sequence_guard", "combo": combo_count, "cooldown": sequence_guard_timer})
			return
		var current_tier := get_combo_tier()
		if float(stats.combo_decay_enabled) > 0.0 and current_tier > 0:
			var target_tier := current_tier - 1
			combo_count = 9 if target_tier <= 0 else maxi(10, ceili(10.0 * (pow(1.75, target_tier) - 1.0)))
			combo_remaining = maxf(0.45, float(stats.combo_timeout) * 0.45)
			events.append({"type": "combo_decay", "tier": target_tier, "combo": combo_count, "multiplier": get_current_multiplier()})
			return
		var lost_combo := combo_count
		combo_count = 0
		events.append({"type": "combo_lost", "combo": lost_combo})

func _step_difficulty() -> void:
	var expected_level := floori(elapsed / DIFFICULTY_SECONDS) + 1
	if expected_level > current_level:
		current_level = expected_level
		events.append({"type": "level", "level": current_level})

func _check_boss_milestone() -> void:
	if boss_pending or boss_active or score < next_boss_score:
		return
	boss_pending = true
	boss_convergence_remaining = BOSS_CONVERGENCE_TIME
	events.append({
		"type": "boss_convergence",
		"score": score,
		"threshold": next_boss_score,
		"duration": boss_convergence_remaining,
		"cycle": boss_count + 1,
	})

func _step_boss_system(delta: float) -> void:
	if not boss_pending:
		return
	boss_convergence_remaining = maxf(0.0, boss_convergence_remaining - delta)
	if boss_convergence_remaining <= 0.0:
		_spawn_boss()

func _spawn_boss(forced_kind: String = "") -> Dictionary:
	var definitions: Array = enemy_data.get("bosses", [])
	if definitions.is_empty():
		boss_pending = false
		return {}
	var boss_data: Dictionary = definitions[boss_count % definitions.size()]
	if not forced_kind.is_empty():
		for candidate in definitions:
			if str(candidate.get("id", "")) == forced_kind:
				boss_data = candidate
				break
	var candidates: Array[Dictionary] = []
	for enemy in enemies:
		if not bool(enemy.get("dead", false)) and not bool(enemy.get("boss", false)):
			candidates.append(enemy)
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.x) > float(right.x))
	var consume_count := mini(20, candidates.size())
	var consumed_durability := 0.0
	var convergence_x := 0.0
	for index in consume_count:
		var consumed: Dictionary = candidates[index]
		consumed_durability += _enemy_durability(consumed)
		convergence_x += float(consumed.x)
		consumed.dead = true
	_cleanup_dead()
	var spawn_x := clampf(convergence_x / consume_count if consume_count > 0 else 220.0, 160.0, 430.0)
	var snapshot := difficulty_snapshot()
	var segment_count := maxi(3, int(boss_data.get("segments", 4)))
	var speed := float(snapshot.speed) * float(boss_data.get("speed_multiplier", 0.38))
	var defense := float(snapshot.defense) * float(boss_data.get("defense_multiplier", 0.4))
	var baseline := maxf(_safe_product([float(snapshot.hp), segment_count + 4.0]), _safe_product([consumed_durability, 2.4]))
	var applied_damage_adaptation := minf(_safe_product([baseline, 2.0]), _safe_product([damage_recent_heat, 0.55]))
	var heat_dps := _safe_product([offense_recent_heat, log(2.0) / OFFENSE_HEAT_HALF_LIFE])
	var estimated_dps := maxf(get_offense_estimate(segment_count + 1), heat_dps)
	var target_travel := minf(BOSS_MAX_TRAVEL, BOSS_MIN_TRAVEL + boss_count * 8.0)
	var target_seconds := clampf(target_travel / maxf(1.0, speed), 3.0, 8.0)
	var offense_floor := _safe_product([estimated_dps, target_seconds, 0.82])
	var volley_floor := _safe_product([offense_peak_volley, 2.75])
	var total_hp := minf(SAFE_FLOAT_LIMIT, maxf(1000.0, maxf(baseline + applied_damage_adaptation, maxf(offense_floor, volley_floor))))
	active_boss_id = boss_count + 1
	active_boss_name = str(boss_data.get("name", "ANOMALIA SEM NOME"))
	active_boss_kind = str(boss_data.get("id", "leviathan"))
	active_boss_spawn_x = spawn_x
	active_boss_target_travel = target_travel
	active_boss_estimated_dps = estimated_dps
	var segment_hp := total_hp * 0.58 / segment_count
	for segment_index in segment_count:
		var segment := _make_boss_part(
			boss_data,
			spawn_x + 14.0 + segment_index * 13.0,
			segment_hp,
			defense,
			speed,
			segment_index,
			false
		)
		enemies.append(segment)
	var core := _make_boss_part(boss_data, spawn_x, total_hp * 0.42, defense, speed, segment_count, true)
	enemies.append(core)
	boss_pending = false
	boss_convergence_remaining = 0.0
	boss_active = true
	boss_count += 1
	next_boss_score *= BOSS_SCORE_GROWTH
	events.append({
		"type": "boss_spawn",
		"boss_id": active_boss_id,
		"kind": active_boss_kind,
		"name": active_boss_name,
		"x": spawn_x,
		"segments": segment_count,
		"consumed": consume_count,
		"total_hp": total_hp,
		"baseline_hp": baseline,
		"estimated_dps": estimated_dps,
		"target_travel": target_travel,
		"target_seconds": target_seconds,
		"adaptation_multiplier": total_hp / maxf(1.0, baseline),
		"art": str(boss_data.get("art", "")),
	})
	return core

func _make_boss_part(boss_data: Dictionary, x_value: float, hp_value: float, defense_value: float, speed_value: float, segment_index: int, core: bool) -> Dictionary:
	var armor_plates := int(boss_data.get("armor_plates", 0)) if not core else 0
	var armor_plate_hp := hp_value * float(boss_data.get("armor_plate_hp_ratio", 0.18))
	var shield := hp_value * (float(boss_data.get("shield_ratio", 0.0)) if core else 0.0)
	var part := {
		"id": next_enemy_id,
		"kind": "boss_core" if core else "boss_segment",
		"name": active_boss_name if core else "%s // SEGMENTO %02d" % [active_boss_name, segment_index + 1],
		"color": str(boss_data.get("color", "#D8F58A")),
		"x": x_value,
		"hp": hp_value,
		"max_hp": hp_value,
		"shield": shield,
		"max_shield": shield,
		"armor_plates": armor_plates,
		"max_armor_plates": armor_plates,
		"armor_plate_hp": armor_plate_hp,
		"armor_plate_max": armor_plate_hp,
		"armor_defense_per_plate": float(boss_data.get("armor_defense_per_plate", 1.2)),
		"defense": defense_value + armor_plates * float(boss_data.get("armor_defense_per_plate", 1.2)),
		"speed": speed_value,
		"base_speed": speed_value,
		"regen_ratio": float(boss_data.get("regen_ratio", 0.0)) if core else 0.0,
		"split_count": 0,
		"fragment_hp_ratio": 0.0,
		"death_burst_ratio": 0.0,
		"stage_count": 3 if core else 1,
		"stage": 0,
		"stage_speed_boost": float(boss_data.get("stage_speed_boost", 1.04)),
		"stage_defense_loss": maxf(0.0, defense_value * 0.14),
		"enrage_threshold": 0.0,
		"enraged": false,
		"fusion_rank": 0,
		"fusion_cooldown": 999.0,
		"points_multiplier": float(boss_data.get("points_multiplier", 8.0)),
		"grace": 0.8,
		"elite": false,
		"boss": true,
		"boss_id": active_boss_id,
		"boss_kind": active_boss_kind,
		"boss_core": core,
		"boss_segment": segment_index,
		"boss_origin_x": x_value,
		"boss_target_travel": active_boss_target_travel,
		"dead": false,
	}
	next_enemy_id += 1
	return part

func _step_spawning(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return
	if enemies.size() >= MAX_ACTIVE_ENEMIES:
		spawn_timer = 0.08
		return
	var minimum_spacing := maxf(10.0, 22.0 - (current_level - 1) * 0.45)
	var entrance_clear := enemies.all(func(enemy: Dictionary) -> bool: return bool(enemy.get("dead", false)) or float(enemy.x) >= minimum_spacing)
	if not entrance_clear:
		return
	var risk_multiplier := maxf(1.0, float(stats.risk_spawn_multiplier))
	var batch_size := clampi(1 + floori(log(risk_multiplier) / log(1.75)), 1, 6)
	if boss_pending:
		batch_size = mini(6, batch_size + 2)
	batch_size = mini(batch_size, MAX_ACTIVE_ENEMIES - enemies.size())
	for index in batch_size:
		var spawned := _spawn_enemy()
		spawned.x = -float(index) * 11.0
	var snapshot := difficulty_snapshot()
	var pressure_adjustment := 0.92 if enemies.size() < 5 else (1.08 if enemies.size() > 18 else 1.0)
	var risk_frequency := pow(risk_multiplier, 0.28)
	spawn_timer += maxf(0.045, float(snapshot.spawn_interval) * pressure_adjustment / risk_frequency)

func _spawn_enemy(force_elite: bool = false) -> Dictionary:
	var snapshot := difficulty_snapshot()
	var archetype := _choose_archetype()
	var elite := force_elite or elite_drought >= 30.0 or rng.randf() < float(snapshot.elite_chance)
	var hp := float(snapshot.hp) * float(archetype.get("hp_multiplier", 1.0))
	var defense := float(snapshot.defense) * float(archetype.get("defense_multiplier", 1.0)) + float(archetype.get("defense_bonus", 0.0))
	var speed := float(snapshot.speed) * float(archetype.get("speed_multiplier", 1.0))
	var points_multiplier := float(archetype.get("points_multiplier", 1.0))
	var armor_plates := int(archetype.get("armor_plates", 0))
	var armor_defense_per_plate := float(archetype.get("armor_defense_per_plate", 0.0))
	defense += armor_plates * armor_defense_per_plate
	if elite:
		var elite_data: Dictionary = enemy_data.get("elite", {})
		hp *= float(elite_data.get("hp_multiplier", 2.4))
		defense = defense * float(elite_data.get("defense_multiplier", 1.5)) + float(elite_data.get("defense_bonus", 1.0))
		elite_drought = 0.0
	var shield := hp * (float(archetype.get("shield_ratio", 0.0)) + float(stats.enemy_shield_ratio))
	var armor_plate_hp := hp * float(archetype.get("armor_plate_hp_ratio", 0.0))
	var enemy := {
		"id": next_enemy_id,
		"kind": str(archetype.get("id", "marcher")),
		"name": ("%s Elite" % str(archetype.get("name", "Marchador"))) if elite else str(archetype.get("name", "Marchador")),
		"color": str(enemy_data.get("elite", {}).get("color", "#FFB547")) if elite else str(archetype.get("color", "#30D5C8")),
		"x": 0.0,
		"hp": hp,
		"max_hp": hp,
		"shield": shield,
		"max_shield": shield,
		"armor_plates": armor_plates,
		"max_armor_plates": armor_plates,
		"armor_plate_hp": armor_plate_hp,
		"armor_plate_max": armor_plate_hp,
		"armor_defense_per_plate": armor_defense_per_plate,
		"defense": defense,
		"speed": speed,
		"base_speed": speed,
		"regen_ratio": float(archetype.get("regen_ratio", 0.0)),
		"split_count": int(archetype.get("split_count", 0)),
		"fragment_hp_ratio": float(archetype.get("fragment_hp_ratio", 0.0)),
		"death_burst_ratio": float(archetype.get("death_burst_ratio", 0.0)),
		"death_burst_radius": float(archetype.get("death_burst_radius", 0.0)),
		"incubation_timer": float(archetype.get("incubation_interval", 0.0)),
		"incubation_interval": float(archetype.get("incubation_interval", 0.0)),
		"incubation_limit": int(archetype.get("incubation_limit", 0)),
		"incubation_count": 0,
		"brood_hp_ratio": float(archetype.get("brood_hp_ratio", 0.0)),
		"stage_count": int(archetype.get("stage_count", 1)),
		"stage": 0,
		"stage_speed_boost": float(archetype.get("stage_speed_boost", 1.0)),
		"stage_defense_loss": float(archetype.get("stage_defense_loss", 0.0)),
		"enrage_threshold": float(archetype.get("enrage_threshold", 0.0)),
		"enrage_speed_multiplier": float(archetype.get("enrage_speed_multiplier", 1.0)),
		"enraged": false,
		"fusion_rank": 0,
		"fusion_cooldown": 1.0,
		"points_multiplier": points_multiplier,
		"grace": 0.0,
		"elite": elite,
		"dead": false,
	}
	next_enemy_id += 1
	enemies.append(enemy)
	events.append({"type": "spawn", "enemy_id": int(enemy.id), "kind": str(enemy.kind), "elite": elite})
	return enemy

func _choose_archetype() -> Dictionary:
	var available: Array[Dictionary] = []
	var total_weight := 0.0
	for raw_archetype in enemy_data.get("archetypes", []):
		var archetype: Dictionary = raw_archetype
		if int(archetype.get("unlock_level", 1)) > current_level:
			continue
		available.append(archetype)
		total_weight += float(archetype.get("weight", 1.0))
	if available.is_empty():
		return {"id": "marcher", "name": "Marchador", "color": "#30D5C8"}
	var roll := rng.randf() * total_weight
	for archetype in available:
		roll -= float(archetype.get("weight", 1.0))
		if roll <= 0.0:
			return archetype
	return available[-1]

func _spawn_fragments(source: Dictionary) -> void:
	var count := int(source.get("split_count", 0))
	if count <= 0:
		return
	var fragment_data: Dictionary = enemy_data.get("fragment", {})
	for index in count:
		if enemies.size() >= MAX_ACTIVE_ENEMIES:
			break
		var hp := maxf(1.0, float(source.max_hp) * float(source.get("fragment_hp_ratio", 0.34)))
		var fragment := {
			"id": next_enemy_id,
			"kind": "fragment",
			"name": str(fragment_data.get("name", "Fragmento Fractal")),
			"color": str(fragment_data.get("color", "#FF9B82")),
			"x": maxf(0.0, float(source.x) - index * 9.0),
			"hp": hp,
			"max_hp": hp,
			"shield": 0.0,
			"max_shield": 0.0,
			"armor_plates": 0,
			"max_armor_plates": 0,
			"armor_plate_hp": 0.0,
			"armor_plate_max": 0.0,
			"defense": float(source.defense) * float(fragment_data.get("defense_multiplier", 0.3)),
			"speed": float(source.speed) * float(fragment_data.get("speed_multiplier", 1.16)),
			"base_speed": float(source.speed) * float(fragment_data.get("speed_multiplier", 1.16)),
			"regen_ratio": 0.0,
			"split_count": 0,
			"fragment_hp_ratio": 0.0,
			"points_multiplier": float(fragment_data.get("points_multiplier", 0.55)),
			"grace": float(fragment_data.get("spawn_grace", 0.22)),
			"fusion_rank": 0,
			"fusion_cooldown": 1.0,
			"elite": false,
			"dead": false,
		}
		next_enemy_id += 1
		enemies.append(fragment)
		events.append({"type": "split", "x": float(fragment.x), "enemy_id": int(fragment.id)})

func _spawn_brood(source: Dictionary) -> void:
	if enemies.size() >= MAX_ACTIVE_ENEMIES:
		return
	var brood_data: Dictionary = enemy_data.get("brood", {})
	var hp := maxf(1.0, float(source.max_hp) * float(source.get("brood_hp_ratio", 0.2)))
	var speed := float(source.get("base_speed", source.speed)) * float(brood_data.get("speed_multiplier", 1.2))
	var brood := {
		"id": next_enemy_id,
		"kind": "brood",
		"name": str(brood_data.get("name", "Cria de Enxame")),
		"color": str(brood_data.get("color", "#E8A6FF")),
		"x": maxf(0.0, float(source.x) - 18.0),
		"hp": hp,
		"max_hp": hp,
		"shield": 0.0,
		"max_shield": 0.0,
		"armor_plates": 0,
		"max_armor_plates": 0,
		"armor_plate_hp": 0.0,
		"armor_plate_max": 0.0,
		"defense": float(source.defense) * float(brood_data.get("defense_multiplier", 0.2)),
		"speed": speed,
		"base_speed": speed,
		"regen_ratio": 0.0,
		"split_count": 0,
		"fragment_hp_ratio": 0.0,
		"points_multiplier": float(brood_data.get("points_multiplier", 0.38)),
		"grace": float(brood_data.get("spawn_grace", 0.24)),
		"fusion_rank": 0,
		"fusion_cooldown": 1.0,
		"elite": false,
		"dead": false,
	}
	next_enemy_id += 1
	enemies.append(brood)
	events.append({"type": "incubate", "x": float(brood.x), "enemy_id": int(brood.id)})

func _step_attack(delta: float) -> void:
	var front := _front_enemy_in_range()
	var effective_attack_rate := get_effective_attack_rate()
	if front.is_empty():
		attack_charge = minf(1.0, attack_charge + effective_attack_rate * delta)
		return
	attack_charge += effective_attack_rate * delta
	var rounds := floori(attack_charge)
	if rounds <= 0:
		return
	attack_charge -= rounds
	var projectile_count := get_effective_projectiles()
	var bullets := rounds * projectile_count
	var jackpot_fired := jackpot_ready
	if jackpot_fired:
		jackpot_ready = false
		jackpot_streak = 0
	var critical_roll := rng.randf() < float(stats.crit_chance)
	if not jackpot_fired:
		_record_critical_result(critical_roll)
	var expected_critical := 1.0 + float(stats.crit_chance) * (float(stats.crit_multiplier) - 1.0)
	var critical_factor := float(stats.crit_multiplier) if jackpot_fired else expected_critical
	var raw_damage := float(bullets) * float(stats.damage) * critical_factor
	var echo_interval := roundi(float(stats.echo_volley_every))
	var echo_volley := echo_interval > 0 and (shot_serial + 1) % echo_interval == 0
	if echo_volley:
		raw_damage *= 1.75
	var bank_release := overkill_bank
	if bank_release > 0.0:
		overkill_bank -= bank_release
		raw_damage += bank_release
	_record_offense_budget(_safe_product([raw_damage, _offense_spread_factor(6)]))
	var impact_x := float(front.x)
	var kills_before := kills
	_apply_primary_budget(raw_damage)
	_apply_area_damage(impact_x, raw_damage)
	_apply_jump_damage(impact_x, raw_damage, "pierce", 0.72)
	_apply_jump_damage(impact_x, raw_damage, "ricochet", float(stats.ricochet_ratio))
	var chain_targets := _apply_jump_damage(impact_x, raw_damage, "chain", float(stats.chain_ratio))
	var return_targets := _apply_return_volley(raw_damage)
	var construct_feedback := _fire_construct_volley(raw_damage, rounds)
	var circuit_targets := _apply_electric_circuit(impact_x, chain_targets, raw_damage)
	_resolve_death_explosions()
	shot_serial += 1
	var volley_kills := kills - kills_before
	events.append({
		"type": "shot",
		"serial": shot_serial,
		"target_x": impact_x,
		"bullets": bullets,
		"projectiles": projectile_count,
		"visual_tier": get_visual_tier(),
		"attack_rate": effective_attack_rate,
		"critical": critical_roll or jackpot_fired,
		"jackpot": jackpot_fired,
		"railgun": int(levels.get("railgun_protocol", 0)) > 0,
		"explosive": float(stats.area_ratio) > 0.0 or float(stats.death_explosion_ratio) > 0.0,
		"overdrive": overdrive_active_remaining > 0.0,
		"echo": echo_volley,
		"bank_release": bank_release,
		"kills": volley_kills,
		"damage": raw_damage,
		"chain_targets": chain_targets,
		"return_targets": return_targets,
		"portal_shots": construct_feedback.get("portal_shots", []),
		"mirror_shots": construct_feedback.get("mirror_shots", []),
		"electric_circuit_targets": circuit_targets,
		"electric_layers": roundi(float(stats.electric_visual_layers)),
		"score_multiplier": get_current_multiplier(),
	})
	if volley_kills >= 5:
		events.append({"type": "massacre", "kills": volley_kills, "x": impact_x})

func _record_offense_budget(raw_budget: float) -> void:
	var safe_budget := clampf(raw_budget, 0.0, SAFE_FLOAT_LIMIT) if is_finite(raw_budget) else SAFE_FLOAT_LIMIT
	offense_recent_heat = minf(SAFE_FLOAT_LIMIT, offense_recent_heat + safe_budget)
	offense_peak_volley = maxf(offense_peak_volley, safe_budget)

func _record_critical_result(critical: bool) -> void:
	if not critical:
		jackpot_streak = 0
		return
	jackpot_streak += 1
	if jackpot_streak >= maxi(2, roundi(float(stats.jackpot_threshold))):
		jackpot_ready = true
		jackpot_streak = 0
		events.append({"type": "jackpot_ready"})

func _apply_primary_budget(raw_budget: float) -> void:
	var safety := 0
	while raw_budget > 0.001 and safety < 256:
		safety += 1
		var enemy := _front_enemy_in_range()
		if enemy.is_empty():
			break
		var damage_factor := _defense_factor(enemy)
		var effective_budget := raw_budget * damage_factor
		var total_before := _enemy_durability(enemy)
		var applied := _consume_damage(enemy, effective_budget)
		var raw_consumed := applied / maxf(0.001, damage_factor)
		raw_budget = maxf(0.0, raw_budget - raw_consumed)
		if float(enemy.hp) <= 0.001:
			var single_impact := float(stats.damage) * (1.0 + float(stats.crit_chance) * (float(stats.crit_multiplier) - 1.0)) * damage_factor
			_kill_enemy(enemy, maxf(0.0, single_impact - total_before))
		elif float(enemy.get("shield", 0.0)) <= 0.0 and float(enemy.hp) / float(enemy.max_hp) <= float(stats.execute_threshold):
			total_damage += float(enemy.hp)
			enemy.hp = 0.0
			_kill_enemy(enemy, 0.0, true)
		else:
			break

func _apply_area_damage(origin_x: float, raw_damage: float) -> void:
	var radius := float(stats.area_radius)
	var ratio := float(stats.area_ratio)
	if radius <= 0.0 or ratio <= 0.0:
		return
	for enemy in enemies:
		if bool(enemy.dead) or float(enemy.get("grace", 0.0)) > 0.0 or float(enemy.x) < get_attack_boundary() or absf(float(enemy.x) - origin_x) > radius:
			continue
		_apply_secondary_hit(enemy, raw_damage * ratio)

func _apply_jump_damage(origin_x: float, raw_damage: float, stat_name: String, falloff: float) -> Array[float]:
	var hit_positions: Array[float] = []
	var count := maxi(0, roundi(float(stats[stat_name])))
	if count <= 0:
		return hit_positions
	var candidates: Array[Dictionary] = []
	for enemy in enemies:
		if not bool(enemy.dead) and float(enemy.get("grace", 0.0)) <= 0.0 and float(enemy.x) >= get_attack_boundary() and float(enemy.x) < origin_x + 0.01:
			candidates.append(enemy)
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.x) > float(right.x))
	for index in mini(count, candidates.size()):
		_apply_secondary_hit(candidates[index], raw_damage * pow(clampf(falloff, 0.05, 0.95), index + 1))
		hit_positions.append(float(candidates[index].x))
	return hit_positions

func _apply_return_volley(raw_damage: float) -> Array[float]:
	var positions: Array[float] = []
	if float(stats.return_enabled) <= 0.0 or (float(stats.pierce) <= 0.0 and float(stats.return_retrigger) <= 0.0):
		return positions
	var candidates: Array[Dictionary] = []
	for enemy in enemies:
		if not bool(enemy.dead) and float(enemy.get("grace", 0.0)) <= 0.0 and float(enemy.x) >= get_attack_boundary():
			candidates.append(enemy)
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.x) < float(right.x))
	var limit := candidates.size() if float(stats.return_retrigger) > 0.0 else mini(candidates.size(), maxi(1, roundi(float(stats.pierce)) + 1))
	for index in limit:
		var ratio := float(stats.return_damage_ratio) * pow(0.88, index)
		_apply_secondary_hit(candidates[index], raw_damage * ratio)
		positions.append(float(candidates[index].x))
		if float(stats.return_retrigger) > 0.0:
			_apply_area_damage(float(candidates[index].x), raw_damage * ratio * 0.45)
	if not positions.is_empty():
		events.append({"type": "return_volley", "targets": positions, "damage": raw_damage * float(stats.return_damage_ratio), "retrigger": float(stats.return_retrigger) > 0.0})
	return positions

func _fire_construct_volley(raw_damage: float, rounds: int) -> Dictionary:
	var portal_shots: Array[Dictionary] = []
	var mirror_shots: Array[Dictionary] = []
	for portal in portals:
		var target := _target_for_portal(portal)
		if target.is_empty():
			continue
		var portal_power := maxi(1, int(portal.get("power", 1)))
		var portal_damage := raw_damage * float(stats.portal_damage_ratio) * (1.0 + (portal_power - 1) * 0.28)
		_apply_secondary_hit(target, portal_damage)
		portal_shots.append({"from": float(portal.x), "to": float(target.x), "direction": int(portal.direction), "portal_id": int(portal.id), "lane": int(portal.get("lane", 0)), "power": portal_power})
	if not portal_shots.is_empty():
		events.append({"type": "portal_volley", "shots": portal_shots, "damage": raw_damage * float(stats.portal_damage_ratio)})
	for mirror_index in mirrors.size():
		var mirror: Dictionary = mirrors[mirror_index]
		var target := _target_for_mirror(mirror_index)
		if target.is_empty():
			continue
		var mirror_power := maxi(1, int(mirror.get("power", 1)))
		var growth := 1.0 + float(mirror.reflections) * float(stats.mirror_growth) + (mirror_power - 1) * 0.18
		var mirror_damage := raw_damage * float(stats.mirror_damage_ratio) * growth * (1.0 + (mirror_power - 1) * 0.22)
		_apply_secondary_hit(target, mirror_damage)
		mirror.reflections = int(mirror.reflections) + clampi(rounds, 1, 5)
		mirror.stored_damage = float(mirror.stored_damage) + mirror_damage
		mirror_shots.append({
			"from": CORRIDOR_LENGTH,
			"mirror": float(mirror.x),
			"to": float(target.x),
			"mirror_id": int(mirror.id),
			"lane": int(mirror.get("lane", 0)),
			"power": mirror_power,
			"growth": growth,
		})
		if float(stats.mirror_retrigger) > 0.0:
			_apply_jump_damage(float(target.x), mirror_damage * 0.55, "chain", float(stats.chain_ratio))
		if float(stats.mirror_breakable) > 0.0 and int(mirror.reflections) >= roundi(float(stats.mirror_break_threshold)):
			_release_mirror(mirror)
	if not mirror_shots.is_empty():
		events.append({"type": "mirror_volley", "shots": mirror_shots, "damage": raw_damage * float(stats.mirror_damage_ratio), "retrigger": float(stats.mirror_retrigger) > 0.0})
	return {"portal_shots": portal_shots, "mirror_shots": mirror_shots}

func _target_for_portal(portal: Dictionary) -> Dictionary:
	var candidates: Array[Dictionary] = enemies.filter(func(enemy: Dictionary) -> bool:
		if bool(enemy.dead) or float(enemy.get("grace", 0.0)) > 0.0:
			return false
		return float(enemy.x) >= float(portal.x) if int(portal.direction) > 0 else float(enemy.x) <= float(portal.x)
	)
	if candidates.is_empty():
		candidates = enemies.filter(func(enemy: Dictionary) -> bool: return not bool(enemy.dead) and float(enemy.get("grace", 0.0)) <= 0.0)
	if candidates.is_empty():
		return {}
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return absf(float(left.x) - float(portal.x)) < absf(float(right.x) - float(portal.x))
	)
	return candidates[0]

func _target_for_mirror(index: int) -> Dictionary:
	var candidates: Array[Dictionary] = enemies.filter(func(enemy: Dictionary) -> bool: return not bool(enemy.dead) and float(enemy.get("grace", 0.0)) <= 0.0)
	if candidates.is_empty():
		return {}
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.x) > float(right.x))
	return candidates[index % candidates.size()]

func _release_mirror(mirror: Dictionary) -> void:
	var released := float(mirror.stored_damage) * float(stats.mirror_release_ratio)
	var targets: Array[float] = []
	var candidates: Array[Dictionary] = enemies.filter(func(enemy: Dictionary) -> bool: return not bool(enemy.dead))
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.x) > float(right.x))
	for index in mini(8, candidates.size()):
		_apply_secondary_hit(candidates[index], released / maxf(1.0, mini(8, candidates.size())))
		targets.append(float(candidates[index].x))
	mirror.reflections = 0
	mirror.stored_damage = 0.0
	events.append({"type": "mirror_break", "x": float(mirror.x), "stored_damage": released, "targets": targets, "persistent": true})

func _apply_electric_circuit(origin_x: float, chain_targets: Array[float], raw_damage: float) -> Array[float]:
	var circuit_positions: Array[float] = []
	if float(stats.electric_circuit_enabled) <= 0.0 or chain_targets.size() < 2:
		return circuit_positions
	circuit_positions.append(origin_x)
	circuit_positions.append_array(chain_targets)
	for position in circuit_positions:
		var closest: Dictionary = {}
		var distance := INF
		for enemy in enemies:
			if bool(enemy.dead):
				continue
			var candidate_distance := absf(float(enemy.x) - position)
			if candidate_distance < distance:
				distance = candidate_distance
				closest = enemy
		if not closest.is_empty():
			_apply_secondary_hit(closest, raw_damage * float(stats.electric_circuit_ratio))
	events.append({"type": "electric_circuit", "targets": circuit_positions, "damage": raw_damage * float(stats.electric_circuit_ratio), "layers": roundi(float(stats.electric_visual_layers))})
	return circuit_positions

func _apply_secondary_hit(enemy: Dictionary, raw_damage: float) -> void:
	if enemy.is_empty() or bool(enemy.dead) or (bool(enemy.get("boss", false)) and float(enemy.get("grace", 0.0)) > 0.0):
		return
	var effective := raw_damage * _defense_factor(enemy)
	var total_before := _enemy_durability(enemy)
	var applied := _consume_damage(enemy, effective)
	if float(enemy.hp) <= 0.001:
		_kill_enemy(enemy, maxf(0.0, effective - total_before))
	elif float(enemy.get("shield", 0.0)) <= 0.0 and float(enemy.hp) / float(enemy.max_hp) <= float(stats.execute_threshold):
		total_damage += float(enemy.hp)
		enemy.hp = 0.0
		_kill_enemy(enemy, 0.0, true)

func _consume_damage(enemy: Dictionary, effective_damage: float) -> float:
	var remaining := maxf(0.0, effective_damage)
	var applied := 0.0
	while remaining > 0.0 and int(enemy.get("armor_plates", 0)) > 0:
		var plate_hp := float(enemy.get("armor_plate_hp", 0.0))
		var plate_damage := minf(plate_hp, remaining)
		enemy.armor_plate_hp = plate_hp - plate_damage
		remaining -= plate_damage
		applied += plate_damage
		if float(enemy.armor_plate_hp) > 0.001:
			break
		enemy.armor_plates = int(enemy.armor_plates) - 1
		enemy.defense = maxf(0.0, float(enemy.defense) - float(enemy.get("armor_defense_per_plate", 0.0)))
		events.append({"type": "armor_break", "x": float(enemy.x), "remaining": int(enemy.armor_plates)})
		if int(enemy.armor_plates) > 0:
			enemy.armor_plate_hp = float(enemy.get("armor_plate_max", 0.0))
	var shield := float(enemy.get("shield", 0.0))
	if shield > 0.0 and remaining > 0.0:
		var shield_damage := minf(shield, remaining)
		enemy.shield = shield - shield_damage
		remaining -= shield_damage
		applied += shield_damage
		if float(enemy.shield) <= 0.001:
			events.append({"type": "shield_break", "x": float(enemy.x)})
	if remaining > 0.0:
		var hp_damage := minf(float(enemy.hp), remaining)
		enemy.hp = float(enemy.hp) - hp_damage
		applied += hp_damage
	_update_enemy_damage_state(enemy)
	total_damage += applied
	damage_recent_heat += applied
	return applied

func _enemy_durability(enemy: Dictionary) -> float:
	var armor := float(enemy.get("armor_plate_hp", 0.0))
	armor += maxf(0.0, int(enemy.get("armor_plates", 0)) - 1) * float(enemy.get("armor_plate_max", 0.0))
	return float(enemy.hp) + float(enemy.get("shield", 0.0)) + armor

func _update_enemy_damage_state(enemy: Dictionary) -> void:
	if float(enemy.hp) <= 0.0 or float(enemy.max_hp) <= 0.0:
		return
	var health_ratio := float(enemy.hp) / float(enemy.max_hp)
	var stage_count := int(enemy.get("stage_count", 1))
	if stage_count > 1:
		var target_stage := mini(stage_count - 1, floori((1.0 - health_ratio) * stage_count))
		while int(enemy.get("stage", 0)) < target_stage:
			enemy.stage = int(enemy.get("stage", 0)) + 1
			enemy.speed = float(enemy.speed) * float(enemy.get("stage_speed_boost", 1.0))
			enemy.defense = maxf(0.0, float(enemy.defense) - float(enemy.get("stage_defense_loss", 0.0)))
			events.append({"type": "stage_break", "x": float(enemy.x), "stage": int(enemy.stage)})
			if bool(enemy.get("boss_core", false)):
				events.append({"type": "boss_phase", "x": float(enemy.x), "boss_id": int(enemy.get("boss_id", 0)), "name": str(enemy.name), "phase": int(enemy.stage) + 1})
	var enrage_threshold := float(enemy.get("enrage_threshold", 0.0))
	if enrage_threshold > 0.0 and health_ratio <= enrage_threshold and not bool(enemy.get("enraged", false)):
		enemy.enraged = true
		enemy.speed = float(enemy.speed) * float(enemy.get("enrage_speed_multiplier", 1.0))
		events.append({"type": "enrage", "x": float(enemy.x), "enemy_id": int(enemy.id)})

func _defense_factor(enemy: Dictionary) -> float:
	return maxf(0.12, 1.0 - float(enemy.defense) / maxf(1.0, float(stats.damage)))

func _front_enemy() -> Dictionary:
	var front: Dictionary = {}
	var best_x := -INF
	for enemy in enemies:
		if not bool(enemy.dead) and float(enemy.x) > best_x:
			best_x = float(enemy.x)
			front = enemy
	return front

func _front_enemy_in_range() -> Dictionary:
	var front := _front_enemy()
	if front.is_empty() or float(front.x) < get_attack_boundary() or float(front.get("grace", 0.0)) > 0.0:
		return {}
	return front

func _kill_enemy(enemy: Dictionary, overkill: float, executed: bool = false) -> void:
	if bool(enemy.dead):
		return
	enemy.dead = true
	var boss_part := bool(enemy.get("boss", false))
	var boss_core := bool(enemy.get("boss_core", false))
	if not boss_part:
		_spawn_fragments(enemy)
	elif not boss_core:
		events.append({"type": "boss_segment_break", "x": float(enemy.x), "boss_id": int(enemy.get("boss_id", 0)), "segment": int(enemy.get("boss_segment", 0))})
	if float(stats.death_explosion_ratio) > 0.0:
		pending_death_explosions.append({"x": float(enemy.x), "damage": float(enemy.max_hp) * float(stats.death_explosion_ratio), "source": "player"})
	if float(enemy.get("death_burst_ratio", 0.0)) > 0.0:
		pending_death_explosions.append({
			"x": float(enemy.x),
			"damage": float(enemy.max_hp) * float(enemy.death_burst_ratio),
			"radius": float(enemy.get("death_burst_radius", 110.0)),
			"source": "unstable",
		})
	if executed and float(stats.execution_explosion_ratio) > 0.0:
		pending_death_explosions.append({
			"x": float(enemy.x),
			"damage": float(enemy.max_hp) * float(stats.execution_explosion_ratio),
			"source": "execution",
		})
		events.append({"type": "execution", "x": float(enemy.x)})
	kills += 1
	if bool(enemy.elite):
		elite_kills += 1
	var previous_multiplier := get_current_multiplier()
	var previous_score := score
	combo_count = combo_count + 1 if combo_remaining > 0.0 else 1
	combo_remaining = float(stats.combo_timeout)
	max_combo = maxi(max_combo, combo_count)
	var base_points := float(points_for_enemy(enemy))
	var multiplier := get_current_multiplier()
	var combo_tier := get_combo_tier()
	var overkill_cap := float(enemy.max_hp) * 2.0
	var limited_overkill := minf(overkill, overkill_cap)
	var overkill_interest := 1.0 + combo_tier * float(stats.overkill_interest_per_tier)
	var overkill_points := limited_overkill * float(stats.overkill_ratio) * overkill_interest
	var bank_cap := maxf(100.0, float(stats.damage) * get_effective_projectiles() * 2.0)
	overkill_bank = minf(bank_cap, overkill_bank + limited_overkill * float(stats.overkill_bank_ratio))
	var living_enemies := enemies.filter(func(candidate: Dictionary) -> bool: return not bool(candidate.dead)).size()
	var living_bonus := 1.0 + living_enemies * float(stats.living_enemy_score_bonus)
	var point_value := (base_points + overkill_points) * float(stats.score_gain) * multiplier * living_bonus
	var points := maxf(1.0, roundf(point_value))
	score += points
	if not is_finite(score):
		score = previous_score + points
	_check_score_rank()
	_check_personal_record()
	_check_high_stakes_unlock(multiplier)
	_check_score_magnitude(previous_score)
	_update_score_theme()
	_check_boss_milestone()
	if overdrive_active_remaining <= 0.0:
		overdrive_charge += float(stats.overdrive_charge_per_kill)
		if overdrive_charge >= OVERDRIVE_THRESHOLD:
			overdrive_charge = 0.0
			overdrive_active_remaining = float(stats.overdrive_duration)
			events.append({"type": "overdrive", "duration": overdrive_active_remaining})
	if multiplier > previous_multiplier and multiplier >= 2.0:
		events.append({
			"type": "combo_tier",
			"previous": previous_multiplier,
			"multiplier": multiplier,
			"factor": multiplier / maxf(0.001, previous_multiplier),
			"combo": combo_count,
		})
		if float(stats.portal_combo_enabled) > 0.0:
			_spawn_portal("combo")
	portal_kill_charge += 1
	var portal_threshold := roundi(float(stats.portal_kill_threshold))
	if portal_threshold > 0 and portal_kill_charge >= portal_threshold:
		portal_kill_charge %= portal_threshold
		for _index in maxi(1, roundi(float(stats.portal_kill_burst))):
			_spawn_portal("kills")
	if bool(enemy.elite) and float(stats.elite_upgrade_interval) > 0.0:
		elite_upgrade_progress += 1
		var elite_interval := maxi(1, roundi(float(stats.elite_upgrade_interval)))
		if elite_upgrade_progress >= elite_interval:
			elite_upgrade_progress %= elite_interval
			_grant_automatic_upgrade("elite")
	if float(stats.combo_upgrade_interval) > 0.0 and next_combo_upgrade > 0 and combo_count >= next_combo_upgrade:
		_grant_automatic_upgrade("sequence")
		next_combo_upgrade += maxi(25, roundi(float(stats.combo_upgrade_interval)))
	_check_heroic_evolutions()
	events.append({
		"type": "kill",
		"x": float(enemy.x),
		"elite": bool(enemy.elite),
		"points": points,
		"combo": combo_count,
		"multiplier": multiplier,
		"kind": str(enemy.get("kind", "marcher")),
		"executed": executed,
		"dangerous": float(enemy.x) >= CORRIDOR_LENGTH * 0.85,
		"overkill": limited_overkill,
	})
	if boss_core:
		_defeat_boss(enemy)

func _defeat_boss(core: Dictionary) -> void:
	if not boss_active or int(core.get("boss_id", 0)) != active_boss_id:
		return
	last_boss_travel = maxf(0.0, float(core.x) - float(core.get("boss_origin_x", active_boss_spawn_x)))
	boss_travel_total += last_boss_travel
	boss_min_travel = minf(boss_min_travel, last_boss_travel)
	for enemy in enemies:
		if int(enemy.get("boss_id", 0)) == active_boss_id:
			enemy.dead = true
	boss_active = false
	bosses_defeated += 1
	boss_multiplier_bonus *= 2.0
	combat_since_draft = 0.0
	var reward_name := "NUCLEO DA ANOMALIA"
	match active_boss_kind:
		"leviathan":
			reward_name = "ECO DIMENSIONAL"
			stats.portal_periodic_enabled = 1.0
			stats.portal_permanent = 1.0
			stats.portal_damage_ratio = maxf(0.2, float(stats.portal_damage_ratio) * 1.35)
			_spawn_portal("boss", true)
		"medusa":
			reward_name = "REDE CATODICA"
			stats.chain = float(stats.chain) + 2.0
			stats.chain_ratio = minf(0.92, float(stats.chain_ratio) + 0.08)
			stats.attack_rate = float(stats.attack_rate) * 1.12
		"eye":
			reward_name = "MIRA DO ABISMO"
			stats.crit_chance = float(stats.crit_chance) + 0.08
			stats.crit_multiplier = float(stats.crit_multiplier) * 1.2
			stats.execute_threshold = float(stats.execute_threshold) + 0.02
		"serpent":
			reward_name = "ESPINHA INFINITA"
			stats.projectiles = float(stats.projectiles) + 1.0
			stats.pierce = float(stats.pierce) + 2.0
			stats.return_enabled = 1.0
			stats.return_damage_ratio = maxf(0.2, float(stats.return_damage_ratio))
	_clamp_stats()
	var previous_score := score
	var reward_points := maxf(10_000.0, float(points_for_enemy(core)) * 10.0 * get_current_multiplier())
	score += reward_points
	if not is_finite(score):
		score = previous_score + maxf(1.0, previous_score * 0.1)
	_check_score_rank()
	_check_personal_record()
	_check_score_magnitude(previous_score)
	_update_score_theme()
	events.append({
		"type": "boss_defeated",
		"boss_id": active_boss_id,
		"kind": active_boss_kind,
		"name": active_boss_name,
		"reward": reward_name,
		"points": reward_points,
		"multiplier": get_current_multiplier(),
		"defeated": bosses_defeated,
		"travel": last_boss_travel,
		"target_travel": active_boss_target_travel,
	})
	events.append({"type": "boss_reward", "reward": reward_name, "kind": active_boss_kind, "multiplier": get_current_multiplier()})
	_check_boss_milestone()

func _check_high_stakes_unlock(multiplier: float = get_current_multiplier()) -> void:
	if high_stakes_unlocked or score < HIGH_STAKES_SCORE or multiplier < HIGH_STAKES_MULTIPLIER:
		return
	high_stakes_unlocked = true
	events.append({"type": "high_stakes_unlocked", "score": score, "multiplier": multiplier})

func _check_score_rank() -> void:
	var reached := -1
	for index in SCORE_RANKS.size():
		if score >= float((SCORE_RANKS[index] as Dictionary).threshold):
			reached = index
		else:
			break
	if reached <= score_rank_index:
		return
	var previous_rank := score_rank_index
	score_rank_index = reached
	var rank: Dictionary = SCORE_RANKS[score_rank_index]
	events.append({"type": "rank_up", "rank": rank.duplicate(true), "index": score_rank_index, "jumps": score_rank_index - previous_rank, "score": score})

func _check_personal_record() -> void:
	var threshold := maxf(1.0e6, previous_best_score)
	if record_broken or score <= threshold:
		return
	record_broken = true
	events.append({"type": "record_broken", "score": score, "previous": previous_best_score})

func _resolve_death_explosions() -> void:
	var safety := 0
	var kills_before := kills
	while not pending_death_explosions.is_empty() and safety < 128:
		safety += 1
		var explosion: Dictionary = pending_death_explosions.pop_front()
		var radius := maxf(float(explosion.get("radius", 72.0)), float(stats.area_radius))
		for enemy in enemies.duplicate():
			if bool(enemy.dead) or float(enemy.get("grace", 0.0)) > 0.0 or float(enemy.x) < get_attack_boundary() or absf(float(enemy.x) - float(explosion.x)) > radius:
				continue
			_apply_secondary_hit(enemy, float(explosion.damage))
		events.append({"type": "death_burst", "x": float(explosion.x), "radius": radius, "source": str(explosion.get("source", "player"))})
	var chain_kills := kills - kills_before
	if chain_kills >= 3:
		events.append({"type": "chain_reaction", "kills": chain_kills})

func _cleanup_dead() -> void:
	enemies = enemies.filter(func(enemy: Dictionary) -> bool: return not bool(enemy.dead))

func _step_enemies(delta: float) -> void:
	var incubators_ready: Array[Dictionary] = []
	for enemy in enemies:
		enemy.grace = maxf(0.0, float(enemy.get("grace", 0.0)) - delta)
		enemy.fusion_cooldown = maxf(0.0, float(enemy.get("fusion_cooldown", 0.0)) - delta)
		var regen_ratio := float(enemy.get("regen_ratio", 0.0))
		if regen_ratio > 0.0 and float(enemy.hp) > 0.0:
			enemy.hp = minf(float(enemy.max_hp), float(enemy.hp) + float(enemy.max_hp) * regen_ratio * delta)
		var incubation_interval := float(enemy.get("incubation_interval", 0.0))
		if incubation_interval > 0.0 and int(enemy.get("incubation_count", 0)) < int(enemy.get("incubation_limit", 0)):
			enemy.incubation_timer = float(enemy.get("incubation_timer", incubation_interval)) - delta
			if float(enemy.incubation_timer) <= 0.0:
				enemy.incubation_timer += incubation_interval
				enemy.incubation_count = int(enemy.get("incubation_count", 0)) + 1
				incubators_ready.append(enemy)
		enemy.x = float(enemy.x) + float(enemy.speed) * delta
		if float(enemy.x) >= CORRIDOR_LENGTH:
			defeat_enemy_name = str(enemy.name)
			state = "game_over"
			events.append({"type": "game_over", "enemy": defeat_enemy_name})
			return
	for incubator in incubators_ready:
		if not bool(incubator.dead):
			_spawn_brood(incubator)
	_step_fusions()
	_cleanup_dead()

func _step_fusions() -> void:
	var fusion_data: Dictionary = enemy_data.get("fusion", {})
	if current_level < int(fusion_data.get("unlock_level", 999)):
		return
	var distance_limit := float(fusion_data.get("distance", 14.0))
	var max_rank := int(fusion_data.get("max_rank", 2))
	for left_index in enemies.size():
		var left: Dictionary = enemies[left_index]
		if bool(left.dead) or bool(left.get("boss", false)) or float(left.get("grace", 0.0)) > 0.0 or float(left.get("fusion_cooldown", 0.0)) > 0.0:
			continue
		if str(left.kind) in ["fragment", "brood"] or int(left.get("fusion_rank", 0)) >= max_rank:
			continue
		for right_index in range(left_index + 1, enemies.size()):
			var right: Dictionary = enemies[right_index]
			if bool(right.dead) or bool(right.get("boss", false)) or str(right.kind) != str(left.kind) or bool(right.elite) != bool(left.elite):
				continue
			if float(right.get("grace", 0.0)) > 0.0 or float(right.get("fusion_cooldown", 0.0)) > 0.0 or int(right.get("fusion_rank", 0)) >= max_rank:
				continue
			if absf(float(left.x) - float(right.x)) > distance_limit:
				continue
			_fuse_enemies(left, right, fusion_data)
			return

func _fuse_enemies(first: Dictionary, second: Dictionary, fusion_data: Dictionary) -> void:
	var survivor := first if float(first.x) >= float(second.x) else second
	var consumed := second if survivor == first else first
	var health_multiplier := float(fusion_data.get("health_multiplier", 1.12))
	survivor.max_hp = (float(survivor.max_hp) + float(consumed.max_hp)) * health_multiplier
	survivor.hp = minf(float(survivor.max_hp), (float(survivor.hp) + float(consumed.hp)) * health_multiplier)
	survivor.max_shield = float(survivor.get("max_shield", 0.0)) + float(consumed.get("max_shield", 0.0))
	survivor.shield = float(survivor.get("shield", 0.0)) + float(consumed.get("shield", 0.0))
	survivor.defense = maxf(float(survivor.defense), float(consumed.defense)) + float(fusion_data.get("defense_bonus", 1.2))
	survivor.speed = minf(float(survivor.speed), float(consumed.speed)) * float(fusion_data.get("speed_multiplier", 0.94))
	survivor.points_multiplier = float(survivor.get("points_multiplier", 1.0)) * 1.65
	survivor.fusion_rank = maxi(int(survivor.get("fusion_rank", 0)), int(consumed.get("fusion_rank", 0))) + 1
	survivor.fusion_cooldown = float(fusion_data.get("cooldown", 1.5))
	survivor.name = "%s FUNDIDO" % str(survivor.name)
	consumed.dead = true
	events.append({"type": "fusion", "x": float(survivor.x), "rank": int(survivor.fusion_rank), "kind": str(survivor.kind)})

func _grant_automatic_upgrade(source: String) -> void:
	var candidates: Array[Dictionary] = []
	var lowest_level := INF
	for card_id in levels:
		var card: Dictionary = catalog.get_card(str(card_id))
		if card.is_empty() or str(card.get("rarity", "common")) == "heroic" or bool(card.get("high_stakes", false)):
			continue
		lowest_level = minf(lowest_level, int(levels[card_id]))
	for card_id in levels:
		var card: Dictionary = catalog.get_card(str(card_id))
		if card.is_empty() or str(card.get("rarity", "common")) == "heroic" or bool(card.get("high_stakes", false)):
			continue
		if int(levels[card_id]) <= int(lowest_level) + 1:
			candidates.append(card)
	if candidates.is_empty():
		return
	var selected: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
	_apply_card(selected)
	automatic_upgrades += 1
	events.append({"type": "auto_upgrade", "source": source, "card": selected.duplicate(true), "level": int(levels[selected.id]), "total": automatic_upgrades})

func _check_heroic_draft() -> void:
	if boss_pending or boss_active or heroic_cards_chosen.size() >= HEROIC_LIMIT or heroic_draft_cooldown > 0.0 or combat_since_draft < DRAFT_INTERVAL_NORMAL:
		return
	var candidates := _eligible_heroics()
	if candidates.size() < 3:
		return
	draft_kind = "heroic"
	offers = catalog.draw_heroic_offer(candidates, rng)
	if offers.size() < 3:
		draft_kind = "normal"
		return
	state = "draft"
	combat_since_draft = 0.0
	events.append({"type": "draft", "starter": false, "kind": "heroic", "offers": offers.duplicate(true)})

func _eligible_heroics() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card in catalog.get_heroic_cards():
		if heroic_cards_chosen.has(str(card.id)) or not _heroic_requirements_met(card):
			continue
		result.append(card)
	return result

func _heroic_requirements_met(card: Dictionary) -> bool:
	var requirement: Dictionary = card.get("requirements", {})
	if cards_chosen < int(requirement.get("min_cards", 0)):
		return false
	if score < int(requirement.get("min_score", 0)):
		return false
	if kills < int(requirement.get("min_kills", 0)):
		return false
	if max_combo < int(requirement.get("min_combo", 0)):
		return false
	if float(stats.chain) < float(requirement.get("min_chain", 0.0)):
		return false
	if float(stats.risk_spawn_multiplier) < float(requirement.get("min_risk", 1.0)):
		return false
	var requires_any: Array = requirement.get("requires_any", [])
	if not requires_any.is_empty() and not requires_any.any(func(card_id) -> bool: return int(levels.get(str(card_id), 0)) > 0):
		return false
	return true

func _check_heroic_evolutions() -> void:
	for card_id in heroic_cards_chosen:
		if bool(heroic_evolved.get(card_id, false)):
			continue
		if kills - int(heroic_kill_baselines.get(card_id, kills)) < HEROIC_EVOLUTION_KILLS:
			continue
		var card: Dictionary = catalog.get_card(card_id)
		var evolution: Dictionary = card.get("heroic_evolution", {})
		if evolution.is_empty():
			continue
		_apply_effects(evolution.get("effects", []))
		_clamp_stats()
		heroic_evolved[card_id] = true
		card_evolutions[card_id] = 2
		if float(stats.portal_permanent) > 0.0:
			_ensure_permanent_portals(8)
		if float(stats.mirror_permanent) > 0.0:
			_ensure_permanent_mirrors(6)
		events.append({
			"type": "heroic_evolution",
			"card": card.duplicate(true),
			"title": str(evolution.get("title", "FORMA HEROICA ABSOLUTA")),
			"description": str(evolution.get("description", "A regra foi reescrita.")),
		})

func _check_score_milestone() -> void:
	if state != "combat":
		return
	var safety := 0
	while score >= next_card_score and safety < 128:
		safety += 1
		earned_cards += 1
		pending_card_choices += 1
		next_card_score += _card_gap(earned_cards)
	if boss_pending or boss_active:
		return
	var required_interval := DRAFT_INTERVAL_FIRST
	if cards_chosen > 1:
		required_interval = DRAFT_INTERVAL_LATE if get_current_multiplier() >= 64.0 else DRAFT_INTERVAL_NORMAL
	if pending_card_choices <= 0 or combat_since_draft < required_interval:
		return
	pending_card_choices -= 1
	combat_since_draft = 0.0
	_open_draft(false)

func _update_score_theme() -> void:
	var next_stage := score_theme_stage
	while next_stage + 1 < SCORE_THEME_THRESHOLDS.size() and score >= int(SCORE_THEME_THRESHOLDS[next_stage + 1]):
		next_stage += 1
	if next_stage == score_theme_stage:
		return
	var previous_stage := score_theme_stage
	score_theme_stage = next_stage
	events.append({"type": "theme_shift", "stage": score_theme_stage, "jumps": score_theme_stage - previous_stage, "score": score})

func _check_score_magnitude(previous_score: float) -> void:
	var previous_stage := _score_magnitude_stage(previous_score)
	var current_stage := _score_magnitude_stage(score)
	if current_stage <= previous_stage:
		return
	score_magnitude_stage = current_stage
	events.append({
		"type": "score_overflow",
		"stage": score_magnitude_stage,
		"jumps": score_magnitude_stage - previous_stage,
		"score": score,
	})

func _score_magnitude_stage(value: float) -> int:
	var stage := 0
	for current_threshold in SCORE_MAGNITUDE_THRESHOLDS:
		if value >= float(current_threshold):
			stage += 1
		else:
			break
	return stage

func format_score(value: float) -> String:
	var sign := "-" if value < 0.0 else ""
	var absolute := absf(value)
	if absolute < 1_000_000_000_000_000.0:
		return sign + _format_grouped_integer(roundi(absolute))
	var scaled := absolute
	var suffix_index := -1
	while scaled >= 1000.0 and suffix_index + 1 < SCORE_SUFFIXES.size():
		scaled /= 1000.0
		suffix_index += 1
	if scaled >= 1000.0:
		return _format_scientific(absolute, sign)
	if suffix_index >= 0 and suffix_index < SCORE_SUFFIXES.size():
		return "%s%.2f %s" % [sign, scaled, SCORE_SUFFIXES[suffix_index]]
	return _format_scientific(absolute, sign)

func _format_scientific(absolute: float, sign: String = "") -> String:
	if absolute <= 0.0:
		return "0"
	var exponent := floori(log(absolute) / log(10.0))
	var mantissa := absolute / pow(10.0, exponent)
	var exponent_sign := "+" if exponent >= 0 else ""
	return "%s%.2f e%s%d" % [sign, mantissa, exponent_sign, exponent]

func _format_grouped_integer(value: int) -> String:
	var source := str(absi(value))
	var result := ""
	for index in source.length():
		if index > 0 and (source.length() - index) % 3 == 0:
			result += "."
		result += source[index]
	return ("-" if value < 0 else "") + result

func _card_gap(index: int) -> float:
	return maxf(1.0, CARD_GAP_BASE * pow(1.62, index) * float(stats.card_gap_multiplier))
