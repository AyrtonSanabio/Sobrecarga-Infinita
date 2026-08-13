extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var instance := scene.instantiate()
	root.add_child(instance)
	for _frame in 5:
		await process_frame
	var error := _save_viewport("res://artifacts/mode-preview.png")
	if error != OK:
		push_error("CAPTURE_FAILURE mode: %s" % error_string(error))
		quit(1)
		return
	instance._on_mode_selected("defense")
	for _frame in 30:
		await process_frame
	error = _save_viewport("res://artifacts/preview.png")
	if error != OK:
		push_error("CAPTURE_FAILURE draft: %s" % error_string(error))
		quit(1)
		return
	instance._on_card_selected(0)
	for _tick in 130:
		instance.model.step(0.05)
		for event in instance.model.drain_events():
			instance.world.play_event(event)
			instance.hud.play_event(event)
			instance.sound.play_event(event)
	instance.hud.update_from_model(instance.model, instance.catalog)
	await process_frame
	error = _save_viewport("res://artifacts/combat-preview.png")
	if error != OK:
		push_error("CAPTURE_FAILURE combat: %s" % error_string(error))
		quit(1)
		return
	instance.set_process(false)
	_setup_advanced_preview(instance)
	instance.hud.update_from_model(instance.model, instance.catalog)
	await process_frame
	error = _save_viewport("res://artifacts/advanced-combat-preview.png")
	if error == OK:
		_setup_frenzy_preview(instance)
		await process_frame
		error = _save_viewport("res://artifacts/frenzy-preview.png")
	if error == OK:
		_setup_mechanics_preview(instance)
		for _frame in 3:
			await process_frame
		error = _save_viewport("res://artifacts/mechanics-preview.png")
	if error == OK:
		instance.hud.reset_display()
		var legendary_cards: Array[Dictionary] = [
			instance.catalog.get_card("plasma_lance").duplicate(true),
			instance.catalog.get_card("orbital_hammer").duplicate(true),
			instance.catalog.get_card("temporal_reversal").duplicate(true),
		]
		instance.hud.show_draft(legendary_cards, false)
		for _frame in 10:
			await process_frame
		error = _save_viewport("res://artifacts/legendary-preview.png")
	if error == OK:
		instance.hud.reset_display()
		var heroic_cards: Array[Dictionary] = [
			instance.catalog.get_card("heroic_thousand_portals").duplicate(true),
			instance.catalog.get_card("heroic_impossible_return").duplicate(true),
			instance.catalog.get_card("heroic_absolute_storm").duplicate(true),
		]
		instance.world.play_event({"type": "draft", "kind": "heroic"})
		instance.hud.show_draft(heroic_cards, false)
		for _frame in 5:
			await process_frame
		error = _save_viewport("res://artifacts/heroic-preview.png")
	if error == OK:
		_setup_boss_preview(instance)
		for _frame in 5:
			await process_frame
		error = _save_viewport("res://artifacts/boss-preview.png")
	if error == OK:
		instance.hud.play_event({"type": "rank_up", "rank": {"name": "NIVEL SOLAR", "color": "#FFF27A"}, "index": 2})
		instance.world.play_event({"type": "rank_up", "index": 2})
		for _frame in 4:
			await process_frame
		error = _save_viewport("res://artifacts/rank-preview.png")
	if error == OK:
		_setup_invasion_preview(instance)
		for _frame in 8:
			await process_frame
		error = _save_viewport("res://artifacts/invasion-preview.png")
	var sound_plays: int = instance.sound.play_count
	if error == OK and sound_plays > 0:
		instance.queue_free()
		await process_frame
		print("CAPTURE_OK mode+draft+combat+advanced+frenzy+mechanics+legendary+heroic+boss+rank+invasion+shot_sound plays=%d" % sound_plays)
		quit(0)
	else:
		push_error("CAPTURE_FAILURE combat/audio: %s plays=%d" % [error_string(error), sound_plays])
		quit(1)

func _setup_advanced_preview(instance) -> void:
	var model = instance.model
	model.current_level = 12
	model.state = "combat"
	model.enemies.clear()
	var wanted := ["armored", "unstable", "incubator", "colossus", "berserker", "marcher"]
	var selected := {}
	for _attempt in 240:
		var enemy: Dictionary = model._spawn_enemy(false)
		var kind := str(enemy.kind)
		if wanted.has(kind) and not selected.has(kind):
			selected[kind] = enemy
		if selected.size() == wanted.size():
			break
	model.enemies.clear()
	var display_kinds := ["armored", "unstable", "incubator", "colossus", "berserker"]
	for index in display_kinds.size():
		var enemy: Dictionary = selected[display_kinds[index]]
		enemy.dead = false
		enemy.elite = false
		enemy.x = 500.0 + index * 90.0
		if str(enemy.kind) == "colossus":
			enemy.hp = float(enemy.max_hp) * 0.58
			model._update_enemy_damage_state(enemy)
		if str(enemy.kind) == "berserker":
			enemy.hp = float(enemy.max_hp) * 0.35
			model._update_enemy_damage_state(enemy)
		model.enemies.append(enemy)
	var fusion_a: Dictionary = selected.marcher
	var fusion_b: Dictionary = fusion_a.duplicate(true)
	fusion_b.id = model.next_enemy_id
	model.next_enemy_id += 1
	fusion_a.x = 930.0
	fusion_b.x = 938.0
	fusion_a.fusion_cooldown = 0.0
	fusion_b.fusion_cooldown = 0.0
	model._fuse_enemies(fusion_a, fusion_b, model.enemy_data.fusion)
	model.enemies.append(fusion_a if not bool(fusion_a.dead) else fusion_b)
	model.overdrive_active_remaining = 3.2
	model.jackpot_ready = true
	model.overkill_bank = 12840.0

func _setup_frenzy_preview(instance) -> void:
	var model = instance.model
	model.score = 128_450_780
	model.next_card_score = 200_000_000
	model.score_theme_stage = 1
	model.combo_count = 340
	model.combo_remaining = float(model.stats.combo_timeout)
	model.stats.plasma_enabled = 1.0
	model.stats.chain = 4.0
	instance.hud.update_from_model(model, instance.catalog)
	var shot_event := {
		"type": "shot",
		"serial": 99,
		"target_x": 850.0,
		"chain_targets": [760.0, 680.0, 590.0, 510.0],
		"bullets": 128,
		"projectiles": 8,
		"damage": 987654321.0,
		"critical": true,
		"railgun": true,
	}
	instance.world.play_event(shot_event)
	instance.hud.play_event(shot_event)
	instance.world.play_event({"type": "plasma_beam"})
	instance.hud.play_event({"type": "plasma_beam", "damage": 45678900.0})
	instance.world.play_event({"type": "theme_shift", "stage": 1})
	instance.hud.play_event({"type": "combo_tier", "factor": 2.0, "multiplier": 512.0})

func _setup_mechanics_preview(instance) -> void:
	var model = instance.model
	instance.hud.reset_display()
	model.state = "combat"
	for card_id in ["returning_chamber", "flanking_portal", "mirrored_gallery", "collective_short_circuit", "closed_circuit", "heroic_thousand_portals", "heroic_mirror_corridor"]:
		model._apply_card(instance.catalog.get_card(card_id))
	model.score = 8_420_000_000
	model.next_card_score = 9_800_000_000
	model.score_theme_stage = 2
	model.combo_count = 680
	model.combo_remaining = float(model.stats.combo_timeout)
	instance.hud.update_from_model(model, instance.catalog)
	var portal_shots: Array[Dictionary] = []
	for portal in model.portals:
		portal_shots.append({"from": float(portal.x), "to": 810.0})
	var mirror_shots: Array[Dictionary] = []
	for mirror in model.mirrors:
		mirror_shots.append({"from": 1000.0, "mirror": float(mirror.x), "to": 760.0, "growth": 2.4})
	var shot_event := {
		"type": "shot",
		"serial": 140,
		"target_x": 850.0,
		"chain_targets": [780.0, 700.0, 620.0, 540.0],
		"return_targets": [470.0, 570.0, 670.0, 770.0],
		"portal_shots": portal_shots,
		"mirror_shots": mirror_shots,
		"electric_layers": 4,
		"bullets": 256,
		"projectiles": 12,
		"damage": 4_800_000_000.0,
		"critical": true,
		"railgun": true,
	}
	instance.world.play_event(shot_event)
	instance.hud.play_event(shot_event)
	instance.world.play_event({"type": "electric_circuit", "targets": [850.0, 780.0, 700.0, 620.0, 540.0], "layers": 4})
	instance.hud.play_event({"type": "electric_circuit", "targets": [850.0, 780.0, 700.0, 620.0, 540.0]})

func _setup_boss_preview(instance) -> void:
	var model = instance.model
	instance.hud.reset_display()
	model.state = "combat"
	model.enemies.clear()
	model.current_level = 20
	model.score = 1.0e12
	model.next_card_score = 1.2e12
	model.score_rank_index = 2
	model.score_theme_stage = 4
	var core: Dictionary = model._spawn_boss("leviathan")
	for enemy in model.enemies:
		enemy.x = 480.0 + int(enemy.get("boss_segment", 0)) * 13.0 if not bool(enemy.get("boss_core", false)) else 466.0
	core.hp = float(core.max_hp) * 0.72
	instance.world.set_model(model)
	instance.hud.update_from_model(model, instance.catalog)
	instance.hud.play_event({"type": "boss_spawn", "x": 466.0, "name": model.active_boss_name, "segments": 5, "adaptation_multiplier": 1840.0})
	instance.world.play_event({"type": "boss_spawn", "x": 466.0, "name": model.active_boss_name, "segments": 5, "adaptation_multiplier": 1840.0})
	instance.sound.play_event({"type": "boss_spawn"})

func _setup_invasion_preview(instance) -> void:
	instance._on_mode_selected("invasion")
	var model = instance.model
	model.select_offer(0)
	for card_id in ["doubling_horde", "transfinite_carapace", "phase_membrane", "fractal_mitosis", "corpse_nemesis", "recursive_midpoint"]:
		model._apply_card(instance.invasion_catalog.get_card(card_id))
	model.cards_chosen = 9
	model.biomass = model.next_purchase_cost * 0.72
	model.enemies.clear()
	for index in 18:
		var creature: Dictionary = model._make_creature(170.0 + index * 39.0, 1.0 + index * 0.12, false)
		creature.grace = 0.0
		model.enemies.append(creature)
	model._maybe_spawn_nemesis(520.0)
	model._flush_pending_spawns()
	model.max_progress = 910.0
	instance.world.set_model(model)
	instance.hud.update_from_model(model, instance.invasion_catalog)
	instance.world.play_event({"type": "shot", "serial": 880, "target_x": 890.0, "chain_targets": [820.0, 750.0, 680.0, 610.0], "portal_shots": model._construct_shots(model.portals, 820.0), "mirror_shots": model._mirror_shots(760.0), "bullets": 999, "projectiles": 24, "critical": true, "railgun": true})
	instance.world.play_event({"type": "near_breach", "x": 910.0, "distance": 90.0})
	instance.hud.play_event({"type": "near_breach", "x": 910.0, "distance": 90.0})
	instance.sound.play_event({"type": "near_breach"})

func _save_viewport(path: String) -> Error:
	var image := root.get_viewport().get_texture().get_image()
	if image == null:
		return ERR_UNAVAILABLE
	return image.save_png(path)
