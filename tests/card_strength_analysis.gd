extends SceneTree

const UpgradeCatalog = preload("res://scripts/upgrade_catalog.gd")
const RunModel = preload("res://scripts/run_model.gd")
const OfferEvaluator = preload("res://tests/offer_evaluator.gd")

const SEED_COUNT := 6
const HORIZON_SECONDS := 180.0
const STEP_SECONDS := 0.25
const OFFENSE_CONTEXTS := [
	[],
	["reinforced_barrel", "cadence_overdrive", "dual_chamber", "armor_piercing", "micro_explosive", "chain_reactor"],
	["returning_chamber", "flanking_portal", "mirrored_gallery", "collective_short_circuit", "closed_circuit"],
]

var catalog

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	catalog = UpgradeCatalog.new()
	if catalog.load_from_file() != OK:
		push_error("CARD_STRENGTH_FAILURE catalogo")
		quit(1)
		return
	var results: Array[Dictionary] = []
	for card in catalog.cards:
		results.append(_analyze_card(card))
	var run_ranking := results.duplicate(true)
	run_ranking.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.run_index) > float(right.run_index))
	var offense_ranking := results.duplicate(true)
	offense_ranking.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.offense_ratio) > float(right.offense_ratio))
	var payload := {
		"method": {
			"paired_seeds": SEED_COUNT,
			"horizon_seconds": HORIZON_SECONDS,
			"step_seconds": STEP_SECONDS,
			"run_metric": "mediana(delta log10(score+10) + 2*delta sobrevivencia normalizada + 0.25*delta chefes)",
			"offense_metric": "mediana do DPS estimado em tres contextos, dividida pelo controle equivalente",
		},
		"run_ranking": run_ranking,
		"offense_ranking": offense_ranking,
	}
	var json_file := FileAccess.open("res://artifacts/card-strength.json", FileAccess.WRITE)
	if json_file == null:
		push_error("CARD_STRENGTH_FAILURE nao foi possivel escrever JSON")
		quit(1)
		return
	json_file.store_string(JSON.stringify(payload, "\t", true))
	var report_file := FileAccess.open("res://docs/CARD_STRENGTH_REPORT.md", FileAccess.WRITE)
	if report_file == null:
		push_error("CARD_STRENGTH_FAILURE nao foi possivel escrever relatorio")
		quit(1)
		return
	report_file.store_string(_build_report(run_ranking, offense_ranking))
	print("CARD_STRENGTH_OK cards=%d paired_runs=%d top_run=%s top_offense=%s" % [results.size(), results.size() * SEED_COUNT * 2, str(run_ranking[0].id), str(offense_ranking[0].id)])
	for index in mini(10, run_ranking.size()):
		var entry: Dictionary = run_ranking[index]
		print("CARD_RUN rank=%d id=%s index=%.4f score_delta=%.4f survival_delta=%.2f offense=%.3f wins=%d/%d" % [index + 1, str(entry.id), float(entry.run_index), float(entry.score_log_delta), float(entry.survival_delta), float(entry.offense_ratio), int(entry.pair_wins), SEED_COUNT])
	quit(0)

func _analyze_card(card: Dictionary) -> Dictionary:
	var pair_indexes: Array[float] = []
	var score_deltas: Array[float] = []
	var survival_deltas: Array[float] = []
	var boss_deltas: Array[float] = []
	var wins := 0
	for seed_index in SEED_COUNT:
		var seed_value := 9001 + seed_index * 104729
		var control = _new_run(seed_value)
		var variant = _new_run(seed_value)
		variant._apply_card(card)
		variant.cards_chosen += 1
		var control_result := _simulate(control)
		var variant_result := _simulate(variant)
		var score_delta := _score_log(float(variant_result.score)) - _score_log(float(control_result.score))
		var survival_delta := float(variant_result.time) - float(control_result.time)
		var boss_delta := float(variant_result.bosses) - float(control_result.bosses)
		var pair_index := score_delta + 2.0 * survival_delta / HORIZON_SECONDS + boss_delta * 0.25
		pair_indexes.append(pair_index)
		score_deltas.append(score_delta)
		survival_deltas.append(survival_delta)
		boss_deltas.append(boss_delta)
		if pair_index > 0.0:
			wins += 1
	var offense_ratios: Array[float] = []
	for context_index in OFFENSE_CONTEXTS.size():
		var control = _context_model(700_000 + context_index, OFFENSE_CONTEXTS[context_index])
		var variant = _context_model(700_000 + context_index, OFFENSE_CONTEXTS[context_index])
		var control_dps := maxf(0.000001, control.get_offense_estimate())
		variant._apply_card(card)
		offense_ratios.append(clampf(variant.get_offense_estimate() / control_dps, 0.0, 1.0e12))
	return {
		"id": str(card.id),
		"name": str(card.name),
		"rarity": str(card.get("rarity", "common")),
		"high_stakes": bool(card.get("high_stakes", false)),
		"run_index": _median(pair_indexes),
		"score_log_delta": _median(score_deltas),
		"survival_delta": _median(survival_deltas),
		"boss_delta": _median(boss_deltas),
		"offense_ratio": _median(offense_ratios),
		"pair_wins": wins,
		"samples": SEED_COUNT,
	}

func _new_run(seed_value: int):
	var model = RunModel.new(catalog, seed_value)
	model.select_offer(OfferEvaluator.best_offer(model.offers, true))
	model.drain_events()
	return model

func _context_model(seed_value: int, card_ids: Array):
	var model = _new_run(seed_value)
	for card_id in card_ids:
		var card: Dictionary = catalog.get_card(str(card_id))
		if not card.is_empty():
			model._apply_card(card)
	return model

func _simulate(model) -> Dictionary:
	while model.elapsed < HORIZON_SECONDS and model.state != "game_over":
		if model.state == "draft":
			model.select_offer(OfferEvaluator.best_offer(model.offers, true))
		else:
			model.step(STEP_SECONDS)
		model.drain_events()
	return {"time": model.elapsed, "score": model.score, "bosses": model.bosses_defeated}

func _score_log(value: float) -> float:
	return log(maxf(10.0, value + 10.0)) / log(10.0)

func _median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	var middle := sorted.size() / 2
	if sorted.size() % 2 == 0:
		return (float(sorted[middle - 1]) + float(sorted[middle])) * 0.5
	return float(sorted[middle])

func _build_report(run_ranking: Array[Dictionary], offense_ranking: Array[Dictionary]) -> String:
	var lines: Array[String] = [
		"# Forca estatistica das cartas",
		"",
		"Relatorio gerado por `tests/card_strength_analysis.gd`. Cada carta recebe seis comparacoes pareadas contra um controle com a mesma seed durante 180 segundos. A metrica de run usa a mediana da diferenca de logaritmo da pontuacao, sobrevivencia normalizada e chefes derrotados. O DPS e medido separadamente em tres contextos de build.",
		"",
		"Estes numeros medem impacto marginal e nao provam causalidade absoluta. Cartas de combo, economia tardia e requisitos Heroicos precisam de mais amostras antes de nerfs definitivos.",
		"",
		"## Maiores impactos na run",
		"",
		"| # | Carta | Raridade | Indice | Delta log-score | Delta sobrevivencia | DPS | Vitorias pareadas |",
		"|---:|---|---|---:|---:|---:|---:|---:|",
	]
	for index in mini(15, run_ranking.size()):
		var entry: Dictionary = run_ranking[index]
		lines.append("| %d | %s | %s | %.4f | %+.4f | %+.1fs | x%.3f | %d/%d |" % [index + 1, _escape_table(str(entry.name)), str(entry.rarity), float(entry.run_index), float(entry.score_log_delta), float(entry.survival_delta), float(entry.offense_ratio), int(entry.pair_wins), SEED_COUNT])
	lines.append_array(["", "## Maiores multiplicadores ofensivos", "", "| # | Carta | Raridade | DPS | Indice de run |", "|---:|---|---|---:|---:|"])
	for index in mini(15, offense_ranking.size()):
		var entry: Dictionary = offense_ranking[index]
		lines.append("| %d | %s | %s | x%.3f | %.4f |" % [index + 1, _escape_table(str(entry.name)), str(entry.rarity), float(entry.offense_ratio), float(entry.run_index)])
	lines.append_array(["", "## Reproduzir", "", "```powershell", "A:\\Tools\\Godot\\godot.cmd --headless --path A:\\Projetos\\roguelite-upgrades-run --script res://tests/card_strength_analysis.gd", "```", ""])
	return "\n".join(lines)

func _escape_table(value: String) -> String:
	return value.replace("|", "\\|")
