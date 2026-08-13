extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var instance = scene.instantiate()
	root.add_child(instance)
	_check(instance.hud.mode_overlay.visible and instance.active_mode == "menu", "Jogo deve iniciar na selecao de modo")
	_check(float(instance.ghost_snapshot.get("score", 0.0)) >= 1.0e100, "Menu deve carregar a run Fantasma mais forte registrada")
	instance.set_process(false)
	instance._on_mode_selected("defense")
	_check(not instance.hud.mode_overlay.visible and instance.active_mode == "defense", "Selecao deve iniciar o modo Defesa")

	_check(is_equal_approx(instance.battle_speed, 1.0), "A batalha deve iniciar em 1x")
	_check(instance.hud.speed_buttons.size() == 4, "O HUD deve oferecer 1x, 2x, 4x e 8x")
	_check(instance.hud.speed_panel.get_index() == instance.hud.root_control.get_child_count() - 1, "O seletor deve permanecer acima do draft")

	instance.hud._on_speed_pressed(2.0)
	_check(is_equal_approx(instance.battle_speed, 2.0), "O botao 2x deve alterar a velocidade")
	instance._on_card_selected(0)
	var before := float(instance.model.elapsed)
	instance._process(0.5)
	_check(is_equal_approx(instance.model.elapsed - before, 1.0), "2x deve duplicar o tempo simulado")

	instance.hud._on_speed_pressed(4.0)
	before = float(instance.model.elapsed)
	instance._process(0.25)
	_check(is_equal_approx(instance.model.elapsed - before, 1.0), "4x deve quadruplicar o tempo simulado")
	instance.hud._on_speed_pressed(8.0)
	before = float(instance.model.elapsed)
	instance._process(0.125)
	_check(is_equal_approx(instance.model.elapsed - before, 1.0), "8x deve octuplicar o tempo simulado")
	instance._start_new_run()
	_check(is_equal_approx(instance.battle_speed, 8.0), "Reiniciar deve preservar a velocidade escolhida")
	_check(is_equal_approx(instance.hud.battle_speed, 8.0), "O destaque visual deve acompanhar a velocidade preservada")

	instance._on_battle_speed_selected(3.0)
	_check(is_equal_approx(instance.battle_speed, 8.0), "Velocidades fora de 1x, 2x, 4x e 8x devem ser rejeitadas")
	instance._apply_feedback({"type": "massacre", "kills": 8})
	_check(instance.impact_freeze_remaining > 0.0 and instance.impact_freeze_remaining < 0.06, "8x deve reduzir congelamento de impacto")
	instance._apply_feedback({"type": "combo_tier", "multiplier": 4.0})
	_check(instance.slow_motion_remaining > 0.0, "Novo recorde de combo deve ativar camera lenta")
	instance.world.play_event({"type": "shot", "railgun": true, "bullets": 1, "projectiles": 1})
	_check(instance.world.shake_remaining > 0.0, "Railgun deve ativar tremor controlado")
	instance.world.play_event({"type": "shot", "target_x": 820.0, "chain_targets": [730.0, 640.0], "bullets": 1, "projectiles": 1})
	_check(instance.world.electric_arcs.size() == 2, "Corrente eletrica deve criar arcos visuais entre os alvos")
	instance.world.play_event({"type": "plasma_beam"})
	_check(instance.world.plasma_remaining > 0.0, "Plasma deve ocupar visualmente todo o corredor")
	instance.world.play_event({"type": "theme_shift", "stage": 1})
	_check(instance.world.theme_flash > 0.0, "Marco de placar deve piscar a paleta do mapa")
	instance.world.play_event({"type": "projectile_spectrum", "gain": 4})
	_check(instance.world.spectrum_remaining > 0.0, "Aumento de projeteis deve ativar explosao cromatica")
	instance.world.play_event({"type": "high_stakes_unlocked"})
	_check(instance.world.distortion_remaining >= 0.65, "Limiar apocaliptico deve distorcer a sala")
	instance.hud.play_event({"type": "combo_tier", "factor": 2.0, "multiplier": 512.0})
	_check(instance.hud.multiplier_label.visible and instance.hud.multiplier_label.text.contains("x2"), "HUD deve mostrar quanto o multiplicador acabou de crescer")
	instance.hud.play_event({"type": "shot", "damage": 987654321.0, "critical": true})
	_check(instance.hud.damage_label.visible and instance.hud.damage_label.text.contains("CRITICO"), "Dano critico alto deve aparecer sem poluir cada inimigo")
	var legendary_offers: Array[Dictionary] = []
	for card_id in ["plasma_lance", "orbital_hammer", "temporal_reversal"]:
		legendary_offers.append(instance.catalog.get_card(card_id).duplicate(true))
	instance.hud.show_draft(legendary_offers, false)
	_check(instance.hud.legendary_overlay.visible and instance.hud.legendary_label.text.contains("LENDARIO"), "Draft lendario deve ocupar a tela brevemente")
	var heroic_offers: Array[Dictionary] = []
	for card_id in ["heroic_thousand_portals", "heroic_impossible_return", "heroic_absolute_storm"]:
		heroic_offers.append(instance.catalog.get_card(card_id).duplicate(true))
	instance.hud.show_draft(heroic_offers, false)
	_check(instance.hud.draft_title.text.contains("RUPTURA HEROICA") and instance.hud.legendary_label.text.contains("HEROICA"), "Draft Heroico deve romper a apresentacao normal")
	instance.world.play_event({"type": "draft", "kind": "heroic"})
	_check(instance.world.heroic_freeze_remaining > 0.0, "Ruptura Heroica deve congelar e dessaturar o corredor")
	instance._on_mode_selected("invasion")
	_check(instance.active_mode == "invasion" and instance.model.is_invasion_mode() and instance.model.offers.size() == 3, "Menu deve iniciar o modo Fantasma com tres compras")
	instance._on_card_selected(0)
	before = float(instance.model.elapsed)
	instance._process(0.125)
	_check(is_equal_approx(instance.model.elapsed - before, 1.0), "8x deve acelerar tambem o modo Invasao")

	if failures.is_empty():
		print("SPEED_CONTROL_OK checks=28 modes+speed+freeze+slowmo+shake+electric+plasma+theme+damage+legendary+heroic+invasion")
		quit(0)
	else:
		for failure in failures:
			push_error("SPEED_CONTROL_FAILURE: " + failure)
		quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
