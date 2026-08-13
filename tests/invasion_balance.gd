extends SceneTree

const InvasionCatalog = preload("res://scripts/invasion_catalog.gd")
const InvasionModel = preload("res://scripts/invasion_model.gd")

const RUNS := 24
const STEP := 0.05

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var catalog = InvasionCatalog.new()
	if catalog.load_from_file() != OK:
		push_error("INVASION_BALANCE_FAILURE catalogo")
		quit(1)
		return
	var file := FileAccess.open("res://data/ghost_reference.json", FileAccess.READ)
	var ghost = JSON.parse_string(file.get_as_text()) if file != null else {}
	if not ghost is Dictionary:
		push_error("INVASION_BALANCE_FAILURE fantasma")
		quit(1)
		return
	var victories := 0
	var strategic_victories := 0
	var random_victories := 0
	var times: Array[float] = []
	var purchases: Array[int] = []
	var best_progress := 0.0
	var chooser := RandomNumberGenerator.new()
	chooser.seed = 77123
	for seed_index in RUNS:
		var model = InvasionModel.new(catalog, ghost, 8101 + seed_index * 7919)
		while model.state != "game_over":
			if model.state == "draft":
				model.select_offer(_best_offer(model.offers) if seed_index < RUNS / 2 else chooser.randi_range(0, model.offers.size() - 1))
			else:
				model.step(STEP)
			model.drain_events()
		if model.invasion_won:
			victories += 1
			if seed_index < RUNS / 2:
				strategic_victories += 1
			else:
				random_victories += 1
		if seed_index == 0:
			print("INVASION_BUILD_SAMPLE time=%.2f cards=%d levels=%s hp=%s spawn=%s speed=%s deaths=%d" % [model.elapsed, model.cards_chosen, str(model.levels), str(model.creature_stats.hp_multiplier), str(model.creature_stats.spawn_multiplier), str(model.creature_stats.speed_multiplier), model.deaths])
		times.append(model.elapsed)
		purchases.append(model.cards_chosen)
		best_progress = maxf(best_progress, model.max_progress)
	times.sort()
	purchases.sort()
	var median_time := times[times.size() / 2]
	var median_purchases := purchases[purchases.size() / 2]
	print("INVASION_BALANCE_SAMPLE runs=%d strategic=%d/%d random=%d/%d min_time=%.2f median_time=%.2f max_time=%.2f median_cards=%d best_progress=%.1f" % [RUNS, strategic_victories, RUNS / 2, random_victories, RUNS / 2, times[0], median_time, times[times.size() - 1], median_purchases, best_progress])
	if strategic_victories <= 0:
		push_error("INVASION_BALANCE_FAILURE nenhuma estrategia automatica rompeu o Fantasma; progresso=%.1f" % best_progress)
		quit(1)
		return
	if random_victories >= RUNS / 2:
		push_error("INVASION_BALANCE_FAILURE escolhas aleatorias romperam o Fantasma em todas as runs")
		quit(1)
		return
	if median_time < 90.0 or median_time > 330.0:
		push_error("INVASION_BALANCE_FAILURE ritmo fora do alvo: mediana %.2f" % median_time)
		quit(1)
		return
	print("INVASION_BALANCE_OK runs=%d strategic=%d random=%d median_time=%.2f median_cards=%d best_progress=%.1f" % [RUNS, strategic_victories, random_victories, median_time, median_purchases, best_progress])
	quit(0)

func _best_offer(offers: Array[Dictionary]) -> int:
	var best_index := 0
	var best_value := -INF
	for index in offers.size():
		var value := _evaluate(offers[index])
		if value > best_value:
			best_value = value
			best_index = index
	return best_index

func _evaluate(card: Dictionary) -> float:
	var value := 160.0 if str(card.get("rarity", "")) == "apex" else (55.0 if str(card.get("rarity", "")) == "legendary" else 0.0)
	for effect in card.get("effects", []):
		var stat := str(effect.get("stat", ""))
		var amount := float(effect.get("value", 0.0))
		var op := str(effect.get("op", "add"))
		if op == "multiply" and amount > 0.0:
			var gain := log(amount) / log(2.0)
			if stat == "hp_multiplier": value += gain * 36.0
			elif stat == "spawn_multiplier": value += gain * 31.0
			elif stat == "speed_multiplier": value += gain * 26.0
			elif stat == "biomass_multiplier": value += gain * 28.0
			elif stat == "ghost_damage_multiplier": value -= gain * 42.0
			elif stat == "ghost_rate_multiplier": value -= gain * 22.0
		elif stat == "death_growth_per_death": value += amount * 1400.0
		elif stat == "phase_hits": value += amount * 34.0
		elif stat == "midpoint_duplication": value += amount * 42.0
		elif stat == "split_count": value += amount * 19.0
		elif stat == "shield_ratio": value += amount * 30.0
		elif stat == "regen_ratio": value += amount * 300.0
		elif stat == "portal_spawn_chance": value += amount * 95.0
		elif stat == "ghost_construct_hijack": value += 120.0
		elif stat == "nemesis_interval": value += 60.0
	return value
