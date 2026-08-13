extends RefCounted

var cards: Array[Dictionary] = []
var by_id: Dictionary = {}

func load_from_file(path: String = "res://data/invasion_cards.json") -> Error:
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

func draw_offer(levels: Dictionary, rng: RandomNumberGenerator, purchases: int, starter: bool = false) -> Array[Dictionary]:
	var available := _available_cards(levels, purchases, starter)
	var build_tags := _build_tag_weights(levels)
	var result: Array[Dictionary] = []
	for slot in 3:
		var pool: Array[Dictionary] = []
		for card in available:
			if result.any(func(chosen: Dictionary) -> bool: return str(chosen.id) == str(card.id)):
				continue
			var weighted := card.duplicate(true)
			var overlap := _tag_overlap(card, build_tags)
			var novelty := 1.0 if overlap <= 0.0 else 0.45
			var role_factor := 2.5 + overlap if slot < 2 and overlap > 0.0 else novelty
			var owned_level := int(levels.get(str(card.id), 0))
			weighted["_draft_weight"] = float(card.get("weight", 1.0)) * role_factor / (1.0 + owned_level * 0.24)
			pool.append(weighted)
		var pick := _pick_weighted(pool, rng)
		if pick.is_empty():
			break
		pick["offer_role"] = "synergy" if slot < 2 and _tag_overlap(pick, build_tags) > 0.0 else "mutation"
		result.append(pick)
	return result

func _available_cards(levels: Dictionary, purchases: int, starter: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card in cards:
		if starter and not bool(card.get("starter", false)):
			continue
		if not starter and int(card.get("min_purchases", 0)) > purchases:
			continue
		if bool(card.get("unique", false)) and int(levels.get(str(card.id), 0)) > 0:
			continue
		result.append(card)
	return result

func _build_tag_weights(levels: Dictionary) -> Dictionary:
	var weights := {}
	for card_id in levels:
		var card: Dictionary = get_card(str(card_id))
		for tag in card.get("tags", []):
			weights[str(tag)] = float(weights.get(str(tag), 0.0)) + 1.0 + log(1.0 + int(levels[card_id]))
	return weights

func _tag_overlap(card: Dictionary, weights: Dictionary) -> float:
	var result := 0.0
	for tag in card.get("tags", []):
		result += float(weights.get(str(tag), 0.0))
	return result

func _pick_weighted(pool: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	var total := 0.0
	for card in pool:
		total += maxf(0.0, float(card.get("_draft_weight", 1.0)))
	if total <= 0.0:
		return {}
	var roll := rng.randf() * total
	for card in pool:
		roll -= maxf(0.0, float(card.get("_draft_weight", 1.0)))
		if roll <= 0.0:
			var result := card.duplicate(true)
			result.erase("_draft_weight")
			return result
	return {}
