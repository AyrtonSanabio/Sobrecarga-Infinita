extends SceneTree

const UpgradeCatalog = preload("res://scripts/upgrade_catalog.gd")
const RunModel = preload("res://scripts/run_model.gd")
const SoundManager = preload("res://scripts/sound_manager.gd")
const WorldView = preload("res://scripts/world_view.gd")
const ValidationGallery = preload("res://scripts/validation_gallery.gd")

class TestReviewPolicy:
	extends RefCounted
	var rejected := {
		"shot_common": true, "shot_multishot": true, "shot_railgun": true,
		"vfx_big_hit": true, "vfx_hyperspeed": true, "vfx_charged": true,
		"vfx_vortex": true, "vfx_anima": true, "vfx_tentacles": true, "vfx_wheel": true,
	}
	func is_rejected(review_id: String) -> bool: return rejected.has(review_id)
	func is_allowed(review_id: String) -> bool: return not is_rejected(review_id)
	# Simula fontes ainda pendentes: elas devem tocar ate uma rejeicao explicita.
	func is_approved(_review_id: String) -> bool: return false

var catalog
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	catalog = UpgradeCatalog.new()
	_check(catalog.load_from_file() == OK, "Catalogo de upgrades deve carregar")
	_test_opening_draft()
	_test_intelligent_draft()
	_test_advanced_card_unlocks()
	_test_high_stakes_drafts()
	_test_generic_effects_and_infinite_stacks()
	_test_score_and_combo()
	_test_score_ranks_and_record()
	_test_score_milestone_overflow()
	_test_front_target_and_contact_defeat()
	_test_weapon_range()
	_test_rule_breaking_powers()
	_test_damage_feedback_events()
	_test_enemy_archetypes_and_mechanics()
	_test_authorized_enemy_mechanics()
	_test_cosmic_bosses()
	_test_death_explosion()
	_test_player_dopamine_systems()
	_test_mechanic_cards_and_constructs()
	_test_heroic_drafts_and_evolution()
	_test_economy_sequence_and_risk()
	_test_new_visual_feedback()
	_test_shot_sound()
	_test_audio_layers_and_danger()
	_test_validation_gallery()
	_test_difficulty_curve()
	if failures.is_empty():
		print("TESTS_OK checks=", checks)
		quit(0)
	else:
		for failure in failures:
			push_error("TEST_FAILURE: " + failure)
		print("TESTS_FAILED count=", failures.size(), " checks=", checks)
		quit(1)

func _test_opening_draft() -> void:
	var model = RunModel.new(catalog, 101)
	_check(model.state == "draft", "Run deve iniciar escolhendo uma carta")
	_check(model.offers.size() == 3, "Escolha inicial deve ter tres cartas")
	var ids := {}
	for card in model.offers:
		ids[str(card.id)] = true
		_check(bool(card.starter), "Carta inicial precisa pertencer ao conjunto simples")
	_check(ids.size() == 3, "Escolha inicial nao pode repetir carta")
	_check(model.select_offer(0), "Uma carta inicial valida deve ser selecionavel")
	_check(model.state == "combat", "Selecao inicial deve iniciar combate")

func _test_intelligent_draft() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9981
	var offer: Array[Dictionary] = catalog.draw_offer({"dual_chamber": 3, "cadence_overdrive": 2}, rng, false)
	var synergy_count: int = offer.filter(func(card: Dictionary) -> bool: return str(card.offer_role) == "synergy").size()
	var pivot_count: int = offer.filter(func(card: Dictionary) -> bool: return str(card.offer_role) == "pivot").size()
	_check(offer.size() == 3, "Draft inteligente deve continuar oferecendo tres cartas")
	_check(synergy_count == 2, "Draft inteligente deve garantir duas sinergias")
	_check(pivot_count == 1, "Draft inteligente deve reservar uma nova rota")

func _test_advanced_card_unlocks() -> void:
	var early_ids: Array = catalog.get_available_cards(0).map(func(card: Dictionary) -> String: return str(card.id))
	var late_ids: Array = catalog.get_available_cards(12).map(func(card: Dictionary) -> String: return str(card.id))
	_check(not early_ids.has("quantum_duplication") and not early_ids.has("nova_payload"), "Cartas transformadoras nao podem aparecer no inicio")
	_check(late_ids.has("quantum_duplication") and late_ids.has("nova_payload") and late_ids.has("chronoforge"), "Cartas transformadoras devem liberar com profundidade")
	_check(late_ids.has("plasma_lance") and late_ids.has("orbital_hammer") and late_ids.has("temporal_reversal"), "Poderes que quebram as regras devem liberar no jogo avancado")
	_check(catalog.cards.size() == 54, "Catalogo deve conter 54 upgrades")
	_check(catalog.get_heroic_cards().size() == 5, "Catalogo deve conter cinco cartas Heroicas")
	_check(catalog.get_high_stakes_cards().size() == 6, "Catalogo deve conter seis recompensas apocalipticas")
	_check(catalog.get_available_cards(100).all(func(card: Dictionary) -> bool: return str(card.get("rarity", "common")) != "heroic" and not bool(card.get("high_stakes", false))), "Draft normal nao pode oferecer Heroicas nem recompensas apocalipticas")

func _test_high_stakes_drafts() -> void:
	var model = RunModel.new(catalog, 31337)
	model.state = "combat"
	model.score = RunModel.HIGH_STAKES_SCORE
	model.combo_count = 500
	model.combo_remaining = float(model.stats.combo_timeout)
	model._kill_enemy(_enemy(31337, 700.0, 1000.0, 0.0, true), 2000.0)
	_check(model.high_stakes_unlocked, "Placar bilionario com multiplicador enorme deve liberar o limiar apocaliptico")
	_check(model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "high_stakes_unlocked"), "Limiar apocaliptico deve emitir apresentacao dedicada")
	model._open_draft(false)
	_check(model.offers.size() == 3 and model.offers.all(func(card: Dictionary) -> bool: return bool(card.get("high_stakes", false))), "Depois do limiar, drafts normais devem conter somente recompensas de alto risco")
	model.state = "combat"
	var live_enemy: Dictionary = model._spawn_enemy()
	var hp_before := float(live_enemy.max_hp)
	var speed_before := float(live_enemy.speed)
	model._apply_card(catalog.get_card("chromatic_doom_protocol"))
	_check(float(live_enemy.max_hp) >= hp_before * 1.49 and float(live_enemy.speed) >= speed_before * 1.14, "Modificadores de risco devem atingir tambem inimigos ja presentes")
	_check(float(live_enemy.shield) >= float(live_enemy.max_hp) * 0.24, "Protocolo apocaliptico deve adicionar escudo aos inimigos vivos")
	model._apply_card(catalog.get_card("reinforced_barrel"))
	var apocalyptic_level := int(model.levels.chromatic_doom_protocol)
	model._grant_automatic_upgrade("test")
	_check(int(model.levels.chromatic_doom_protocol) == apocalyptic_level, "Upgrades automaticos nao podem multiplicar recompensas apocalipticas sem escolha")

func _test_generic_effects_and_infinite_stacks() -> void:
	var model = RunModel.new(catalog, 42)
	var base_rate := float(model.stats.attack_rate)
	var card: Dictionary = catalog.get_card("cadence_overdrive")
	for _stack in 60:
		model._apply_card(card)
	_check(int(model.levels.cadence_overdrive) == 60, "Upgrade deve acumular sem limite artificial")
	_check(float(model.stats.attack_rate) > base_rate * 1000.0, "Efeito multiplicativo deve compor todas as pilhas")
	_check(model.get_visual_tier() == 4, "Pilha 50 deve atingir a quarta transformacao visual")

func _test_score_and_combo() -> void:
	var model = RunModel.new(catalog, 77)
	var normal := _enemy(1, 100.0, 40.0, 0.0, false)
	var stronger := _enemy(2, 100.0, 400.0, 12.0, true)
	_check(model.points_for_enemy(stronger) > model.points_for_enemy(normal), "Inimigo mais forte deve valer mais pontos")
	model._kill_enemy(normal, 0.0)
	_check(model.combo_count == 1, "Primeiro abate deve iniciar sequencia")
	for index in 12:
		model._kill_enemy(_enemy(10 + index, 80.0, 40.0, 0.0, false), 0.0)
	_check(model.get_current_multiplier() >= 2.0, "Dez abates rapidos devem ativar multiplicador")
	model._step_combo(float(model.stats.combo_timeout) + 0.01)
	_check(model.combo_count == 0, "Sequencia deve zerar imediatamente apos dois segundos sem abate")
	model.score = RunModel.MAX_SCORE - 5.0
	model._kill_enemy(_enemy(99, 700.0, 1000.0, 0.0, true), 5000.0)
	_check(model.score > RunModel.MAX_SCORE, "Placar deve continuar crescendo depois do antigo teto")
	_check(is_finite(model.score), "Placar deve permanecer finito ao continuar alem do teto antigo")
	_check(model.format_score(1.0e120).contains("e+"), "Ordens acima dos sufixos devem usar notacao cientifica legivel")

func _test_score_ranks_and_record() -> void:
	var model = RunModel.new(catalog, 707)
	model.events.clear()
	model.score = 1.0e12
	model._check_score_rank()
	_check(model.score_rank_index == 2 and str(model.get_score_rank().id) == "solar", "Salto de placar deve atingir diretamente a patente Solar")
	var rank_events: Array[Dictionary] = model.events.filter(func(event: Dictionary) -> bool: return str(event.type) == "rank_up")
	_check(rank_events.size() == 1 and int(rank_events[0].jumps) == 3, "Salto entre patentes deve produzir uma apresentacao agregada sem spam")
	model.events.clear()
	model.set_personal_best(2.0e12)
	model._check_personal_record()
	_check(not model.record_broken, "Placar abaixo do recorde salvo nao deve anunciar novo recorde")
	model.score = 2.1e12
	model._check_personal_record()
	model._check_personal_record()
	_check(model.record_broken and model.events.filter(func(event: Dictionary) -> bool: return str(event.type) == "record_broken").size() == 1, "Recorde pessoal deve ser anunciado somente uma vez por run")

func _test_score_milestone_overflow() -> void:
	var model = RunModel.new(catalog, 88)
	model.select_offer(0)
	model.combat_since_draft = RunModel.DRAFT_INTERVAL_FIRST
	var overflow_score: float = model.next_card_score + 73.0
	model.score = overflow_score
	model._check_score_milestone()
	_check(model.state == "draft", "Marco de pontuacao deve abrir escolha")
	_check(is_equal_approx(float(model.score), overflow_score), "Pontos excedentes devem ser preservados")
	_check(model.next_card_score > RunModel.FIRST_CARD_SCORE, "Proximo marco deve crescer por formula fixa")
	model.select_offer(0)
	model.score = 1_000_000.0
	model.combo_count = 300
	model.combo_remaining = float(model.stats.combo_timeout)
	model._check_score_milestone()
	var queued := model.get_card_queue_size()
	_check(model.state == "combat" and queued >= 2, "Explosao de pontuacao deve acumular marcos sem interromper imediatamente")
	model.combat_since_draft = RunModel.DRAFT_INTERVAL_LATE - 0.01
	model._check_score_milestone()
	_check(model.state == "combat", "Fila de cartas deve preservar ao menos 18 segundos de combate")
	model.combat_since_draft = RunModel.DRAFT_INTERVAL_LATE
	model._check_score_milestone()
	_check(model.state == "draft" and model.get_card_queue_size() == queued - 1, "Apos o intervalo, somente uma carta da fila deve abrir")

func _test_front_target_and_contact_defeat() -> void:
	var model = RunModel.new(catalog, 91)
	model.state = "combat"
	var rear := _enemy(1, 210.0, 100.0, 0.0, false)
	var front := _enemy(2, 820.0, 100.0, 0.0, false)
	model.enemies.clear()
	model.enemies.append(rear)
	model.enemies.append(front)
	model._apply_primary_budget(30.0)
	_check(float(front.hp) < 100.0 and is_equal_approx(float(rear.hp), 100.0), "Pistola deve mirar somente o primeiro da fila")
	model.stats.attack_rate = 0.2
	model.attack_charge = 0.0
	front.x = 999.0
	front.speed = 72.0
	model.step(0.1)
	_check(model.state == "game_over", "Um unico contato deve encerrar a run")

func _test_weapon_range() -> void:
	var model = RunModel.new(catalog, 314)
	model.state = "combat"
	var enemy := _enemy(1, model.get_attack_boundary() - 1.0, 100.0, 0.0, false)
	model.enemies.append(enemy)
	model.attack_charge = 1.0
	model._step_attack(0.0)
	_check(is_equal_approx(float(enemy.hp), 100.0), "Inimigo fora do alcance nao pode sofrer dano")
	_check(model.shot_serial == 0, "Pistola nao deve disparar fora do alcance")
	enemy.x = model.get_attack_boundary() + 1.0
	model._step_attack(0.0)
	_check(float(enemy.hp) < 100.0, "Inimigo dentro do alcance deve ser atacado")
	var range_card: Dictionary = catalog.get_card("targeting_array")
	for _stack in 20:
		model._apply_card(range_card)
	_check(is_equal_approx(float(model.stats.weapon_range), RunModel.MAX_WEAPON_RANGE), "Alcance deve respeitar o teto que preserva a entrada visivel")
	_check(is_equal_approx(model.get_attack_boundary(), RunModel.CORRIDOR_LENGTH * 0.10), "Entrada precisa manter 10% do corredor sem disparos")

func _test_rule_breaking_powers() -> void:
	var plasma_model = RunModel.new(catalog, 8101)
	plasma_model.state = "combat"
	plasma_model._apply_card(catalog.get_card("plasma_lance"))
	var distant := _enemy(801, 40.0, 1000.0, 0.0, false)
	plasma_model.enemies.append(distant)
	plasma_model.events.clear()
	plasma_model._fire_plasma()
	_check(float(distant.hp) < 1000.0, "Plasma deve atingir inimigos fora do alcance normal")
	_check(plasma_model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "plasma_beam"), "Plasma deve emitir evento audiovisual")

	var orbital_model = RunModel.new(catalog, 8102)
	orbital_model.state = "combat"
	orbital_model._apply_card(catalog.get_card("orbital_hammer"))
	var weak := _enemy(802, 30.0, 80.0, 0.0, false)
	var durable := _enemy(803, 90.0, 1000.0, 20.0, true)
	orbital_model.enemies.assign([weak, durable])
	orbital_model.events.clear()
	orbital_model._fire_orbital()
	_check(float(durable.hp) < 1000.0, "Martelo Orbital deve escolher a maior ameaca fora do alcance")
	_check(orbital_model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "orbital_strike" and is_equal_approx(float(event.x), 90.0)), "Impacto orbital deve informar a posicao escolhida")

	var temporal_model = RunModel.new(catalog, 8103)
	temporal_model.state = "combat"
	temporal_model._apply_card(catalog.get_card("temporal_reversal"))
	var advanced := _enemy(804, 400.0, 1000.0, 0.0, false)
	temporal_model.enemies.append(advanced)
	temporal_model.events.clear()
	temporal_model._fire_temporal_reversal()
	_check(float(advanced.x) <= 260.0, "Reversao Temporal deve empurrar toda a fila para o portal")
	_check(temporal_model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "temporal_reversal"), "Reversao Temporal deve emitir evento audiovisual")

func _test_damage_feedback_events() -> void:
	var model = RunModel.new(catalog, 8201)
	model.state = "combat"
	model.stats.chain = 2.0
	model.stats.crit_chance = 1.0
	model.enemies.assign([
		_enemy(820, 700.0, 1000.0, 0.0, false),
		_enemy(821, 650.0, 1000.0, 0.0, false),
		_enemy(822, 600.0, 1000.0, 0.0, false),
	])
	model.attack_charge = 1.0
	model.events.clear()
	model._step_attack(0.0)
	var shot_events: Array = model.events.filter(func(event: Dictionary) -> bool: return str(event.type) == "shot")
	_check(shot_events.size() == 1 and bool(shot_events[0].critical), "Rajada deve informar critico para o HUD")
	_check(float(shot_events[0].damage) > 0.0, "Rajada deve informar dano agregado para chamada visual")
	_check((shot_events[0].chain_targets as Array).size() == 2, "Corrente deve informar os alvos para desenhar os arcos")

	model.events.clear()
	model.score = int(RunModel.SCORE_THEME_THRESHOLDS[1]) - 1
	model.score_theme_stage = 0
	model._kill_enemy(_enemy(823, 700.0, 100.0, 0.0, false), 0.0)
	_check(model.score_theme_stage == 1, "Marco de placar deve mudar o tema do corredor")
	_check(model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "theme_shift"), "Mudanca de tema deve emitir flash audiovisual")

	var combo_model = RunModel.new(catalog, 8202)
	for index in 10:
		combo_model._kill_enemy(_enemy(830 + index, 700.0, 20.0, 0.0, false), 0.0)
	var combo_events: Array = combo_model.events.filter(func(event: Dictionary) -> bool: return str(event.type) == "combo_tier")
	_check(not combo_events.is_empty() and is_equal_approx(float(combo_events[-1].factor), 2.0), "Subida de multiplicador deve informar o fator x2 para o slam visual")

func _test_enemy_archetypes_and_mechanics() -> void:
	var model = RunModel.new(catalog, 2718)
	model.current_level = 1
	for _index in 20:
		_check(str(model._choose_archetype().id) == "marcher", "Primeiro nivel deve ensinar com Marchadores")
	model.current_level = 12
	var kinds := {}
	for _index in 300:
		kinds[str(model._choose_archetype().id)] = true
	_check(kinds.size() == 10, "Nivel avancado deve sortear os dez arquetipos")

	var splitter := _enemy(100, 600.0, 120.0, 3.0, false)
	splitter.kind = "splitter"
	splitter.split_count = 2
	splitter.fragment_hp_ratio = 0.34
	model.enemies.clear()
	model.enemies.append(splitter)
	model._kill_enemy(splitter, 0.0)
	var fragments: Array = model.enemies.filter(func(enemy: Dictionary) -> bool: return str(enemy.kind) == "fragment" and not bool(enemy.dead))
	_check(fragments.size() == 2, "Casulo Fractal deve gerar dois fragmentos ao morrer")
	_check(fragments.all(func(enemy: Dictionary) -> bool: return float(enemy.grace) > 0.0), "Fragmentos devem sobreviver ao mesmo lote visual")

	var shielded := _enemy(200, 600.0, 100.0, 0.0, false)
	shielded.shield = 50.0
	shielded.max_shield = 50.0
	model._consume_damage(shielded, 30.0)
	_check(is_equal_approx(float(shielded.hp), 100.0) and is_equal_approx(float(shielded.shield), 20.0), "Escudo deve absorver dano antes da vida")

	var regenerator := _enemy(300, 600.0, 100.0, 0.0, false)
	regenerator.hp = 50.0
	regenerator.regen_ratio = 0.10
	regenerator.speed = 0.0
	model.enemies.clear()
	model.enemies.append(regenerator)
	model._step_enemies(1.0)
	_check(is_equal_approx(float(regenerator.hp), 60.0), "Reator Organico deve regenerar vida com o tempo")

func _test_authorized_enemy_mechanics() -> void:
	var model = RunModel.new(catalog, 9191)
	model.state = "combat"
	var armored := _enemy(400, 600.0, 100.0, 5.0, false)
	armored.kind = "armored"
	armored.armor_plates = 2
	armored.max_armor_plates = 2
	armored.armor_plate_hp = 20.0
	armored.armor_plate_max = 20.0
	armored.armor_defense_per_plate = 1.0
	model._consume_damage(armored, 30.0)
	_check(int(armored.armor_plates) == 1 and is_equal_approx(float(armored.armor_plate_hp), 10.0), "Couracado deve quebrar placas individualmente")
	_check(is_equal_approx(float(armored.defense), 4.0), "Quebrar placa deve reduzir defesa")
	_check(model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "armor_break"), "Quebra de placa deve emitir feedback")

	var unstable := _enemy(410, model.get_attack_boundary() + 40.0, 100.0, 0.0, false)
	unstable.kind = "unstable"
	unstable.death_burst_ratio = 1.0
	unstable.death_burst_radius = 100.0
	var blast_target := _enemy(411, unstable.x + 30.0, 50.0, 0.0, false)
	model.enemies.clear()
	model.enemies.append(unstable)
	model.enemies.append(blast_target)
	model._kill_enemy(unstable, 0.0)
	model._resolve_death_explosions()
	_check(bool(blast_target.dead), "Reator Instavel deve ferir inimigos e iniciar reacao")

	var incubator := _enemy(420, 500.0, 160.0, 2.0, false)
	incubator.kind = "incubator"
	incubator.speed = 0.0
	incubator.base_speed = 60.0
	incubator.incubation_interval = 0.1
	incubator.incubation_timer = 0.05
	incubator.incubation_limit = 1
	incubator.incubation_count = 0
	incubator.brood_hp_ratio = 0.2
	model.enemies.clear()
	model.enemies.append(incubator)
	model._step_enemies(0.1)
	_check(model.enemies.any(func(enemy: Dictionary) -> bool: return str(enemy.kind) == "brood"), "Incubadora deve gerar uma cria atras dela")

	var colossus := _enemy(430, 600.0, 100.0, 6.0, false)
	colossus.kind = "colossus"
	colossus.stage_count = 3
	colossus.stage = 0
	colossus.stage_speed_boost = 1.08
	colossus.stage_defense_loss = 1.0
	model._consume_damage(colossus, 40.0)
	_check(int(colossus.stage) == 1 and float(colossus.speed) > 72.0, "Colosso deve mudar de estagio ao perder partes")

	var berserker := _enemy(440, 600.0, 100.0, 0.0, false)
	berserker.kind = "berserker"
	berserker.enrage_threshold = 0.4
	berserker.enrage_speed_multiplier = 1.28
	model._consume_damage(berserker, 65.0)
	_check(bool(berserker.enraged) and is_equal_approx(float(berserker.speed), 92.16), "Berserker deve acelerar moderadamente com pouca vida")

	model.current_level = 12
	var fusion_left := _enemy(450, 500.0, 100.0, 2.0, false)
	var fusion_right := _enemy(451, 510.0, 100.0, 2.0, false)
	fusion_left.fusion_cooldown = 0.0
	fusion_right.fusion_cooldown = 0.0
	model.enemies.clear()
	model.enemies.append(fusion_left)
	model.enemies.append(fusion_right)
	model._step_fusions()
	var fused := fusion_left if not bool(fusion_left.dead) else fusion_right
	_check(bool(fusion_left.dead) != bool(fusion_right.dead), "Dois inimigos iguais proximos devem se fundir")
	_check(int(fused.fusion_rank) == 1 and float(fused.max_hp) > 200.0, "Fusao deve criar unidade maior e mais resistente")

func _test_cosmic_bosses() -> void:
	var model = RunModel.new(catalog, 8080)
	model.state = "combat"
	model.enemies.clear()
	for index in 14:
		model.enemies.append(_enemy(8000 + index, 170.0 + index * 11.0, 800.0, 4.0, index % 5 == 0))
	model.score = RunModel.BOSS_FIRST_SCORE
	model._check_boss_milestone()
	_check(model.boss_pending and model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "boss_convergence"), "Patente Solar deve iniciar convergencia cosmica")
	model.pending_card_choices = 2
	model.combat_since_draft = 100.0
	model._check_score_milestone()
	_check(model.state == "combat" and model.pending_card_choices >= 2, "Convergencia deve adiar cartas sem descartar a fila")
	model._step_boss_system(RunModel.BOSS_CONVERGENCE_TIME)
	var summary: Dictionary = model.get_boss_summary()
	_check(model.boss_active and str(summary.kind) == "leviathan" and int(summary.parts) == 6, "Primeira convergencia deve formar Leviata com cinco segmentos e nucleo")
	_check(float(summary.maximum) > 10_000.0 and model.enemies.all(func(enemy: Dictionary) -> bool: return bool(enemy.get("boss", false))), "Chefe deve absorver a durabilidade do enxame consumido")
	var core: Dictionary = model.enemies.filter(func(enemy: Dictionary) -> bool: return bool(enemy.get("boss_core", false)))[0]
	core.hp = float(core.max_hp) * 0.6
	model._update_enemy_damage_state(core)
	_check(model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "boss_phase" and int(event.phase) == 2), "Nucleo deve anunciar fases conforme perde vida")
	for enemy in model.enemies.duplicate():
		if bool(enemy.get("boss", false)) and not bool(enemy.get("boss_core", false)):
			model._kill_enemy(enemy, 0.0)
	model._kill_enemy(core, 0.0)
	_check(not model.boss_active and model.bosses_defeated == 1 and model.boss_multiplier_bonus == 2.0, "Derrotar chefe deve dobrar permanentemente o multiplicador da run")
	_check(is_zero_approx(float(model.combat_since_draft)), "Derrota do chefe deve garantir novo intervalo de combate antes da proxima carta")
	_check(model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "boss_defeated") and model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "boss_reward"), "Derrota deve emitir premio automatico sem abrir draft")
	_check(model.portals.size() >= 1 and float(model.stats.portal_permanent) > 0.0, "Nucleo do Leviata deve conceder eco dimensional permanente")
	var adaptive = RunModel.new(catalog, 8081)
	adaptive.state = "combat"
	adaptive.current_level = 20
	adaptive.offense_recent_heat = 1.0e12
	adaptive.offense_peak_volley = 2.0e11
	var adapted_core: Dictionary = adaptive._spawn_boss("eye")
	var baseline = RunModel.new(catalog, 8081)
	baseline.state = "combat"
	baseline.current_level = 20
	var baseline_core: Dictionary = baseline._spawn_boss("eye")
	_check(float(adapted_core.max_hp) > float(baseline_core.max_hp) * 100.0, "Vida do chefe deve considerar dano bruto recente, inclusive overkill desperdicado")
	var protected_hp := float(adapted_core.hp)
	adaptive._apply_secondary_hit(adapted_core, RunModel.SAFE_FLOAT_LIMIT)
	_check(is_equal_approx(float(adapted_core.hp), protected_hp), "Materializacao deve impedir poderes globais de apagar o chefe antes do primeiro frame")
	var boss_summary: Dictionary = adaptive.get_boss_summary()
	_check(float(boss_summary.target_travel) >= RunModel.BOSS_MIN_TRAVEL and float(boss_summary.estimated_dps) > 0.0, "Chefe deve expor meta de percurso e DPS usado na adaptacao")
	var offense_before := baseline.get_offense_estimate()
	baseline._apply_card(catalog.get_card("quantum_duplication"))
	_check(baseline.get_offense_estimate() > offense_before, "Estimador ofensivo deve detectar cartas multiplicativas fortes")
	var contact = RunModel.new(catalog, 8082)
	contact.state = "combat"
	contact.enemies.clear()
	contact._spawn_boss("serpent")
	for enemy in contact.enemies:
		enemy.x = 999.5
		enemy.speed = 50.0
	contact._step_enemies(0.02)
	_check(contact.state == "game_over", "Qualquer parte do chefe que alcance a defesa deve encerrar a run")

func _test_death_explosion() -> void:
	var model = RunModel.new(catalog, 1618)
	model.state = "combat"
	model.stats.death_explosion_ratio = 1.0
	model.stats.area_radius = 100.0
	var source := _enemy(1, model.get_attack_boundary() + 40.0, 100.0, 0.0, false)
	var target := _enemy(2, model.get_attack_boundary() + 70.0, 50.0, 0.0, false)
	model.enemies.append(source)
	model.enemies.append(target)
	model._kill_enemy(source, 0.0)
	model._resolve_death_explosions()
	_check(bool(target.dead), "Carga Supernova deve permitir reacao em cadeia")

func _test_player_dopamine_systems() -> void:
	var model = RunModel.new(catalog, 5150)
	for index in 18:
		model._kill_enemy(_enemy(500 + index, 600.0, 40.0, 0.0, false), 0.0)
	_check(float(model.overdrive_active_remaining) > 0.0, "Dezoito abates rapidos devem ativar Sobrecarga")
	_check(model.get_effective_attack_rate() > float(model.stats.attack_rate) and model.get_effective_projectiles() > int(model.stats.projectiles), "Sobrecarga deve melhorar cadencia e multitiro")
	_check(model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "overdrive"), "Sobrecarga deve emitir chamada audiovisual")

	var bank_model = RunModel.new(catalog, 5151)
	bank_model._kill_enemy(_enemy(530, 600.0, 40.0, 0.0, false), 100.0)
	_check(float(bank_model.overkill_bank) > 0.0, "Overkill deve carregar Banco de Excesso")
	bank_model.state = "combat"
	var durable := _enemy(531, bank_model.get_attack_boundary() + 10.0, 1000.0, 0.0, false)
	bank_model.enemies.clear()
	bank_model.enemies.append(durable)
	bank_model.attack_charge = 1.0
	var bank_before := float(bank_model.overkill_bank)
	bank_model._step_attack(0.0)
	_check(bank_before > 0.0 and is_zero_approx(float(bank_model.overkill_bank)), "Proxima rajada deve consumir todo o Banco de Excesso")

	var jackpot_model = RunModel.new(catalog, 5152)
	jackpot_model.stats.crit_chance = 1.0
	for _index in 3:
		jackpot_model._record_critical_result(true)
	_check(bool(jackpot_model.jackpot_ready), "Tres criticos consecutivos devem preparar Jackpot")
	jackpot_model.state = "combat"
	jackpot_model.enemies.clear()
	jackpot_model.enemies.append(_enemy(540, jackpot_model.get_attack_boundary() + 10.0, 1000.0, 0.0, false))
	jackpot_model.attack_charge = 1.0
	jackpot_model._step_attack(0.0)
	_check(not bool(jackpot_model.jackpot_ready), "Rajada seguinte deve consumir Jackpot")
	_check(jackpot_model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "shot" and bool(event.get("jackpot", false))), "Rajada Jackpot deve ser identificada")

	var evolution_model = RunModel.new(catalog, 5153)
	var cadence: Dictionary = catalog.get_card("cadence_overdrive")
	for _index in 5:
		evolution_model._apply_card(cadence)
	_check(int(evolution_model.card_evolutions.cadence_overdrive) == 5 and roundi(float(evolution_model.stats.echo_volley_every)) == 6, "Pilha 5 deve liberar Rajada Eco")
	for _index in 5:
		evolution_model._apply_card(cadence)
	_check(int(evolution_model.card_evolutions.cadence_overdrive) == 10 and roundi(float(evolution_model.stats.echo_volley_every)) == 4, "Pilha 10 deve aprimorar a evolucao")

func _test_mechanic_cards_and_constructs() -> void:
	var return_model = RunModel.new(catalog, 7001)
	return_model.state = "combat"
	return_model._apply_card(catalog.get_card("returning_chamber"))
	return_model.enemies.assign([
		_enemy(700, 620.0, 1000.0, 0.0, false),
		_enemy(701, 700.0, 1000.0, 0.0, false),
		_enemy(702, 780.0, 1000.0, 0.0, false),
	])
	var return_positions: Array[float] = return_model._apply_return_volley(100.0)
	_check(return_positions.size() == 2, "Camara de Retorno deve reutilizar perfuracao no caminho de volta")
	_check(float(return_model.enemies[0].hp) < 1000.0 and return_model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "return_volley"), "Retorno deve causar dano e emitir feedback")

	var portal_model = RunModel.new(catalog, 7002)
	portal_model.state = "combat"
	var pressure_before := portal_model.get_reactive_pressure()
	portal_model._apply_card(catalog.get_card("flanking_portal"))
	for _index in 5:
		portal_model._spawn_portal("test")
	var portal_slots := {}
	for portal in portal_model.portals:
		portal_slots[int(portal.slot)] = true
	_check(portal_model.portals.size() == 6 and portal_slots.size() == portal_model.portals.size(), "Portais permanentes devem superar tres e ocupar posicoes unicas")
	_check(portal_model.get_reactive_pressure() > pressure_before, "Caos construtivo deve elevar suavemente a pressao reativa inimiga")
	portal_model._apply_card(catalog.get_card("dimensional_triad"))
	portal_model._apply_card(catalog.get_card("dimensional_triad"))
	portal_model.portal_kill_charge = 21
	portal_model._kill_enemy(_enemy(709, 680.0, 1000.0, 0.0, false), 0.0)
	_check(portal_model.portals.size() == 8, "Cada nivel da Triade deve abrir um portal adicional a cada 22 abates")
	portal_model._apply_card(catalog.get_card("heroic_thousand_portals"))
	_check(portal_model.portals.size() >= 8 and portal_model.portals.all(func(portal: Dictionary) -> bool: return bool(portal.permanent)), "Heroica dos Portais deve preservar ao menos oito portais permanentes")
	portal_model.enemies.assign([_enemy(710, 680.0, 1000.0, 0.0, false)])
	var portal_feedback: Dictionary = portal_model._fire_construct_volley(100.0, 1)
	_check((portal_feedback.portal_shots as Array).size() == portal_model.portals.size() and float(portal_model.enemies[0].hp) < 1000.0, "Todos os portais devem copiar a rajada e causar dano")

	var mirror_model = RunModel.new(catalog, 7003)
	mirror_model.state = "combat"
	mirror_model._apply_card(catalog.get_card("mirrored_gallery"))
	mirror_model._apply_card(catalog.get_card("impossible_geometry"))
	mirror_model._apply_card(catalog.get_card("mirror_of_greed"))
	mirror_model.stats.mirror_break_threshold = 1.0
	mirror_model.enemies.assign([_enemy(720, 700.0, 5000.0, 0.0, false)])
	var mirror_feedback: Dictionary = mirror_model._fire_construct_volley(200.0, 1)
	_check(not (mirror_feedback.mirror_shots as Array).is_empty(), "Espelhos devem refletir a rajada pelo corredor")
	_check(not mirror_model.mirrors.is_empty() and mirror_model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "mirror_break" and float(event.stored_damage) > 0.0 and bool(event.persistent)), "Espelho de risco deve liberar energia sem desaparecer")
	for _index in 5:
		mirror_model._spawn_mirror("test")
	var mirror_slots := {}
	for mirror in mirror_model.mirrors:
		mirror_slots[int(mirror.slot)] = true
	_check(mirror_slots.size() == mirror_model.mirrors.size(), "Espelhos devem ocupar posicoes unicas")

	var electric_model = RunModel.new(catalog, 7004)
	electric_model.state = "combat"
	electric_model._apply_card(catalog.get_card("collective_short_circuit"))
	electric_model._apply_card(catalog.get_card("closed_circuit"))
	electric_model.enemies.assign([
		_enemy(730, 600.0, 1000.0, 0.0, false),
		_enemy(731, 660.0, 1000.0, 0.0, false),
		_enemy(732, 720.0, 1000.0, 0.0, false),
	])
	var circuit: Array[float] = electric_model._apply_electric_circuit(720.0, [660.0, 600.0], 200.0)
	var circuit_event: Dictionary = electric_model.events.filter(func(event: Dictionary) -> bool: return str(event.type) == "electric_circuit")[-1]
	_check(circuit.size() == 3 and electric_model.enemies.all(func(enemy: Dictionary) -> bool: return float(enemy.hp) < 1000.0), "Circuito Fechado deve descarregar em toda a fila conectada")
	_check(int(circuit_event.layers) >= 3, "Eletricidade deve informar ao menos tres camadas visuais")

func _test_heroic_drafts_and_evolution() -> void:
	var model = RunModel.new(catalog, 7100)
	model.state = "combat"
	model.cards_chosen = 20
	model.score = 1_000_000
	model.kills = 300
	model.max_combo = 200
	model.stats.chain = 3.0
	model.stats.risk_spawn_multiplier = 3.0
	model.combat_since_draft = RunModel.DRAFT_INTERVAL_NORMAL
	_check(model._eligible_heroics().size() == 5, "Condicoes diferentes devem liberar as cinco Heroicas")
	model._check_heroic_draft()
	_check(model.state == "draft" and model.draft_kind == "heroic" and model.offers.size() == 3, "Heroicas devem aparecer em uma escolha exclusiva de tres")
	_check(model.offers.all(func(card: Dictionary) -> bool: return str(card.rarity) == "heroic"), "Escolha Heroica nao pode misturar raridades normais")
	var selected_ids: Array[String] = []
	for selection in 3:
		var selected_id := str(model.offers[0].id)
		selected_ids.append(selected_id)
		_check(model.select_offer(0), "Carta Heroica elegivel deve ser selecionavel")
		if selection == 0:
			model.kills += RunModel.HEROIC_EVOLUTION_KILLS
			model._check_heroic_evolutions()
			_check(bool(model.heroic_evolved.get(selected_id, false)), "Heroica deve evoluir uma vez apos uso prolongado")
			_check(model.events.any(func(event: Dictionary) -> bool: return str(event.type) == "heroic_evolution"), "Evolucao Heroica deve emitir apresentacao dedicada")
		if selection < 2:
			model.state = "combat"
			model.heroic_draft_cooldown = 0.0
			model.combat_since_draft = RunModel.DRAFT_INTERVAL_NORMAL
			model._check_heroic_draft()
	_check(selected_ids.duplicate().size() == 3 and selected_ids[0] != selected_ids[1] and selected_ids[1] != selected_ids[2] and selected_ids[0] != selected_ids[2], "Heroicas devem ser unicas durante a run")
	model.state = "combat"
	model.heroic_draft_cooldown = 0.0
	model.combat_since_draft = RunModel.DRAFT_INTERVAL_NORMAL
	model._check_heroic_draft()
	_check(model.state == "combat" and model.get_heroic_count() == RunModel.HEROIC_LIMIT, "Run deve aceitar no maximo tres Heroicas")

func _test_economy_sequence_and_risk() -> void:
	var baseline = RunModel.new(catalog, 7200)
	baseline.combo_count = 100
	baseline.combo_remaining = 1.0
	baseline._kill_enemy(_enemy(740, 700.0, 100.0, 0.0, false), 100.0)
	var economy = RunModel.new(catalog, 7200)
	economy._apply_card(catalog.get_card("destruction_dividends"))
	economy._apply_card(catalog.get_card("overkill_interest"))
	economy.combo_count = 100
	economy.combo_remaining = 1.0
	economy._kill_enemy(_enemy(741, 700.0, 100.0, 0.0, false), 100.0)
	_check(economy.score > baseline.score, "Economia deve pagar juros claros por sequencia e overkill")
	_check(economy._card_gap(8) < baseline._card_gap(8), "Economia deve aproximar os proximos marcos de carta")

	var fund = RunModel.new(catalog, 7201)
	fund.state = "combat"
	fund._apply_card(catalog.get_card("dual_chamber"))
	fund._apply_card(catalog.get_card("war_fund"))
	fund._apply_card(catalog.get_card("plasma_lance"))
	fund.enemies.assign([_enemy(750 + 0, 400.0, 1000.0, 0.0, false), _enemy(751, 500.0, 1000.0, 0.0, false), _enemy(752, 600.0, 1000.0, 0.0, false)])
	fund.plasma_timer = 10.0
	fund._step_global_powers(0.1)
	_check(float(fund.plasma_timer) < 9.9, "Inimigos vivos devem acelerar a carga dos poderes")
	for index in 3:
		fund._kill_enemy(_enemy(760 + index, 700.0, 100.0, 0.0, true), 0.0)
	_check(fund.automatic_upgrades >= 1 and fund.events.any(func(event: Dictionary) -> bool: return str(event.type) == "auto_upgrade"), "Elites devem conceder upgrades automaticos pelo Fundo de Guerra")

	var sequence = RunModel.new(catalog, 7202)
	sequence.state = "combat"
	sequence._apply_card(catalog.get_card("sequence_insurance"))
	sequence._apply_card(catalog.get_card("massacre_inertia"))
	sequence.combo_count = 80
	sequence.combo_remaining = 0.0
	sequence._step_combo(0.1)
	_check(sequence.combo_count == 80 and sequence.events.any(func(event: Dictionary) -> bool: return str(event.type) == "sequence_guard"), "Seguro deve impedir uma perda completa de sequencia")
	sequence.combo_remaining = 0.0
	sequence._step_combo(0.1)
	_check(sequence.combo_count > 0 and sequence.combo_count < 80 and sequence.events.any(func(event: Dictionary) -> bool: return str(event.type) == "combo_decay"), "Inercia deve perder somente um patamar por vez")
	sequence.enemies.assign([_enemy(770, sequence.get_attack_boundary() + 20.0, 5000.0, 0.0, false)])
	sequence.combo_remaining = 0.1
	sequence.emergency_shot_timer = 0.0
	sequence._step_emergency_shot()
	_check(sequence.events.any(func(event: Dictionary) -> bool: return str(event.type) == "emergency_shot"), "Sequencia em risco deve disparar execucao de emergencia")

	var risk = RunModel.new(catalog, 7203)
	risk.state = "combat"
	for _stack in 8:
		risk._apply_card(catalog.get_card("war_fund"))
	_check(float(risk.stats.risk_spawn_multiplier) > 10.0, "Cartas de risco devem acumular sem limite artificial de pilhas")
	risk.enemies.clear()
	risk.spawn_timer = 0.0
	risk._step_spawning(0.1)
	_check(risk.enemies.size() == 6, "Risco extremo deve aumentar lotes, mantendo teto fisico otimizado")
	for index in range(risk.enemies.size(), RunModel.MAX_ACTIVE_ENEMIES):
		risk.enemies.append(_enemy(800 + index, 100.0, 100.0, 0.0, false))
	var capped_size: int = risk.enemies.size()
	risk.spawn_timer = 0.0
	risk._step_spawning(0.1)
	_check(risk.enemies.size() == capped_size, "Simulacao deve preservar o teto de inimigos ativos")

func _test_new_visual_feedback() -> void:
	var view = WorldView.new()
	root.add_child(view)
	view.review_policy = TestReviewPolicy.new()
	var model = RunModel.new(catalog, 7300)
	model.state = "combat"
	model._apply_card(catalog.get_card("flanking_portal"))
	model._apply_card(catalog.get_card("mirrored_gallery"))
	view.set_model(model)
	_check(view.vfx_textures.size() == 13 and view.vfx_textures.values().all(func(texture) -> bool: return texture != null), "Treze spritesheets de VFX devem carregar no renderer")
	_check(view.enemy_art.size() == 14 and view.enemy_art.values().all(func(texture) -> bool: return texture != null), "Quatorze inimigos renderizados de modelos 3D devem carregar no renderer")
	_check(view.background_art.size() == 5 and view.background_art.all(func(texture) -> bool: return texture != null), "Cinco cenarios pintados devem carregar no renderer")
	_check(view.player_body_art != null, "O personagem renderizado do acervo deve carregar no renderer")
	view.play_event({"type": "shot", "target_x": 700.0, "return_targets": [400.0, 600.0], "portal_shots": [{"from": 300.0, "to": 700.0}], "mirror_shots": [{"from": 1000.0, "mirror": 500.0, "to": 700.0, "growth": 2.0}], "chain_targets": [650.0], "electric_layers": 3})
	_check(view.mechanic_beams.size() == 3 and not view.electric_arcs.is_empty(), "View deve agregar retorno, portal, espelho e corrente sem criar milhares de projeteis")
	_check(view.projectile_trails.is_empty() and not view.sprite_vfx.is_empty(), "Tiro rejeitado deve sair do gameplay sem remover os impactos VFX aprovados")
	view.play_event({"type": "electric_circuit", "targets": [500.0, 600.0, 700.0], "layers": 4})
	_check(view.electric_arcs.size() >= 4 and view.electric_shocks.size() >= 3, "Circuito deve desenhar arcos multicamada e silhuetas em choque")
	view.play_event({"type": "draft", "kind": "heroic"})
	_check(view.heroic_freeze_remaining > 0.0, "Draft Heroico deve congelar e romper visualmente o corredor")
	_check(view.boss_art.size() == 4 and view.boss_art.values().all(func(texture) -> bool: return texture != null), "Quatro artes transparentes de chefes devem carregar no renderer")
	view.play_event({"type": "boss_convergence"})
	view.play_event({"type": "boss_spawn", "x": 240.0})
	_check(view.boss_signal_remaining > 0.0 and view.distortion_remaining > 0.0, "Chegada de chefe deve ativar sinal LCD, distorcao e pirotecnia")
	view.play_event({"type": "shield_break", "x": 300.0})
	view.play_event({"type": "orbital_strike", "x": 500.0, "radius": 120.0})
	view.play_event({"type": "temporal_reversal"})
	view.play_event({"type": "portal_open", "portal": {"x": 700.0}})
	_check(view.sprite_vfx.size() >= 5 and view.sprite_vfx.size() <= view.MAX_SPRITE_VFX, "VFX animados devem reagir aos eventos sem ultrapassar o limite simultaneo")
	view.free()

func _test_shot_sound() -> void:
	var sound = SoundManager.new()
	root.add_child(sound)
	sound.review_policy = TestReviewPolicy.new()
	_check(sound.streams.size() == 2 and sound.streams.has("audio_armor") and sound.streams.has("audio_execution"), "Somente as duas amostras aprovadas devem carregar no gameplay")
	_check(not sound.streams.has("laser_large_1") and not sound.streams.has("creature_roar"), "Sons rejeitados do acervo nao podem permanecer ativos")
	var layers_before := int(sound.layer_play_count)
	sound.play_event({"type": "shot", "bullets": 12})
	sound.play_event({"type": "shot", "bullets": 12})
	_check(sound.play_count == 2 and sound.layer_play_count == layers_before + 1, "Tiro deve reutilizar a amostra aprovada com limite de frequencia")
	sound.free()

func _test_audio_layers_and_danger() -> void:
	var sound = SoundManager.new()
	root.add_child(sound)
	sound.review_policy = TestReviewPolicy.new()
	_check(sound.pools.size() == 3 and sound.queued_notes.is_empty(), "Audio aprovado deve usar pools e fila para cadencia audiovisual")
	var layers_before := int(sound.layer_play_count)
	sound.play_event({"type": "shield_break"})
	sound.play_event({"type": "armor_break"})
	sound.play_event({"type": "execution"})
	_check(int(sound.layer_play_count) == layers_before + 3, "Escudo, armadura e execucao devem reutilizar somente as fontes aprovadas")
	var power_layers_before := int(sound.layer_play_count)
	sound.play_event({"type": "plasma_beam"})
	sound._process(0.2)
	sound.play_event({"type": "orbital_strike"})
	sound.play_event({"type": "theme_shift", "stage": 2})
	sound._process(1.0)
	_check(int(sound.layer_play_count) >= power_layers_before + 5, "Impactos grandes e troca cromatica devem criar camadas usando apenas fontes aprovadas")
	var mechanics_layers_before := int(sound.layer_play_count)
	sound.play_event({"type": "portal_open"})
	sound.play_event({"type": "mirror_break"})
	sound._process(0.2)
	sound.play_event({"type": "electric_circuit", "targets": [300.0, 500.0, 700.0]})
	sound.play_event({"type": "auto_upgrade"})
	_check(int(sound.layer_play_count) >= mechanics_layers_before + 4, "Portal, espelho, circuito e confirmacao devem usar amostras aprovadas")
	var boss_layers_before := int(sound.layer_play_count)
	sound.play_event({"type": "rank_up", "index": 2})
	sound.play_event({"type": "record_broken"})
	sound._process(1.0)
	sound.play_event({"type": "boss_phase", "phase": 2})
	sound._process(0.2)
	sound.play_event({"type": "boss_defeated"})
	sound._process(1.0)
	_check(int(sound.layer_play_count) >= boss_layers_before + 10, "Patente, recorde e chefe devem tocar sequencias coloridas sem reativar sons rejeitados")
	sound.free()

func _test_difficulty_curve() -> void:
	var model = RunModel.new(catalog, 12)
	var early: Dictionary = model.difficulty_snapshot(1)
	var late: Dictionary = model.difficulty_snapshot(30)
	_check(float(late.hp) > float(early.hp), "Vida inimiga deve crescer com o tempo")
	_check(float(late.defense) > float(early.defense), "Defesa inimiga deve crescer com o tempo")
	_check(float(late.spawn_interval) < float(early.spawn_interval), "Quantidade deve crescer pela frequencia de spawn")
	_check(float(late.speed) > float(early.speed) * 1.25, "Velocidade deve crescer perceptivelmente com os niveis")
	_check(float(late.speed) <= float(early.speed) * 1.48 + 0.01, "Velocidade base deve manter teto antes dos arquetipos")

func _test_validation_gallery() -> void:
	var test_path := "user://validation_reviews_test.cfg"
	var absolute_path := ProjectSettings.globalize_path(test_path)
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(absolute_path)
	var gallery = ValidationGallery.new()
	gallery.review_path = test_path
	root.add_child(gallery)
	_check(gallery.entries.size() == 47, "Galeria deve catalogar audio atual, VFX, tiros, inimigos e cenarios")
	_check(gallery.entries.filter(func(entry: Dictionary) -> bool: return str(entry.category) == "Áudio").size() == 12, "Galeria deve mostrar somente as fontes aprovadas e as novas variacoes")
	_check(gallery.entries.filter(func(entry: Dictionary) -> bool: return str(entry.category) == "VFX").size() == 13, "Galeria deve separar os efeitos visuais")
	_check(gallery.entries.filter(func(entry: Dictionary) -> bool: return str(entry.category) == "Tiros").size() == 3, "Galeria deve explicar as formas de tiro")
	_check(gallery.entries.filter(func(entry: Dictionary) -> bool: return str(entry.category) == "Inimigos").size() == 14, "Galeria deve mostrar os quatorze modelos de inimigos")
	_check(gallery.entries.filter(func(entry: Dictionary) -> bool: return str(entry.category) == "Cenários").size() == 5, "Galeria deve mostrar os cinco temas de cenario")
	_check(gallery.entries.filter(func(entry: Dictionary) -> bool: return not str(entry.get("image", "")).is_empty()).all(func(entry: Dictionary) -> bool: return ResourceLoader.exists(str(entry.image))), "Imagens de inimigos e cenarios devem existir")
	gallery.set_review("audio_variant_shot", gallery.STATUS_APPROVED)
	gallery.set_review("vfx_explosion", gallery.STATUS_REJECTED)
	_check(gallery.get_review("audio_variant_shot") == gallery.STATUS_APPROVED and gallery.get_review("vfx_explosion") == gallery.STATUS_REJECTED, "Galeria deve registrar aprovacao e rejeicao")
	gallery.category_filter.select(2)
	gallery.status_filter.select(0)
	gallery._refresh_list()
	_check(gallery.visible_entries.size() == 13, "Filtro de categoria deve mostrar apenas VFX")
	gallery.category_filter.select(0)
	gallery.status_filter.select(1)
	gallery._refresh_list()
	_check(gallery.visible_entries.size() == 1 and str(gallery.visible_entries[0].id) == "audio_variant_shot", "Filtro de situacao deve mostrar apenas aprovados")
	gallery.free()
	var reloaded = ValidationGallery.new()
	reloaded.review_path = test_path
	root.add_child(reloaded)
	_check(reloaded.get_review("audio_variant_shot") == reloaded.STATUS_APPROVED and reloaded.get_review("vfx_explosion") == reloaded.STATUS_REJECTED, "Validacoes devem persistir apos reabrir")
	reloaded.free()
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(absolute_path)

func _enemy(id_value: int, x_value: float, hp_value: float, defense_value: float, elite_value: bool) -> Dictionary:
	return {
		"id": id_value,
		"name": "Teste",
		"x": x_value,
		"hp": hp_value,
		"max_hp": hp_value,
		"kind": "marcher",
		"color": "#30D5C8",
		"shield": 0.0,
		"max_shield": 0.0,
		"defense": defense_value,
		"speed": 72.0,
		"regen_ratio": 0.0,
		"split_count": 0,
		"fragment_hp_ratio": 0.0,
		"points_multiplier": 1.0,
		"grace": 0.0,
		"elite": elite_value,
		"dead": false,
	}

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
