extends SceneTree

const UpgradeCatalog = preload("res://scripts/upgrade_catalog.gd")
const RunModel = preload("res://scripts/run_model.gd")
const OfferEvaluator = preload("res://tests/offer_evaluator.gd")

const STRONGEST_REGISTERED_SEED_INDEX := 61
const SEED_MULTIPLIER := 104729

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var catalog = UpgradeCatalog.new()
	if catalog.load_from_file() != OK:
		push_error("GHOST_GENERATION_FAILURE catalogo")
		quit(1)
		return
	var seed_value := STRONGEST_REGISTERED_SEED_INDEX * SEED_MULTIPLIER
	var model = RunModel.new(catalog, seed_value)
	while model.elapsed < 600.0 and model.state != "game_over":
		if model.state == "draft":
			model.select_offer(OfferEvaluator.best_offer(model.offers, true))
		else:
			model.step(0.05)
		model.drain_events()
	var snapshot := model.export_ghost_snapshot("FANTASMA TRANSFINITO // RUN 61", "registered_benchmark")
	snapshot["benchmark_seed_index"] = STRONGEST_REGISTERED_SEED_INDEX
	snapshot["generated_for_mode"] = "ghost_invasion"
	var file := FileAccess.open("res://data/ghost_reference.json", FileAccess.WRITE)
	if file == null:
		push_error("GHOST_GENERATION_FAILURE escrita")
		quit(1)
		return
	file.store_string(JSON.stringify(snapshot, "\t", true))
	print("GHOST_GENERATION_OK seed=%d score=%s time=%.2f cards=%d offense=%s" % [STRONGEST_REGISTERED_SEED_INDEX, str(model.score), model.elapsed, model.cards_chosen, str(snapshot.offense)])
	quit(0)
