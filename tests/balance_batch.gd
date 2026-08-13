extends SceneTree

const UpgradeCatalog = preload("res://scripts/upgrade_catalog.gd")
const RunModel = preload("res://scripts/run_model.gd")
const OfferEvaluator = preload("res://tests/offer_evaluator.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var catalog = UpgradeCatalog.new()
	if catalog.load_from_file() != OK:
		push_error("BALANCE_FAILURE catalogo")
		quit(1)
		return
	var durations: Array[float] = []
	var scores: Array[float] = []
	var card_total := 0
	var survivors := 0
	var survivor_summaries: Array[String] = []
	for seed_value in range(1, 25):
		var model = RunModel.new(catalog, seed_value * 7919)
		while model.elapsed < 600.0 and model.state != "game_over":
			if model.state == "draft":
				model.select_offer(OfferEvaluator.best_offer(model.offers))
			else:
				model.step(0.05)
		durations.append(model.elapsed)
		scores.append(model.score)
		card_total += model.cards_chosen
		if model.elapsed >= 600.0:
			survivors += 1
			var top_cards: Array[String] = []
			for entry in model.get_build_summary(5):
				top_cards.append("%s:%d" % [str(entry.id), int(entry.level)])
			survivor_summaries.append("seed=%d score=%s heroics=%s top=%s" % [seed_value, model.format_score(model.score), ",".join(model.heroic_cards_chosen), ",".join(top_cards)])
	durations.sort()
	scores.sort()
	var median_time := durations[durations.size() / 2]
	var median_score := scores[scores.size() / 2]
	var average_cards := float(card_total) / durations.size()
	print("BALANCE_OK runs=%d min=%.2f median=%.2f max=%.2f median_score=%s max_score=%s avg_cards=%.2f survivors_10m=%d" % [
		durations.size(), durations[0], median_time, durations[-1], str(median_score), str(scores[-1]), average_cards, survivors
	])
	for summary in survivor_summaries:
		print("BALANCE_SURVIVOR ", summary)
	if median_time < 300.0 or median_time > 420.0:
		push_error("BALANCE_FAILURE mediana fora de 5-7 minutos: %.2f" % median_time)
		quit(1)
		return
	if survivors > 7:
		push_error("BALANCE_FAILURE builds demais chegaram a 10 minutos: %d" % survivors)
		quit(1)
		return
	quit(0)
