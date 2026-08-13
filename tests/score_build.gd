extends SceneTree

const UpgradeCatalog = preload("res://scripts/upgrade_catalog.gd")
const RunModel = preload("res://scripts/run_model.gd")
const OfferEvaluator = preload("res://tests/offer_evaluator.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var catalog = UpgradeCatalog.new()
	if catalog.load_from_file() != OK:
		push_error("SCORE_FAILURE catalogo")
		quit(1)
		return
	var best_score := 0.0
	var best_time := 0.0
	var best_seed := 0
	var max_bosses := 0
	var max_bosses_defeated := 0
	var total_boss_travel := 0.0
	var measured_bosses := 0
	var minimum_boss_travel := INF
	for seed_value in range(1, 65):
		var model = RunModel.new(catalog, seed_value * 104729)
		while model.elapsed < 600.0 and model.state != "game_over":
			if model.state == "draft":
				model.select_offer(OfferEvaluator.best_offer(model.offers, true))
			else:
				model.step(0.05)
		if model.score > best_score:
			best_score = model.score
			best_time = model.elapsed
			best_seed = seed_value
		max_bosses = maxi(max_bosses, int(model.boss_count))
		max_bosses_defeated = maxi(max_bosses_defeated, int(model.bosses_defeated))
		if int(model.bosses_defeated) > 0:
			total_boss_travel += float(model.boss_travel_total)
			measured_bosses += int(model.bosses_defeated)
			minimum_boss_travel = minf(minimum_boss_travel, float(model.boss_min_travel))
	if best_score < 1_000_000_000.0:
		push_error("SCORE_FAILURE nenhuma build chegou a um bilhao: %s" % str(best_score))
		quit(1)
		return
	if max_bosses < 1 or max_bosses_defeated < 1:
		push_error("SCORE_FAILURE builds tardias nao enfrentaram e derrotaram chefes")
		quit(1)
		return
	var average_boss_travel := total_boss_travel / maxf(1.0, measured_bosses)
	if average_boss_travel < 90.0:
		push_error("SCORE_FAILURE chefes ainda percorrem pouco: media %.2f minimo %.2f" % [average_boss_travel, minimum_boss_travel])
		quit(1)
		return
	print("SCORE_OK best=%s time=%.2f seed=%d bosses=%d defeated=%d boss_travel_avg=%.2f boss_travel_min=%.2f" % [str(best_score), best_time, best_seed, max_bosses, max_bosses_defeated, average_boss_travel, minimum_boss_travel])
	quit(0)
