extends SceneTree

const UpgradeCatalog = preload("res://scripts/upgrade_catalog.gd")
const RunModel = preload("res://scripts/run_model.gd")
const InvasionCatalog = preload("res://scripts/invasion_catalog.gd")
const InvasionModel = preload("res://scripts/invasion_model.gd")

var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var invasion_catalog = InvasionCatalog.new()
	_check(invasion_catalog.load_from_file() == OK, "Catalogo de invasao deve carregar")
	_check(invasion_catalog.cards.size() >= 27, "Modo invasao deve possuir ao menos 27 mutacoes")
	_check(invasion_catalog.cards.filter(func(card: Dictionary) -> bool: return str(card.get("rarity", "")) == "apex").size() >= 5, "Catalogo deve oferecer cinco cartas APEX")

	var ghost := _test_ghost()
	var model = InvasionModel.new(invasion_catalog, ghost, 991)
	_check(model.is_invasion_mode(), "Modelo deve se identificar como invasao")
	_check(model.state == "draft" and model.offers.size() == 3, "Invasao deve iniciar com compra entre tres cartas")
	_check(model.select_offer(0), "Primeira mutacao deve ser compravel")
	_check(model.state == "combat" and model.cards_chosen == 1, "Compra deve iniciar o assalto")

	var exponential = InvasionModel.new(invasion_catalog, ghost, 992)
	exponential._apply_card(invasion_catalog.get_card("doubling_horde"))
	exponential._apply_card(invasion_catalog.get_card("doubling_horde"))
	exponential._apply_card(invasion_catalog.get_card("doubling_horde"))
	_check(float(exponential.creature_stats.spawn_multiplier) >= 7.99, "Enxame de Duplicacao deve crescer exponencialmente")
	exponential._apply_card(invasion_catalog.get_card("transfinite_carapace"))
	exponential._apply_card(invasion_catalog.get_card("transfinite_carapace"))
	_check(float(exponential.creature_stats.hp_multiplier) >= 19.9, "Carapaca e evolucao de nivel tres devem multiplicar vida")
	exponential._apply_card(invasion_catalog.get_card("corpse_inheritance"))
	exponential.deaths = 40
	_check(exponential._death_growth_factor() > 2.3, "Heranca dos cadaveres deve compor crescimento por morte")

	var phase_model = InvasionModel.new(invasion_catalog, ghost, 993)
	phase_model._apply_card(invasion_catalog.get_card("phase_membrane"))
	var phased: Dictionary = phase_model._make_creature(700.0)
	phase_model.enemies.append(phased)
	var hp_before := float(phased.hp)
	phased.grace = 0.0
	phase_model._apply_ghost_damage(phased, hp_before * 4.0, "test")
	_check(is_equal_approx(float(phased.hp), hp_before) and int(phased.phase_hits) == 0, "Membrana deve ignorar um impacto inteiro")

	var constructs = InvasionModel.new(invasion_catalog, ghost, 994)
	_check(constructs.portals.size() == 6 and constructs.mirrors.size() == 4, "Fantasma deve reconstruir portais e espelhos do snapshot")
	constructs._apply_card(invasion_catalog.get_card("horizon_devourer"))
	_check(constructs.portals.is_empty() and constructs.mirrors.is_empty(), "Devorador deve sequestrar construcoes do Fantasma")

	var breach = InvasionModel.new(invasion_catalog, ghost, 995)
	breach.select_offer(0)
	breach.enemies.clear()
	var winner: Dictionary = breach._make_creature(999.0)
	winner.grace = 0.0
	breach.enemies.append(winner)
	breach.step(0.1)
	_check(breach.state == "game_over" and breach.invasion_won, "Uma criatura atravessando deve romper a defesa")

	var defense_catalog = UpgradeCatalog.new()
	_check(defense_catalog.load_from_file() == OK, "Catalogo da defesa deve carregar")
	var defense = RunModel.new(defense_catalog, 996)
	defense.select_offer(0)
	defense.score = 1.0e42
	defense.cards_chosen = 17
	var snapshot := defense.export_ghost_snapshot("TESTE", "test")
	_check(float(snapshot.score) == 1.0e42 and int(snapshot.cards_chosen) == 17, "Run deve exportar score e progresso para o Fantasma")
	_check(snapshot.get("stats", {}) is Dictionary and snapshot.get("levels", {}) is Dictionary, "Snapshot deve preservar stats e niveis")

	if failures.is_empty():
		print("INVASION_OK checks=%d cards=%d apex=%d exponential_spawn=%.1f" % [checks, invasion_catalog.cards.size(), invasion_catalog.cards.filter(func(card: Dictionary) -> bool: return str(card.get("rarity", "")) == "apex").size(), float(exponential.creature_stats.spawn_multiplier)])
		quit(0)
	else:
		for failure in failures:
			push_error("INVASION_FAILURE: " + failure)
		quit(1)

func _test_ghost() -> Dictionary:
	return {
		"version": 1,
		"name": "FANTASMA DE TESTE",
		"score": 1.0e80,
		"offense": 1.0e30,
		"cards_chosen": 30,
		"rank": {"id": "impossible", "name": "IMPOSSIVEL"},
		"levels": {"railgun_protocol": 5},
		"stats": {"damage": 1.0e20, "attack_rate": 12.0, "weapon_range": 900.0, "projectiles": 8.0, "pierce": 4.0, "chain": 6.0, "crit_chance": 0.4, "crit_multiplier": 4.0, "plasma_enabled": 1.0, "plasma_cooldown": 8.0, "orbital_enabled": 1.0, "orbital_cooldown": 9.0, "temporal_enabled": 0.0},
		"constructs": {"portals": 6, "portal_charge": 18, "permanent_portals": 6, "mirrors": 4, "mirror_charge": 12, "permanent_mirrors": 4},
	}

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
