extends RefCounted

const CORRIDOR_LENGTH := 1000.0
const MAX_WEAPON_RANGE := 900.0
const MAX_ACTIVE_CREATURES := 180
const ASSAULT_LIMIT := 420.0
const FIRST_PURCHASE_COST := 25.0
const SAFE_FLOAT_LIMIT := 1.0e250

const BASE_CREATURE_STATS := {
	"hp_multiplier": 1.0,
	"speed_multiplier": 1.0,
	"spawn_multiplier": 1.0,
	"shield_ratio": 0.0,
	"shield_income_ratio": 0.0,
	"defense": 0.0,
	"regen_ratio": 0.0,
	"biomass_multiplier": 1.0,
	"distance_income_multiplier": 1.0,
	"death_growth_per_death": 0.0,
	"phase_hits": 0.0,
	"split_count": 0.0,
	"fragment_hp_ratio": 0.22,
	"midpoint_duplication": 0.0,
	"midpoint_child_ratio": 0.38,
	"incubation_count": 0.0,
	"incubation_interval": 5.2,
	"fusion_threshold": 0.0,
	"fusion_multiplier": 1.0,
	"portal_spawn_chance": 0.0,
	"portal_spawn_x": 350.0,
	"ghost_range_multiplier": 1.0,
	"ghost_damage_multiplier": 1.0,
	"ghost_rate_multiplier": 1.0,
	"near_breach_bonus": 1.0,
	"near_breach_evolution": 1.0,
	"nemesis_interval": 0.0,
	"nemesis_hp_multiplier": 1.0,
	"nemesis_death_absorption": 0.0,
	"revive_chance": 0.0,
	"ghost_construct_hijack": 0.0,
}

var catalog
var ghost: Dictionary = {}
var rng := RandomNumberGenerator.new()
var state := "draft"
var stats: Dictionary = {}
var creature_stats: Dictionary = {}
var levels: Dictionary = {}
var offers: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var events: Array[Dictionary] = []
var portals: Array[Dictionary] = []
var mirrors: Array[Dictionary] = []

var elapsed := 0.0
var current_level := 1
var cards_chosen := 0
var combo_count := 0
var score := 0.0
var biomass := 0.0
var total_biomass := 0.0
var next_purchase_cost := FIRST_PURCHASE_COST
var purchase_cooldown := 0.0
var spawn_timer := 0.0
var attack_timer := 0.0
var plasma_timer := 0.0
var orbital_timer := 0.0
var temporal_timer := 0.0
var fusion_timer := 0.0
var next_enemy_id := 1
var shot_serial := 0
var deaths := 0
var nemeses_spawned := 0
var max_active := 0
var max_progress := 0.0
var total_damage_absorbed := 0.0
var total_lost_hp := 0.0
var invasion_won := false
var defeat_reason := ""
var score_theme_stage := 4
var overdrive_active_remaining := 0.0
var boss_active := false
var boss_pending := false
var apex_cards := 0
var close_evolution_count := 0
var defense_dps := 500.0
var pending_spawns: Array[Dictionary] = []

func _init(catalog_value = null, ghost_snapshot: Dictionary = {}, seed_value: int = 1) -> void:
	catalog = catalog_value
	ghost = ghost_snapshot.duplicate(true)
	reset(seed_value)

func reset(seed_value: int = 1) -> void:
	rng.seed = seed_value
	state = "draft"
	stats = _ghost_stats()
	creature_stats = BASE_CREATURE_STATS.duplicate(true)
	levels.clear()
	offers.clear()
	enemies.clear()
	events.clear()
	portals.clear()
	mirrors.clear()
	elapsed = 0.0
	current_level = 1
	cards_chosen = 0
	combo_count = 0
	score = 0.0
	biomass = FIRST_PURCHASE_COST
	total_biomass = FIRST_PURCHASE_COST
	next_purchase_cost = FIRST_PURCHASE_COST
	purchase_cooldown = 0.0
	spawn_timer = 0.0
	attack_timer = 0.0
	plasma_timer = 2.5
	orbital_timer = 4.0
	temporal_timer = 7.0
	fusion_timer = 0.0
	next_enemy_id = 1
	shot_serial = 0
	deaths = 0
	nemeses_spawned = 0
	max_active = 0
	max_progress = 0.0
	total_damage_absorbed = 0.0
	total_lost_hp = 0.0
	invasion_won = false
	defeat_reason = ""
	score_theme_stage = 4
	overdrive_active_remaining = 0.0
	apex_cards = 0
	close_evolution_count = 0
	pending_spawns.clear()
	defense_dps = _normalized_ghost_dps()
	_build_ghost_constructs()
	_open_shop(true)

func is_invasion_mode() -> bool:
	return true

func step(delta: float) -> void:
	if state != "combat" or delta <= 0.0:
		return
	elapsed += delta
	current_level = floori(elapsed / 20.0) + 1
	purchase_cooldown = maxf(0.0, purchase_cooldown - delta)
	overdrive_active_remaining = maxf(0.0, overdrive_active_remaining - delta)
	_step_spawning(delta)
	_step_creatures(delta)
	if state != "combat":
		return
	_step_ghost_attack(delta)
	_step_ghost_powers(delta)
	_step_fusion(delta)
	_flush_pending_spawns()
	_cleanup_dead()
	max_active = maxi(max_active, enemies.size())
	combo_count = enemies.size()
	score = total_biomass
	score_theme_stage = mini(4, cards_chosen / 3)
	if elapsed >= ASSAULT_LIMIT:
		state = "game_over"
		defeat_reason = "O FANTASMA RESISTIU POR SETE MINUTOS"
		events.append({"type": "invasion_failed", "reason": defeat_reason})
	elif biomass >= next_purchase_cost and purchase_cooldown <= 0.0:
		_open_shop(false)

func select_offer(index: int) -> bool:
	if state != "draft" or index < 0 or index >= offers.size() or biomass < next_purchase_cost:
		return false
	var card: Dictionary = offers[index]
	biomass -= next_purchase_cost
	_apply_card(card)
	cards_chosen += 1
	if str(card.get("rarity", "common")) == "apex":
		apex_cards += 1
	state = "combat"
	purchase_cooldown = 6.0
	next_purchase_cost = _purchase_cost(cards_chosen)
	events.append({"type": "card", "card": card.duplicate(true), "level": int(levels.get(str(card.id), 1)), "draft_kind": "invasion"})
	return true

func drain_events() -> Array[Dictionary]:
	var result := events.duplicate(true)
	events.clear()
	return result

func get_progress_to_card() -> float:
	return clampf(biomass / maxf(1.0, next_purchase_cost), 0.0, 1.0)

func get_purchase_progress() -> float:
	return get_progress_to_card()

func get_attack_boundary() -> float:
	var range := clampf(float(stats.get("weapon_range", 540.0)) * float(creature_stats.ghost_range_multiplier), 180.0, MAX_WEAPON_RANGE)
	return CORRIDOR_LENGTH - range

func get_visual_tier() -> int:
	return 4

func get_overdrive_progress() -> float:
	return clampf(enemies.size() / 80.0, 0.0, 1.0)

func get_heroic_count() -> int:
	return apex_cards

func get_danger_ratio() -> float:
	return clampf(max_progress / CORRIDOR_LENGTH, 0.0, 1.0)

func get_ghost_name() -> String:
	return str(ghost.get("name", "FANTASMA TRANSFINITO"))

func get_ghost_score() -> float:
	return float(ghost.get("score", 0.0))

func get_ghost_offense() -> float:
	return float(ghost.get("offense", 0.0))

func get_ghost_adaptation() -> float:
	return minf(1.0e18, pow(2.4, cards_chosen))

func get_time_remaining() -> float:
	return maxf(0.0, ASSAULT_LIMIT - elapsed)

func get_swarm_summary() -> Dictionary:
	return {
		"hp": float(creature_stats.hp_multiplier) * _death_growth_factor(),
		"speed": float(creature_stats.speed_multiplier),
		"quantity": float(creature_stats.spawn_multiplier),
		"shield": float(creature_stats.shield_ratio),
		"growth": float(creature_stats.death_growth_per_death),
		"phase": int(creature_stats.phase_hits),
		"nemesis": nemeses_spawned,
	}

func get_build_summary(limit: int = 6) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card_id in levels:
		var card: Dictionary = catalog.get_card(str(card_id))
		if not card.is_empty():
			result.append({"id": str(card_id), "name": str(card.name), "level": int(levels[card_id])})
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return int(left.level) > int(right.level))
	return result.slice(0, mini(limit, result.size()))

func format_score(value: float) -> String:
	var absolute := absf(value)
	if absolute < 1_000_000.0:
		return _group_integer(roundi(absolute))
	if absolute <= 0.0:
		return "0"
	var exponent := floori(log(absolute) / log(10.0))
	var mantissa := absolute / pow(10.0, exponent)
	return "%.2f e+%d" % [mantissa, exponent]

func _open_shop(starter: bool) -> void:
	state = "draft"
	offers = catalog.draw_offer(levels, rng, cards_chosen, starter)
	for card in offers:
		card["cost"] = next_purchase_cost
	events.append({"type": "draft", "starter": starter, "kind": "invasion", "offers": offers.duplicate(true), "cost": next_purchase_cost})

func _apply_card(card: Dictionary) -> void:
	var card_id := str(card.id)
	levels[card_id] = int(levels.get(card_id, 0)) + 1
	for effect in card.get("effects", []):
		var stat := str(effect.get("stat", ""))
		if not creature_stats.has(stat):
			continue
		var value := float(effect.get("value", 0.0))
		match str(effect.get("op", "add")):
			"multiply": creature_stats[stat] = _safe_product(float(creature_stats[stat]), value)
			"set": creature_stats[stat] = value
			_: creature_stats[stat] = minf(SAFE_FLOAT_LIMIT, float(creature_stats[stat]) + value)
	_clamp_creature_stats()
	if float(creature_stats.ghost_construct_hijack) > 0.0 and (not portals.is_empty() or not mirrors.is_empty()):
		portals.clear()
		mirrors.clear()
		events.append({"type": "ghost_construct_hijack"})
	if int(levels[card_id]) in [3, 6]:
		creature_stats.hp_multiplier = _safe_product(float(creature_stats.hp_multiplier), 2.0 if int(levels[card_id]) == 3 else 5.0)
		creature_stats.biomass_multiplier = _safe_product(float(creature_stats.biomass_multiplier), 1.5)
		events.append({"type": "invasion_evolution", "card": card.duplicate(true), "level": int(levels[card_id])})

func _step_spawning(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer > 0.0 or enemies.size() >= MAX_ACTIVE_CREATURES:
		return
	var swarm := maxf(0.25, float(creature_stats.spawn_multiplier))
	var batch := mini(12, maxi(1, floori(swarm)))
	var available := mini(batch, MAX_ACTIVE_CREATURES - enemies.size())
	var overflow_mass := maxf(1.0, swarm / maxf(1.0, batch))
	for index in available:
		var creature := _make_creature(0.0, overflow_mass, false)
		if rng.randf() < float(creature_stats.portal_spawn_chance):
			creature.x = clampf(float(creature_stats.portal_spawn_x) + rng.randf_range(-28.0, 28.0), 0.0, 820.0)
			events.append({"type": "invasion_portal", "x": creature.x})
		enemies.append(creature)
	spawn_timer = maxf(0.08, 1.15 / pow(maxf(1.0, swarm / maxf(1.0, batch)), 0.35))

func _make_creature(x_value: float, mass: float = 1.0, fragment: bool = false) -> Dictionary:
	var hp := _safe_product(defense_dps * 0.08, float(creature_stats.hp_multiplier))
	hp = _safe_product(hp, pow(maxf(1.0, mass), 0.72))
	hp = _safe_product(hp, _death_growth_factor())
	if fragment:
		hp = _safe_product(hp, clampf(float(creature_stats.fragment_hp_ratio), 0.08, 1.5))
	var shield := _safe_product(hp, float(creature_stats.shield_ratio))
	var kind := "fragment" if fragment else _choose_creature_kind()
	var creature := {
		"id": next_enemy_id,
		"kind": kind,
		"name": "FRAGMENTO INVASOR" if fragment else "ORGANISMO DE RUPTURA",
		"color": _creature_color(kind),
		"x": x_value,
		"hp": hp,
		"max_hp": hp,
		"shield": shield,
		"max_shield": shield,
		"defense": float(creature_stats.defense),
		"speed": clampf(72.0 * float(creature_stats.speed_multiplier) * rng.randf_range(0.92, 1.08), 12.0, 360.0),
		"base_speed": 72.0 * float(creature_stats.speed_multiplier),
		"armor_plates": 0,
		"max_armor_plates": 0,
		"armor_plate_hp": 0.0,
		"armor_plate_max": 0.0,
		"phase_hits": maxi(0, roundi(float(creature_stats.phase_hits))),
		"midpoint_done": false,
		"incubation_left": maxi(0, roundi(float(creature_stats.incubation_count))) if kind == "incubator" else 0,
		"incubation_timer": maxf(0.6, float(creature_stats.incubation_interval)),
		"near_breach_called": false,
		"close_evolved": false,
		"revived": false,
		"fragment": fragment,
		"elite": false,
		"fusion_rank": 0,
		"enraged": false,
		"dead": false,
		"grace": 0.22,
	}
	next_enemy_id += 1
	return creature

func _choose_creature_kind() -> String:
	if float(creature_stats.incubation_count) > 0.0 and next_enemy_id % 7 == 0:
		return "incubator"
	if float(creature_stats.split_count) > 0.0 and next_enemy_id % 5 == 0:
		return "splitter"
	if float(creature_stats.shield_ratio) > 0.0 and next_enemy_id % 4 == 0:
		return "shielded"
	if float(creature_stats.regen_ratio) > 0.0 and next_enemy_id % 6 == 0:
		return "regenerator"
	return "marcher"

func _step_creatures(delta: float) -> void:
	for creature in enemies:
		if bool(creature.dead):
			continue
		creature.grace = maxf(0.0, float(creature.grace) - delta)
		if float(creature_stats.regen_ratio) > 0.0:
			creature.hp = minf(float(creature.max_hp), float(creature.hp) + float(creature.max_hp) * float(creature_stats.regen_ratio) * delta)
		var movement := float(creature.speed) * delta
		creature.x = float(creature.x) + movement
		max_progress = maxf(max_progress, float(creature.x))
		_gain_biomass(movement / CORRIDOR_LENGTH * (0.8 + float(creature.x) / CORRIDOR_LENGTH) * float(creature_stats.distance_income_multiplier), false)
		if not bool(creature.midpoint_done) and float(creature.x) >= 500.0 and int(creature_stats.midpoint_duplication) > 0:
			creature.midpoint_done = true
			var duplicate_count := mini(8, maxi(1, roundi(float(creature_stats.midpoint_duplication))))
			for index in duplicate_count:
				var child := _make_creature(float(creature.x) - 12.0 - index * 7.0, 1.0, bool(creature.fragment))
				child.hp = _safe_product(float(creature.hp), clampf(float(creature_stats.midpoint_child_ratio), 0.12, 1.5))
				child.max_hp = child.hp
				child.midpoint_done = int(creature_stats.midpoint_duplication) <= 1
				pending_spawns.append(child)
			events.append({"type": "invasion_duplicate", "x": float(creature.x), "count": duplicate_count})
		if int(creature.incubation_left) > 0:
			creature.incubation_timer = float(creature.incubation_timer) - delta
			if float(creature.incubation_timer) <= 0.0:
				creature.incubation_left = int(creature.incubation_left) - 1
				creature.incubation_timer = maxf(0.6, float(creature_stats.incubation_interval))
				pending_spawns.append(_make_creature(maxf(0.0, float(creature.x) - 24.0), 0.7, true))
				events.append({"type": "incubate", "x": float(creature.x)})
		if not bool(creature.near_breach_called) and float(creature.x) >= 850.0:
			creature.near_breach_called = true
			_gain_biomass(8.0 * float(creature_stats.near_breach_bonus), true)
			events.append({"type": "near_breach", "x": float(creature.x), "distance": CORRIDOR_LENGTH - float(creature.x)})
		if not bool(creature.close_evolved) and float(creature.x) >= 900.0 and float(creature_stats.near_breach_evolution) > 1.0:
			creature.close_evolved = true
			_trigger_close_evolution()
		if float(creature.x) >= CORRIDOR_LENGTH:
			invasion_won = true
			state = "game_over"
			defeat_reason = "%s FOI ROMPIDO" % get_ghost_name()
			events.append({"type": "invasion_success", "creature": str(creature.name), "time": elapsed})
			return

func _step_ghost_attack(delta: float) -> void:
	attack_timer -= delta
	var rate := clampf(float(stats.get("attack_rate", 2.6)) * float(creature_stats.ghost_rate_multiplier), 0.4, 30.0)
	var safety := 0
	while attack_timer <= 0.0 and safety < 32:
		safety += 1
		var targets := _targets_in_range()
		if targets.is_empty():
			attack_timer = 0.04
			return
		var target_count := _ghost_target_count()
		var selected := targets.slice(0, mini(target_count, targets.size()))
		var raw_damage := defense_dps / rate * float(creature_stats.ghost_damage_multiplier) * get_ghost_adaptation()
		var critical := rng.randf() < clampf(float(stats.get("crit_chance", 0.05)), 0.0, 1.0)
		if critical:
			raw_damage = _safe_product(raw_damage, float(stats.get("crit_multiplier", 1.75)))
		var chain_targets: Array[float] = []
		var target_x := float(selected[0].x)
		for index in selected.size():
			var target: Dictionary = selected[index]
			var falloff := pow(0.78, index)
			_apply_ghost_damage(target, raw_damage * falloff, "shot")
			if index > 0:
				chain_targets.append(float(target.x))
		shot_serial += 1
		events.append({
			"type": "shot",
			"serial": shot_serial,
			"target_x": target_x,
			"chain_targets": chain_targets,
			"bullets": maxi(1, roundi(float(stats.get("projectiles", 1.0)) * rate)),
			"projectiles": maxi(1, roundi(float(stats.get("projectiles", 1.0)))),
			"damage": raw_damage,
			"attack_rate": rate,
			"critical": critical,
			"railgun": levels.has("railgun_protocol"),
			"explosive": float(stats.get("area_ratio", 0.0)) > 0.0,
			"portal_shots": _construct_shots(portals, target_x),
			"mirror_shots": _mirror_shots(target_x),
		})
		attack_timer += 1.0 / rate

func _step_ghost_powers(delta: float) -> void:
	if float(stats.get("plasma_enabled", 0.0)) > 0.0:
		plasma_timer -= delta
		if plasma_timer <= 0.0:
			var raw := defense_dps * 1.8 * float(creature_stats.ghost_damage_multiplier) * get_ghost_adaptation()
			for creature in enemies:
				if not bool(creature.dead):
					_apply_ghost_damage(creature, raw, "plasma")
			events.append({"type": "plasma_beam", "damage": raw})
			plasma_timer = clampf(float(stats.get("plasma_cooldown", 14.0)), 4.0, 18.0)
	if float(stats.get("orbital_enabled", 0.0)) > 0.0:
		orbital_timer -= delta
		if orbital_timer <= 0.0:
			var target := _highest_durability_creature()
			if not target.is_empty():
				var raw := defense_dps * 3.2 * float(creature_stats.ghost_damage_multiplier) * get_ghost_adaptation()
				_apply_ghost_damage(target, raw, "orbital")
				events.append({"type": "orbital_strike", "x": float(target.x), "radius": 135.0, "damage": raw})
			orbital_timer = clampf(float(stats.get("orbital_cooldown", 12.0)), 4.0, 16.0)
	if float(stats.get("temporal_enabled", 0.0)) > 0.0:
		temporal_timer -= delta
		if temporal_timer <= 0.0:
			for creature in enemies:
				if not bool(creature.dead):
					creature.x = maxf(0.0, float(creature.x) - clampf(float(stats.get("temporal_rewind", 120.0)), 50.0, 180.0))
			events.append({"type": "temporal_reversal"})
			temporal_timer = clampf(float(stats.get("temporal_cooldown", 20.0)), 7.0, 24.0)

func _apply_ghost_damage(creature: Dictionary, raw_damage: float, source: String) -> void:
	if bool(creature.dead) or float(creature.grace) > 0.0:
		return
	if int(creature.phase_hits) > 0:
		creature.phase_hits = int(creature.phase_hits) - 1
		events.append({"type": "phase_dodge", "x": float(creature.x), "remaining": int(creature.phase_hits)})
		return
	var remaining := maxf(0.0, raw_damage)
	var absorbed := 0.0
	if float(creature.shield) > 0.0:
		var shield_before := float(creature.shield)
		var shield_damage := minf(shield_before, remaining)
		creature.shield = shield_before - shield_damage
		remaining -= shield_damage
		absorbed += shield_damage
		if shield_before > 0.0 and float(creature.shield) <= 0.0:
			_gain_biomass(shield_damage / maxf(1.0, defense_dps) * float(creature_stats.shield_income_ratio), false)
			events.append({"type": "shield_break", "x": float(creature.x)})
	if remaining > 0.0:
		var effective := remaining / (1.0 + maxf(0.0, float(creature.defense)))
		var hp_before := float(creature.hp)
		creature.hp = hp_before - effective
		absorbed += minf(hp_before, effective)
	total_damage_absorbed = minf(SAFE_FLOAT_LIMIT, total_damage_absorbed + absorbed)
	var advance_ratio := clampf(float(creature.x) / CORRIDOR_LENGTH, 0.0, 1.0)
	_gain_biomass(absorbed / maxf(1.0, defense_dps * 3.0) * (0.08 + advance_ratio * advance_ratio), false)
	var execute_threshold := clampf(float(stats.get("execute_threshold", 0.0)), 0.0, 0.75)
	if float(creature.hp) > 0.0 and float(creature.hp) / maxf(1.0, float(creature.max_hp)) <= execute_threshold:
		creature.hp = 0.0
		events.append({"type": "execution", "x": float(creature.x)})
	if float(creature.hp) <= 0.0:
		_kill_creature(creature, source)

func _kill_creature(creature: Dictionary, source: String) -> void:
	if bool(creature.dead):
		return
	creature.dead = true
	deaths += 1
	total_lost_hp = minf(SAFE_FLOAT_LIMIT, total_lost_hp + float(creature.max_hp))
	var distance_ratio := clampf(float(creature.x) / CORRIDOR_LENGTH, 0.0, 1.0)
	var reward := (0.35 + distance_ratio * distance_ratio * 16.0) * (float(creature_stats.near_breach_bonus) if distance_ratio >= 0.85 else 1.0)
	_gain_biomass(reward, distance_ratio >= 0.85)
	events.append({"type": "kill", "x": float(creature.x), "elite": bool(creature.elite), "dangerous": distance_ratio >= 0.85, "points": reward, "source": source})
	if distance_ratio >= 0.85:
		events.append({"type": "near_breach_kill", "x": float(creature.x), "distance": CORRIDOR_LENGTH - float(creature.x)})
	if not bool(creature.fragment):
		for index in mini(8, maxi(0, roundi(float(creature_stats.split_count)))):
			pending_spawns.append(_make_creature(maxf(0.0, float(creature.x) - index * 6.0), 1.0, true))
	if not bool(creature.revived) and rng.randf() < clampf(float(creature_stats.revive_chance), 0.0, 0.85):
		var revived := _make_creature(float(creature.x), 1.0, bool(creature.fragment))
		revived.hp = float(revived.max_hp) * 0.45
		revived.revived = true
		pending_spawns.append(revived)
		events.append({"type": "invasion_revive", "x": float(creature.x)})
	_maybe_spawn_nemesis(float(creature.x))

func _maybe_spawn_nemesis(x_value: float) -> void:
	var interval := maxi(0, roundi(float(creature_stats.nemesis_interval)))
	if interval <= 0 or deaths % interval != 0:
		return
	var nemesis := _make_creature(maxf(0.0, x_value - 30.0), 1.0, false)
	var absorption := total_lost_hp * 0.08 if float(creature_stats.nemesis_death_absorption) > 0.0 else 0.0
	var nemesis_hp := maxf(_safe_product(float(nemesis.max_hp), float(creature_stats.nemesis_hp_multiplier)), absorption)
	nemesis.hp = nemesis_hp
	nemesis.max_hp = nemesis_hp
	nemesis.shield = nemesis_hp * float(creature_stats.shield_ratio)
	nemesis.max_shield = nemesis.shield
	nemesis.kind = "colossus"
	nemesis.name = "NEMESIS DE CADAVERES"
	nemesis.color = "#FF3E66"
	nemesis.elite = true
	nemesis.fusion_rank = 3
	nemesis.speed = maxf(28.0, float(nemesis.speed) * 0.72)
	pending_spawns.append(nemesis)
	nemeses_spawned += 1
	events.append({"type": "invasion_nemesis", "x": float(nemesis.x), "hp": nemesis_hp, "count": nemeses_spawned})

func _step_fusion(delta: float) -> void:
	var threshold := maxi(0, roundi(float(creature_stats.fusion_threshold)))
	if threshold <= 1:
		return
	fusion_timer -= delta
	if fusion_timer > 0.0:
		return
	var candidates: Array[Dictionary] = []
	for creature in enemies:
		if not bool(creature.dead) and not bool(creature.elite):
			candidates.append(creature)
	if candidates.size() < threshold:
		return
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.x) > float(right.x))
	var hp_sum := 0.0
	var x_value := float(candidates[0].x)
	for index in threshold:
		hp_sum = minf(SAFE_FLOAT_LIMIT, hp_sum + float(candidates[index].hp) + float(candidates[index].shield))
		candidates[index].dead = true
	var fusion := _make_creature(x_value, 1.0, false)
	fusion.max_hp = _safe_product(hp_sum, maxf(1.0, float(creature_stats.fusion_multiplier)))
	fusion.hp = fusion.max_hp
	fusion.kind = "colossus"
	fusion.name = "COLOSSO DE MIL CORPOS"
	fusion.color = "#D77BFF"
	fusion.elite = true
	fusion.fusion_rank = 2
	pending_spawns.append(fusion)
	fusion_timer = 2.4
	events.append({"type": "fusion", "x": x_value, "rank": 2})

func _trigger_close_evolution() -> void:
	close_evolution_count += 1
	var factor := maxf(1.0, float(creature_stats.near_breach_evolution))
	creature_stats.hp_multiplier = _safe_product(float(creature_stats.hp_multiplier), factor)
	creature_stats.speed_multiplier = minf(12.0, float(creature_stats.speed_multiplier) * factor)
	events.append({"type": "close_evolution", "factor": factor, "count": close_evolution_count})

func _gain_biomass(base_value: float, _dangerous: bool) -> void:
	var gain := _safe_product(maxf(0.0, base_value), float(creature_stats.biomass_multiplier))
	biomass = minf(SAFE_FLOAT_LIMIT, biomass + gain)
	total_biomass = minf(SAFE_FLOAT_LIMIT, total_biomass + gain)

func _targets_in_range() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var boundary := get_attack_boundary()
	for creature in enemies:
		if not bool(creature.dead) and float(creature.x) >= boundary:
			result.append(creature)
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.x) > float(right.x))
	return result

func _ghost_target_count() -> int:
	var count := maxi(1, roundi(float(stats.get("projectiles", 1.0))))
	count += maxi(0, roundi(float(stats.get("pierce", 0.0))))
	count += maxi(0, roundi(float(stats.get("chain", 0.0)) * 0.5))
	if float(stats.get("area_radius", 0.0)) > 0.0:
		count += 3
	count += mini(8, portals.size() + mirrors.size())
	return mini(24, count)

func _highest_durability_creature() -> Dictionary:
	var selected: Dictionary = {}
	var maximum := -1.0
	for creature in enemies:
		if bool(creature.dead):
			continue
		var durability := float(creature.hp) + float(creature.shield)
		if durability > maximum:
			maximum = durability
			selected = creature
	return selected

func _flush_pending_spawns() -> void:
	for creature in pending_spawns:
		if enemies.size() >= MAX_ACTIVE_CREATURES:
			break
		enemies.append(creature)
	pending_spawns.clear()

func _cleanup_dead() -> void:
	enemies.assign(enemies.filter(func(creature: Dictionary) -> bool: return not bool(creature.dead)))

func _build_ghost_constructs() -> void:
	var summary: Dictionary = ghost.get("constructs", {})
	var portal_count := mini(24, maxi(0, int(summary.get("portals", 0))))
	var mirror_count := mini(12, maxi(0, int(summary.get("mirrors", 0))))
	var portal_charge := maxi(portal_count, int(summary.get("portal_charge", portal_count)))
	var mirror_charge := maxi(mirror_count, int(summary.get("mirror_charge", mirror_count)))
	for index in portal_count:
		portals.append({"id": index + 1, "x": 260.0 + (index % 8) * 78.0, "lane": index / 8, "power": maxi(1, portal_charge / maxi(1, portal_count)), "direction": -1.0 if index % 2 == 0 else 1.0, "heroic": index < int(summary.get("permanent_portals", 0)), "permanent": true})
	for index in mirror_count:
		mirrors.append({"id": index + 1, "x": 330.0 + (index % 6) * 96.0, "lane": index / 6, "power": maxi(1, mirror_charge / maxi(1, mirror_count)), "tilt": -0.22 + (index % 3) * 0.22, "heroic": index < int(summary.get("permanent_mirrors", 0)), "permanent": true})

func _construct_shots(constructs: Array[Dictionary], target_x: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for construct in constructs.slice(0, mini(8, constructs.size())):
		result.append({"from": float(construct.x), "to": target_x, "power": int(construct.power), "lane": int(construct.lane)})
	return result

func _mirror_shots(target_x: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for mirror in mirrors.slice(0, mini(8, mirrors.size())):
		result.append({"from": 1000.0, "mirror": float(mirror.x), "to": target_x, "growth": maxf(1.0, float(mirror.power)), "lane": int(mirror.lane)})
	return result

func _ghost_stats() -> Dictionary:
	var result: Dictionary = ghost.get("stats", {}).duplicate(true)
	var defaults := {
		"damage": 18.0, "attack_rate": 2.6, "weapon_range": 540.0, "projectiles": 1.0,
		"pierce": 0.0, "area_radius": 0.0, "area_ratio": 0.0, "chain": 0.0,
		"crit_chance": 0.05, "crit_multiplier": 1.75, "execute_threshold": 0.0,
		"plasma_enabled": 0.0, "plasma_cooldown": 14.0, "orbital_enabled": 0.0,
		"orbital_cooldown": 12.0, "temporal_enabled": 0.0, "temporal_cooldown": 20.0,
		"temporal_rewind": 120.0,
	}
	for key in defaults:
		if not result.has(key):
			result[key] = defaults[key]
	return result

func _normalized_ghost_dps() -> float:
	var ghost_score := maxf(10.0, float(ghost.get("score", 10.0)))
	var score_order := log(ghost_score) / log(10.0)
	var card_power := sqrt(maxf(1.0, float(ghost.get("cards_chosen", 1)))) * 0.18
	return clampf(180.0 * (1.0 + score_order / 22.0 + card_power), 260.0, 2200.0)

func _death_growth_factor() -> float:
	var rate := maxf(0.0, float(creature_stats.death_growth_per_death))
	if rate <= 0.0 or deaths <= 0:
		return 1.0
	return exp(minf(log(SAFE_FLOAT_LIMIT), deaths * log(1.0 + rate)))

func _purchase_cost(index: int) -> float:
	return minf(SAFE_FLOAT_LIMIT, FIRST_PURCHASE_COST * pow(1.58, index))

func _safe_product(left: float, right: float) -> float:
	var a := maxf(0.0, left)
	var b := maxf(0.0, right)
	if a <= 0.0 or b <= 0.0:
		return 0.0
	if a >= SAFE_FLOAT_LIMIT / b:
		return SAFE_FLOAT_LIMIT
	return minf(SAFE_FLOAT_LIMIT, a * b)

func _clamp_creature_stats() -> void:
	creature_stats.hp_multiplier = clampf(float(creature_stats.hp_multiplier), 0.05, SAFE_FLOAT_LIMIT)
	creature_stats.speed_multiplier = clampf(float(creature_stats.speed_multiplier), 0.15, 12.0)
	creature_stats.spawn_multiplier = clampf(float(creature_stats.spawn_multiplier), 0.25, 1.0e12)
	creature_stats.shield_ratio = clampf(float(creature_stats.shield_ratio), 0.0, 1000.0)
	creature_stats.defense = clampf(float(creature_stats.defense), 0.0, 20.0)
	creature_stats.regen_ratio = clampf(float(creature_stats.regen_ratio), 0.0, 1.0)
	creature_stats.phase_hits = clampf(float(creature_stats.phase_hits), 0.0, 50.0)
	creature_stats.portal_spawn_chance = clampf(float(creature_stats.portal_spawn_chance), 0.0, 0.95)
	creature_stats.portal_spawn_x = clampf(float(creature_stats.portal_spawn_x), 0.0, 820.0)
	creature_stats.ghost_range_multiplier = clampf(float(creature_stats.ghost_range_multiplier), 0.25, 1.0)
	creature_stats.ghost_damage_multiplier = clampf(float(creature_stats.ghost_damage_multiplier), 0.02, 1000.0)
	creature_stats.ghost_rate_multiplier = clampf(float(creature_stats.ghost_rate_multiplier), 0.15, 12.0)
	creature_stats.revive_chance = clampf(float(creature_stats.revive_chance), 0.0, 0.85)

func _creature_color(kind: String) -> String:
	match kind:
		"fragment": return "#FF9B82"
		"splitter": return "#FF765B"
		"shielded": return "#76C7FF"
		"regenerator": return "#5FE08B"
		"incubator": return "#D77BFF"
		_: return "#FF506D"

func _group_integer(value: int) -> String:
	var source := str(absi(value))
	var result := ""
	for index in source.length():
		if index > 0 and (source.length() - index) % 3 == 0:
			result += "."
		result += source[index]
	return result
