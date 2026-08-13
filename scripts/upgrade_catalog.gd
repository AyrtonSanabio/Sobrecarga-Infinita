extends RefCounted

var cards: Array[Dictionary] = []
var by_id: Dictionary = {}

func load_from_file(path: String = "res://data/upgrades.json") -> Error:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Array:
		return ERR_PARSE_ERROR
	cards.clear()
	by_id.clear()
	for raw_card in parsed:
		if not raw_card is Dictionary or not raw_card.has("id"):
			return ERR_INVALID_DATA
		var card: Dictionary = raw_card.duplicate(true)
		cards.append(card)
		by_id[str(card.id)] = card
	return OK

func get_card(card_id: String) -> Dictionary:
	return by_id.get(card_id, {})

func draw_offer(levels: Dictionary, rng: RandomNumberGenerator, starter: bool = false, progression: int = 0) -> Array[Dictionary]:
	if starter or levels.is_empty():
		return _draw_starter_offer(rng)
	var build_tags := _build_tag_weights(levels)
	var available_cards := get_available_cards(progression)
	var chosen: Array[Dictionary] = []
	var synergy_pool: Array[Dictionary] = []
	for card in available_cards:
		var overlap := _tag_overlap(card, build_tags)
		if overlap <= 0.0:
			continue
		var weighted := card.duplicate(true)
		weighted["_draft_weight"] = _base_weight(card, levels, progression) * (2.5 + overlap)
		synergy_pool.append(weighted)
	for _index in 2:
		var pick := _pick_weighted_unique(synergy_pool, chosen, rng)
		if pick.is_empty():
			pick = _pick_weighted_unique(_weighted_all(levels, progression), chosen, rng)
		if not pick.is_empty():
			pick["offer_role"] = "synergy"
			chosen.append(pick)
	var pivot_pool: Array[Dictionary] = []
	for card in available_cards:
		var novelty := 1.0 / (1.0 + _tag_overlap(card, build_tags))
		var weighted := card.duplicate(true)
		weighted["_draft_weight"] = _base_weight(card, levels, progression) * novelty * (1.0 + _underused_tag_bonus(card, build_tags))
		pivot_pool.append(weighted)
	var pivot := _pick_weighted_unique(pivot_pool, chosen, rng)
	if pivot.is_empty():
		pivot = _pick_weighted_unique(_weighted_all(levels, progression), chosen, rng)
	if not pivot.is_empty():
		pivot["offer_role"] = "pivot"
		chosen.append(pivot)
	return chosen

func draw_high_stakes_offer(levels: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for card in get_high_stakes_cards():
		var weighted := card.duplicate(true)
		var owned_level := int(levels.get(str(card.id), 0))
		weighted["_draft_weight"] = float(card.get("weight", 1.0)) / (1.0 + owned_level * 0.22)
		pool.append(weighted)
	var result: Array[Dictionary] = []
	for _index in mini(3, pool.size()):
		var pick := _pick_weighted_unique(pool, result, rng)
		if not pick.is_empty():
			pick["offer_role"] = "high_stakes"
			result.append(pick)
	return result

func _draw_starter_offer(rng: RandomNumberGenerator) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for card in cards:
		if bool(card.get("starter", false)):
			var weighted := card.duplicate(true)
			weighted["_draft_weight"] = _rarity_weight(str(card.get("rarity", "common")), 0) * float(card.get("weight", 1.0))
			pool.append(weighted)
	var result: Array[Dictionary] = []
	for _index in 3:
		var pick := _pick_weighted_unique(pool, result, rng)
		if not pick.is_empty():
			pick["offer_role"] = "starter"
			result.append(pick)
	return result

func get_available_cards(progression: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card in cards:
		if str(card.get("rarity", "common")) != "heroic" and not bool(card.get("high_stakes", false)) and int(card.get("min_cards", 0)) <= progression:
			result.append(card)
	return result

func get_high_stakes_cards() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card in cards:
		if bool(card.get("high_stakes", false)):
			result.append(card)
	return result

func get_heroic_cards() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card in cards:
		if str(card.get("rarity", "common")) == "heroic":
			result.append(card)
	return result

func draw_heroic_offer(candidates: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for card in candidates:
		var weighted := card.duplicate(true)
		weighted["_draft_weight"] = maxf(0.01, float(card.get("weight", 1.0)))
		pool.append(weighted)
	var result: Array[Dictionary] = []
	for _index in mini(3, pool.size()):
		var pick := _pick_weighted_unique(pool, result, rng)
		if not pick.is_empty():
			pick["offer_role"] = "heroic"
			result.append(pick)
	return result

func _weighted_all(levels: Dictionary, progression: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card in get_available_cards(progression):
		var weighted := card.duplicate(true)
		weighted["_draft_weight"] = _base_weight(card, levels, progression)
		result.append(weighted)
	return result

func _base_weight(card: Dictionary, levels: Dictionary, progression: int) -> float:
	var owned_level := int(levels.get(str(card.id), 0))
	var repeat_protection := 1.0 / (1.0 + owned_level * 0.42)
	return float(card.get("weight", 1.0)) * _rarity_weight(str(card.get("rarity", "common")), progression) * repeat_protection

func _rarity_weight(rarity: String, progression: int) -> float:
	match rarity:
		"rare": return minf(0.95, 0.42 + progression * 0.035)
		"legendary": return minf(0.78, 0.10 + maxf(0.0, progression - 4) * 0.055)
		"heroic": return 0.0
		_: return 1.0

func _build_tag_weights(levels: Dictionary) -> Dictionary:
	var weights := {}
	for card_id in levels:
		var card: Dictionary = get_card(str(card_id))
		var level := int(levels[card_id])
		for tag in card.get("tags", []):
			weights[str(tag)] = float(weights.get(str(tag), 0.0)) + 1.0 + log(1.0 + level)
	return weights

func _tag_overlap(card: Dictionary, build_tags: Dictionary) -> float:
	var overlap := 0.0
	for tag in card.get("tags", []):
		overlap += float(build_tags.get(str(tag), 0.0))
	return overlap

func _underused_tag_bonus(card: Dictionary, build_tags: Dictionary) -> float:
	var bonus := 0.0
	for tag in card.get("tags", []):
		if float(build_tags.get(str(tag), 0.0)) <= 0.0:
			bonus += 0.55
	return bonus

func _pick_weighted_unique(pool: Array[Dictionary], chosen: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	var chosen_ids := {}
	for card in chosen:
		chosen_ids[str(card.id)] = true
	var total := 0.0
	for card in pool:
		if not chosen_ids.has(str(card.id)):
			total += maxf(0.0, float(card.get("_draft_weight", 1.0)))
	if total <= 0.0:
		return {}
	var roll := rng.randf() * total
	for card in pool:
		if chosen_ids.has(str(card.id)):
			continue
		roll -= maxf(0.0, float(card.get("_draft_weight", 1.0)))
		if roll <= 0.0:
			var result := card.duplicate(true)
			result.erase("_draft_weight")
			return result
	return {}
