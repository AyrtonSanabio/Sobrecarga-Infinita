extends RefCounted

static func best_offer(offers: Array[Dictionary], economy_focus: bool = false) -> int:
	var best_index := 0
	var best_value := -INF
	for index in offers.size():
		var value := evaluate(offers[index], economy_focus)
		if value > best_value:
			best_value = value
			best_index = index
	return best_index

static func evaluate(card: Dictionary, economy_focus: bool = false) -> float:
	var value := 120.0 if str(card.get("rarity", "common")) == "heroic" else 0.0
	for effect in card.get("effects", []):
		var stat := str(effect.get("stat", ""))
		var amount := float(effect.get("value", 0.0))
		var operation := str(effect.get("op", "add"))
		var scaled := amount * (12.0 if operation == "add" else 16.0)
		if stat in ["damage", "attack_rate", "projectiles", "pierce", "area_ratio", "ricochet", "chain", "crit_chance", "crit_multiplier", "execute_threshold"]:
			value += scaled
		elif stat in ["plasma_enabled", "orbital_enabled", "temporal_enabled", "return_enabled", "portal_periodic_enabled", "portal_combo_enabled", "mirror_enabled", "electric_circuit_enabled", "emergency_shot_enabled"]:
			value += 34.0
		elif stat in ["portal_permanent", "portal_global_copy", "mirror_permanent", "mirror_retrigger", "return_retrigger"]:
			value += 52.0
		elif stat in ["plasma_damage_multiplier", "orbital_damage_multiplier", "return_damage_ratio", "portal_damage_ratio", "mirror_damage_ratio", "mirror_growth", "electric_circuit_ratio", "emergency_shot_damage_multiplier"]:
			value += amount * 16.0
		elif stat in ["score_gain", "combo_score_mult", "overkill_ratio", "combo_timeout", "combo_interest_per_tier", "overkill_interest_per_tier", "living_enemy_score_bonus"]:
			value += amount * (28.0 if economy_focus else 12.0)
		elif stat in ["card_gap_multiplier", "elite_upgrade_interval", "combo_upgrade_interval", "living_enemy_power_charge", "sequence_guard_enabled", "combo_decay_enabled"]:
			value += 32.0 if economy_focus else 18.0
		elif stat == "risk_spawn_multiplier":
			value -= maxf(0.0, amount - 1.0) * (12.0 if not economy_focus else 4.0)
		elif stat == "risk_elite_bonus":
			value -= amount * (80.0 if not economy_focus else 20.0)
	return value
