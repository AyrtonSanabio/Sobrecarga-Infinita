extends SceneTree

const UpgradeCatalog = preload("res://scripts/upgrade_catalog.gd")
const RunModel = preload("res://scripts/run_model.gd")
const OfferEvaluator = preload("res://tests/offer_evaluator.gd")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var catalog = UpgradeCatalog.new()
	if catalog.load_from_file() != OK:
		push_error("SMOKE_FAILURE catalogo")
		quit(1)
		return
	var model = RunModel.new(catalog, 20260810)
	var simulated := 0.0
	var peak_enemies := 0
	var card_times: Array[float] = []
	var card_multipliers: Array[float] = []
	while simulated < 600.0 and model.state != "game_over":
		if model.state == "draft":
			if model.cards_chosen > 0 and model.draft_kind == "normal":
				card_times.append(model.elapsed)
				card_multipliers.append(model.get_current_multiplier())
			model.select_offer(OfferEvaluator.best_offer(model.offers))
		else:
			model.step(0.05)
			simulated += 0.05
		peak_enemies = maxi(peak_enemies, model.enemies.size())
	if model.kills <= 0:
		failures.append("Run automatica precisa destruir inimigos")
	if model.cards_chosen < 2:
		failures.append("Run automatica precisa atravessar ao menos um marco")
	if model.score <= 0 or model.total_damage <= 0.0:
		failures.append("Pontuacao e dano precisam evoluir")
	if model.elapsed < 20.0:
		failures.append("Build ofensiva nao deveria perder antes do segundo nivel")
	var first_card_time := card_times[0] if not card_times.is_empty() else 0.0
	if first_card_time < 7.0 or first_card_time > 15.0:
		failures.append("Primeira carta deve chegar perto de dez segundos: %.2f" % first_card_time)
	var late_intervals: Array[float] = []
	for index in range(1, card_times.size()):
		if card_times[index - 1] >= 120.0 and card_multipliers[index - 1] >= 64.0:
			late_intervals.append(card_times[index] - card_times[index - 1])
	var late_average := 0.0
	for interval in late_intervals:
		late_average += interval
	if not late_intervals.is_empty():
		late_average /= late_intervals.size()
		if late_average < 13.5 or late_average > 40.0:
			failures.append("Intervalo tardio de cartas fora da faixa util: %.2f" % late_average)
	if failures.is_empty():
		print("SMOKE_OK time=%.2f score=%s level=%d kills=%d cards=%d max_combo=%d peak_enemies=%d first_card=%.2f late_card_interval=%.2f" % [
			model.elapsed, model.format_score(model.score), model.current_level, model.kills, model.cards_chosen, model.max_combo, peak_enemies, first_card_time, late_average
		])
		quit(0)
	else:
		for failure in failures:
			push_error("SMOKE_FAILURE: " + failure)
		quit(1)
