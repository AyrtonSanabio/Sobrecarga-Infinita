extends CanvasLayer

signal card_selected(index: int)
signal restart_requested
signal battle_speed_selected(multiplier: float)
signal mode_selected(mode: String)
signal menu_requested
signal validation_requested
signal resume_requested
signal quit_requested

var root_control: Control
var score_label: Label
var combo_label: Label
var level_label: Label
var time_label: Label
var next_card_label: Label
var progress_bar: ProgressBar
var build_label: Label
var stats_label: Label
var draft_overlay: ColorRect
var draft_title: Label
var cards_row: HBoxContainer
var result_overlay: ColorRect
var result_title: Label
var result_text: Label
var card_buttons: Array[Button] = []
var display_score := 0.0
var score_pulse_tween: Tween
var ui_font: SystemFont
var speed_buttons: Dictionary = {}
var battle_speed := 1.0
var speed_panel: VBoxContainer
var overdrive_bar: ProgressBar
var power_label: Label
var legendary_overlay: ColorRect
var legendary_panel: Panel
var legendary_label: Label
var rupture_lines: Array[ColorRect] = []
var feedback_label: Label
var feedback_tween: Tween
var multiplier_label: Label
var damage_label: Label
var screen_flash: ColorRect
var screen_flash_tween: Tween
var multiplier_tween: Tween
var damage_tween: Tween
var peak_damage_display := 0.0
var current_model = null
var rank_label: Label
var rank_tween: Tween
var boss_panel: Panel
var boss_label: Label
var boss_bar: ProgressBar
var mode_overlay: ColorRect
var mode_ghost_label: Label
var restart_button: Button
var invasion_hud_style := false
var pause_overlay: ColorRect

func _ready() -> void:
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Bahnschrift", "Rajdhani", "Segoe UI"])
	_build_theme()
	_build_runtime_hud()
	_build_draft()
	_build_result()
	_build_mode_select()
	_build_feedback_overlays()
	_build_speed_controls()
	_build_pause_menu()

func update_from_model(model, catalog) -> void:
	current_model = model
	if model.has_method("is_invasion_mode") and bool(model.is_invasion_mode()):
		_set_invasion_hud_style(true)
		_update_invasion(model)
		return
	_set_invasion_hud_style(false)
	display_score = lerpf(display_score, float(model.score), 0.22)
	score_label.text = model.format_score(display_score)
	score_label.add_theme_color_override("font_color", _score_color(int(model.score_theme_stage)))
	var multiplier: float = model.get_current_multiplier()
	combo_label.text = "SEQUENCIA %d  |  x%s" % [model.combo_count, _format_multiplier(multiplier)]
	combo_label.modulate = Color("#FFB547") if multiplier > 1.0 else Color("#81A6A8")
	level_label.text = "NIVEL DE AMEACA  %02d" % model.current_level
	time_label.text = _format_time(model.elapsed)
	var queue_text := "  //  %d NA FILA" % model.get_card_queue_size() if model.get_card_queue_size() > 0 else ""
	next_card_label.text = "PROXIMA CARTA  %s / %s%s" % [model.format_score(model.score), model.format_score(model.next_card_score), queue_text]
	progress_bar.value = model.get_progress_to_card() * 100.0
	stats_label.text = "DANO  %s\nCADENCIA  %.1f/s\nALCANCE  %d / %d\nPROJETEIS  %d\nPERFURACAO  %d\nAREA  %d\nCRITICO  %d%%" % [
		_format_compact(float(model.stats.damage)),
		float(model.get_effective_attack_rate()),
		roundi(float(model.stats.weapon_range)),
		roundi(float(model.MAX_WEAPON_RANGE)),
		model.get_effective_projectiles(),
		roundi(float(model.stats.pierce)),
		roundi(float(model.stats.area_radius)),
		roundi(float(model.stats.crit_chance) * 100.0),
	]
	overdrive_bar.value = model.get_overdrive_progress() * 100.0
	var overdrive_text := "SOBRECARGA ATIVA  %.1fs" % float(model.overdrive_active_remaining) if float(model.overdrive_active_remaining) > 0.0 else "SOBRECARGA  %d%%" % roundi(model.get_overdrive_progress() * 100.0)
	var jackpot_text := "PRONTO" if bool(model.jackpot_ready) else "%d/%d" % [int(model.jackpot_streak), roundi(float(model.stats.jackpot_threshold))]
	var powers: Array[String] = []
	if float(model.stats.plasma_enabled) > 0.0: powers.append("PLASMA %.1fs" % float(model.plasma_timer))
	if float(model.stats.orbital_enabled) > 0.0: powers.append("ORBITAL %.1fs" % float(model.orbital_timer))
	if float(model.stats.temporal_enabled) > 0.0: powers.append("TEMPO %.1fs" % float(model.temporal_timer))
	var power_cooldowns := "\n" + "  |  ".join(powers) if not powers.is_empty() else ""
	var constructs: Dictionary = model.get_construct_summary()
	var constructs_text := "PORTAIS %d [CARGA %d]  |  ESPELHOS %d [CARGA %d]  |  HEROICAS %d/3" % [int(constructs.portals), int(constructs.portal_charge), int(constructs.mirrors), int(constructs.mirror_charge), int(model.get_heroic_count())]
	var risk_text := "PRESSAO x%s  |  VIDA x%s  |  VEL x%s  |  ESCUDO +%d%%" % [_format_multiplier(float(model.get_reactive_pressure()) * float(model.stats.risk_spawn_multiplier)), _format_multiplier(float(model.stats.enemy_hp_multiplier)), _format_multiplier(float(model.stats.enemy_speed_multiplier)), roundi(float(model.stats.enemy_shield_ratio) * 100.0)]
	power_label.text = "%s\n%s\n%s\nBANCO %s  |  JACKPOT %s%s" % [overdrive_text, constructs_text, risk_text, _format_compact(float(model.overkill_bank)), jackpot_text, power_cooldowns]
	power_label.modulate = Color("#FFB547") if float(model.overdrive_active_remaining) > 0.0 else Color("#8FC7C5")
	var build_lines: Array[String] = ["BUILD ATUAL"]
	for entry in model.get_build_summary(6):
		build_lines.append("%s  x%d" % [str(entry.name).to_upper(), int(entry.level)])
	if build_lines.size() == 1:
		build_lines.append("AGUARDANDO PROTOCOLO")
	build_label.text = "\n".join(build_lines)
	var boss: Dictionary = model.get_boss_summary()
	if bool(model.boss_pending):
		boss_panel.visible = true
		next_card_label.visible = false
		boss_label.text = "CONVERGENCIA COSMICA  //  FORMANDO AMEACA"
		boss_bar.value = clampf(float(model.boss_convergence_remaining) / float(model.BOSS_CONVERGENCE_TIME), 0.0, 1.0) * 100.0
	elif not boss.is_empty():
		boss_panel.visible = true
		next_card_label.visible = false
		boss_label.text = "%s  //  FASE %d  //  %d PARTES  //  DIST %d/%d" % [str(boss.name).to_upper(), int(boss.phase), int(boss.parts), roundi(float(boss.travel)), roundi(float(boss.target_travel))]
		boss_bar.value = clampf(float(boss.durability) / maxf(1.0, float(boss.maximum)), 0.0, 1.0) * 100.0
	else:
		boss_panel.visible = false
		next_card_label.visible = true

func _update_invasion(model) -> void:
	display_score = lerpf(display_score, float(model.biomass), 0.24)
	score_label.text = "BIOMASSA  %s" % model.format_score(display_score)
	score_label.add_theme_color_override("font_color", Color("#FF6B8A"))
	combo_label.text = "ENXAME ATIVO %d  |  PERDAS %s  |  PROGRESSO %d%%" % [model.enemies.size(), model.format_score(float(model.deaths)), roundi(float(model.max_progress) / float(model.CORRIDOR_LENGTH) * 100.0)]
	combo_label.modulate = Color("#FFB547") if float(model.max_progress) >= 850.0 else Color("#FF9BB0")
	level_label.text = "MODO INVASAO  //  MUTACAO %02d" % model.cards_chosen
	time_label.text = "RESTANTE  %s" % _format_time(model.get_time_remaining())
	next_card_label.visible = true
	next_card_label.text = "PROXIMA COMPRA  %s / %s" % [model.format_score(float(model.biomass)), model.format_score(float(model.next_purchase_cost))]
	progress_bar.value = model.get_purchase_progress() * 100.0
	overdrive_bar.value = clampf(float(model.max_progress) / float(model.CORRIDOR_LENGTH), 0.0, 1.0) * 100.0
	var swarm: Dictionary = model.get_swarm_summary()
	stats_label.text = "VIDA  x%s\nVELOCIDADE  x%s\nQUANTIDADE  x%s\nESCUDO  +%s%%\nFASE  %d IMPACTOS\nCRESCIMENTO  +%.1f%%/MORTE" % [
		_format_multiplier(float(swarm.hp)),
		_format_multiplier(float(swarm.speed)),
		_format_multiplier(float(swarm.quantity)),
		_format_multiplier(float(swarm.shield) * 100.0),
		int(swarm.phase),
		float(swarm.growth) * 100.0,
	]
	power_label.text = "FANTASMA MAIS FORTE\n%s\nPLACAR %s  |  DPS %s  |  ADAPTACAO x%s\nPORTAIS %d  |  ESPELHOS %d  |  NEMESIS %d" % [
		model.get_ghost_name(),
		model.format_score(model.get_ghost_score()),
		model.format_score(float(model.defense_dps) * float(model.creature_stats.ghost_damage_multiplier)),
		_format_multiplier(model.get_ghost_adaptation()),
		model.portals.size(),
		model.mirrors.size(),
		int(swarm.nemesis),
	]
	power_label.modulate = Color("#FF9BB0")
	var build_lines: Array[String] = ["MUTACOES COMPRADAS"]
	for entry in model.get_build_summary(6):
		build_lines.append("%s  x%d" % [str(entry.name).to_upper(), int(entry.level)])
	if build_lines.size() == 1:
		build_lines.append("ESCOLHA A PRIMEIRA MUTACAO")
	build_label.text = "\n".join(build_lines)
	boss_panel.visible = false

func _set_invasion_hud_style(enabled: bool) -> void:
	if invasion_hud_style == enabled:
		return
	invasion_hud_style = enabled
	if enabled:
		overdrive_bar.add_theme_stylebox_override("background", _flat_style(Color("#241018"), Color("#713044"), 1, 4))
		overdrive_bar.add_theme_stylebox_override("fill", _flat_style(Color("#FF506D"), Color("#FFD0DA"), 1, 4))
	else:
		overdrive_bar.add_theme_stylebox_override("background", _flat_style(Color("#211B13"), Color("#684A25"), 1, 4))
		overdrive_bar.add_theme_stylebox_override("fill", _flat_style(Color("#FF8E32"), Color("#FFD27A"), 1, 4))

func show_draft(offers: Array[Dictionary], opening: bool, invasion: bool = false, biomass: float = 0.0) -> void:
	draft_overlay.visible = true
	var heroic := offers.any(func(card: Dictionary) -> bool: return str(card.get("rarity", "common")) in ["heroic", "apex"])
	var high_stakes := offers.any(func(card: Dictionary) -> bool: return bool(card.get("high_stakes", false)))
	draft_overlay.color = Color(0.10, 0.008, 0.025, 0.96) if invasion else (Color(0.025, 0.025, 0.035, 0.96) if heroic else (Color(0.12, 0.018, 0.015, 0.94) if high_stakes else Color(0.015, 0.055, 0.068, 0.91)))
	draft_title.text = ("COMPRA DE INVASAO  //  BIOMASSA %s" % _format_compact(biomass)) if invasion else ("RUPTURA HEROICA  //  ESCOLHA UMA NOVA REGRA" if heroic else ("PROTOCOLOS APOCALIPTICOS  //  PODER EXIGE AMEACA" if high_stakes else ("ESCOLHA O PROTOCOLO INICIAL" if opening else "MARCO ATINGIDO  //  ESCOLHA UM UPGRADE")))
	draft_title.add_theme_color_override("font_color", Color("#FF6B8A") if invasion else (Color("#E8FFFF") if heroic else (Color("#FF674D") if high_stakes else Color("#35F2DB"))))
	for button in card_buttons:
		button.queue_free()
	card_buttons.clear()
	for index in offers.size():
		var card: Dictionary = offers[index]
		var button := Button.new()
		button.custom_minimum_size = Vector2(318, 392)
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.add_theme_font_size_override("font_size", 19)
		button.add_theme_color_override("font_color", Color("#EAFBF7"))
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_stylebox_override("normal", _card_style(str(card.get("rarity", "common")), false))
		button.add_theme_stylebox_override("hover", _card_style(str(card.get("rarity", "common")), true))
		button.add_theme_stylebox_override("pressed", _card_style(str(card.get("rarity", "common")), true))
		button.add_theme_stylebox_override("focus", _card_style(str(card.get("rarity", "common")), true))
		var role := str(card.get("offer_role", "starter"))
		var role_text := ("SINERGIA DO ENXAME" if role == "synergy" else "NOVA LINHAGEM") if invasion else ("REGRA HEROICA UNICA" if heroic else ("RECOMPENSA ALTA  //  RISCO PERMANENTE" if role == "high_stakes" else ("INICIO" if role == "starter" else ("SINERGIA DA BUILD" if role == "synergy" else "NOVA ROTA"))))
		var cost_text := "\n\nCUSTO  %s BIOMASSA" % _format_compact(float(card.get("cost", 0.0))) if invasion else ""
		button.text = "%s\n\n%s\n\n%s\n\n%s%s" % [
			_rarity_label(str(card.get("rarity", "common"))),
			str(card.name).to_upper(),
			str(card.description),
			role_text,
			cost_text,
		]
		button.pressed.connect(_on_card_pressed.bind(index))
		cards_row.add_child(button)
		card_buttons.append(button)
		button.modulate.a = 0.0
		button.position.y += 38.0
		var tween := create_tween()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_interval(index * 0.08)
		tween.tween_property(button, "modulate:a", 1.0, 0.18)
		tween.parallel().tween_property(button, "position:y", button.position.y - 38.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not card_buttons.is_empty():
		card_buttons[0].grab_focus()
	for card in offers:
		if invasion and str(card.get("rarity", "common")) == "apex":
			_show_heroic_entry(card)
			break
		if str(card.get("rarity", "common")) == "heroic":
			_show_heroic_entry(card)
			break
		if str(card.get("rarity", "common")) == "legendary":
			_show_legendary_entry(card)
			break

func hide_draft() -> void:
	draft_overlay.visible = false

func show_result(model) -> void:
	result_overlay.visible = true
	if model.has_method("is_invasion_mode") and bool(model.is_invasion_mode()):
		result_title.text = "DEFESA ROMPIDA" if bool(model.invasion_won) else "O FANTASMA RESISTIU"
		result_title.add_theme_color_override("font_color", Color("#FFF27A") if bool(model.invasion_won) else Color("#FF765B"))
		result_text.text = "%s\n\nTEMPO DE ASSALTO       %s\nPROGRESSO MAXIMO       %d / 1000\nMUTACOES COMPRADAS     %d\nCRIATURAS PERDIDAS     %s\nPICO DO ENXAME         %d\nNEMESIS GERADOS        %d\nBIOMASSA PRODUZIDA     %s\nDANO ABSORVIDO         %s\nFANTASMA ENFRENTADO    %s\nPLACAR DO FANTASMA     %s" % [
			str(model.defeat_reason),
			_format_time(float(model.elapsed)),
			roundi(float(model.max_progress)),
			int(model.cards_chosen),
			model.format_score(float(model.deaths)),
			int(model.max_active),
			int(model.nemeses_spawned),
			model.format_score(float(model.total_biomass)),
			model.format_score(float(model.total_damage_absorbed)),
			model.get_ghost_name(),
			model.format_score(model.get_ghost_score()),
		]
		restart_button.text = "INVADIR NOVAMENTE"
		return
	result_title.text = "SINAL INTERROMPIDO"
	result_title.add_theme_color_override("font_color", Color("#FF765B"))
	restart_button.text = "REINICIAR IMEDIATAMENTE"
	result_text.text = "UMA UNIDADE ATRAVESSOU O CORREDOR\n\nTEMPO SOBREVIVIDO     %s\nPONTUACAO FINAL       %s\nPATENTE MAXIMA        %s\nRECORDE PESSOAL       %s\nNIVEL ALCANCADO       %d\nCHEFES DESTRUIDOS     %d\nINIMIGOS DESTRUIDOS   %s\nELITES DESTRUIDOS     %s\nMAIOR SEQUENCIA       %s\nCARTAS ESCOLHIDAS     %d\nDANO TOTAL            %s" % [
		_format_time(model.elapsed),
		model.format_score(model.score),
		str(model.get_score_rank().name),
		model.format_score(maxf(float(model.previous_best_score), float(model.score))),
		model.current_level,
		model.bosses_defeated,
		model.format_score(model.kills),
		model.format_score(model.elite_kills),
		model.format_score(model.max_combo),
		model.cards_chosen,
		_format_compact(model.total_damage),
	]

func hide_result() -> void:
	result_overlay.visible = false

func play_event(event: Dictionary) -> void:
	var event_type := str(event.get("type", ""))
	if event_type == "kill":
		if score_pulse_tween != null and score_pulse_tween.is_valid():
			score_pulse_tween.kill()
		score_label.scale = Vector2.ONE
		score_label.pivot_offset = score_label.size * 0.5
		score_pulse_tween = create_tween()
		score_pulse_tween.tween_property(score_label, "scale", Vector2(1.08, 1.08), 0.06)
		score_pulse_tween.tween_property(score_label, "scale", Vector2.ONE, 0.12)
	match event_type:
		"overdrive": _show_feedback("OVERDRIVE", Color("#FFB547"), 34)
		"chain_reaction": _show_feedback("CHAIN REACTION  x%d" % int(event.get("kills", 0)), Color("#35F2DB"), 30)
		"jackpot_ready": _show_feedback("JACKPOT CRITICO PRONTO", Color("#FFF27A"), 28)
		"combo_tier": _show_multiplier_slam(float(event.get("factor", 2.0)), float(event.get("multiplier", 2.0)))
		"card_evolution": _show_feedback("%s\n%s" % [str(event.get("title", "PROTOCOLO EVOLUIDO")), str(event.get("description", ""))], Color("#FFB547"), 26)
		"heroic_evolution":
			_show_feedback("EVOLUCAO HEROICA\n%s" % str(event.get("title", "REGRA ABSOLUTA")), Color("#E8FFFF"), 34)
			_flash_screen(Color("#BFFBFF"), 0.34, 0.48)
		"portal_open": _show_feedback("PORTAL ABERTO", Color("#D46BFF"), 23)
		"portal_overcharge": _show_feedback("PORTAL SOBRECARREGADO", Color("#FF55E8"), 26)
		"mirror_open": _show_feedback("ESPELHO MATERIALIZADO", Color("#DFFFFF"), 23)
		"mirror_overcharge": _show_feedback("RESSONANCIA ESPECULAR", Color("#8DFFFF"), 26)
		"mirror_break": _show_feedback("DESCARGA ESPECULAR  //  ESPELHO PRESERVADO", Color.WHITE, 24)
		"electric_circuit": _show_feedback("CIRCUITO FECHADO  x%d" % (event.get("targets", []) as Array).size(), Color("#8DEBFF"), 26)
		"auto_upgrade":
			var automatic_card: Dictionary = event.get("card", {})
			_show_feedback("UPGRADE AUTOMATICO  //  %s" % str(automatic_card.get("name", "PODER")).to_upper(), Color("#FFF27A"), 22)
		"sequence_guard": _show_feedback("SEQUENCIA PROTEGIDA", Color("#8DEBFF"), 22)
		"combo_decay": _show_feedback("INERCIA DA SEQUENCIA", Color("#FFB547"), 20)
		"emergency_shot": _show_feedback("EXECUCAO DE EMERGENCIA", Color("#FF506D"), 22)
		"score_overflow":
			var overflow_score: String = current_model.format_score(float(event.get("score", 0.0))) if current_model != null else _format_compact(float(event.get("score", 0.0)))
			_show_feedback("PONTUACAO ALTERNATIVA  //  %s" % overflow_score, Color("#FFF27A"), 28)
			_flash_screen(Color("#FFF27A"), 0.34, 0.44)
		"theme_shift": _show_theme_shift(int(event.get("stage", 1)))
		"shot": _consider_damage_callout(event)
		"plasma_beam": _show_feedback("PLASMA TRANSVERSAL  %s" % _format_compact(float(event.get("damage", 0.0))), Color("#71FFF2"), 30)
		"orbital_strike": _show_feedback("IMPACTO ORBITAL  %s" % _format_compact(float(event.get("damage", 0.0))), Color("#FFB547"), 30)
		"temporal_reversal": _show_feedback("REVERSAO TEMPORAL  -%d" % roundi(float(event.get("rewind", 0.0))), Color("#C58CFF"), 28)
		"projectile_spectrum":
			_show_feedback("ESPECTRO BALISTICO  //  +%d PROJETEIS" % int(event.get("gain", 1)), Color("#FFF27A"), 29)
			_flash_screen(Color("#65FFF2"), 0.24, 0.42)
		"high_stakes_unlocked":
			_show_feedback("LIMIAR APOCALIPTICO\nSO VEM PODER BRUTAL AGORA", Color("#FF674D"), 34)
			_flash_screen(Color("#FF3E2F"), 0.46, 0.72)
		"enemy_rule_escalation": _show_feedback("AMEACA REESCRITA", Color("#FF674D"), 24)
		"rank_up":
			var rank: Dictionary = event.get("rank", {})
			_show_rank_announcement("PATENTE DE PONTUACAO\n%s" % str(rank.get("name", "LENDARIO")), Color(str(rank.get("color", "#FFF27A"))))
		"record_broken":
			_show_feedback("RECORDE PESSOAL ROMPIDO  //  %s" % (current_model.format_score(float(event.get("score", 0.0))) if current_model != null else _format_compact(float(event.get("score", 0.0)))), Color("#FFFFFF"), 27)
		"boss_convergence":
			_show_feedback("CONVERGENCIA COSMICA\nO ENXAME ESTA SE FUNDINDO", Color("#D8F58A"), 30)
			_flash_screen(Color("#D8F58A"), 0.28, 0.5)
		"boss_spawn":
			_show_rank_announcement("AMEACA COSMICA\n%s\n%d SEGMENTOS  //  ADAPTACAO x%s" % [str(event.get("name", "ANOMALIA")).to_upper(), int(event.get("segments", 0)), _format_multiplier(float(event.get("adaptation_multiplier", 1.0)))], Color("#E9FF9A"))
		"boss_segment_break": _show_feedback("SEGMENTO ANIQUILADO", Color("#E9FF9A"), 24)
		"boss_phase":
			_show_feedback("FASE %d  //  A FORMA SE ROMPE" % int(event.get("phase", 2)), Color.WHITE, 30)
			_flash_screen(Color("#E9FF9A"), 0.32, 0.42)
		"boss_defeated":
			_show_rank_announcement("CHEFE ANIQUILADO\n%s\nMULTIPLICADOR PERMANENTE x2" % str(event.get("name", "ANOMALIA")).to_upper(), Color("#FFF27A"))
			_flash_screen(Color("#FFF27A"), 0.44, 0.68)
		"boss_reward": _show_feedback("NUCLEO ABSORVIDO  //  %s" % str(event.get("reward", "PODER")).to_upper(), Color("#D8F58A"), 27)
		"near_breach": _show_feedback("QUASE INVASAO  //  %d METROS" % roundi(float(event.get("distance", 0.0))), Color("#FFB547"), 28)
		"near_breach_kill": _show_feedback("ABATIDO NO LIMIAR  //  %d METROS" % roundi(float(event.get("distance", 0.0))), Color("#FF506D"), 26)
		"invasion_nemesis":
			_show_rank_announcement("NEMESIS MATERIALIZADO\nGERACAO %d" % int(event.get("count", 1)), Color("#FF506D"))
			_flash_screen(Color("#FF284F"), 0.42, 0.58)
		"invasion_success":
			_show_rank_announcement("DEFESA ROMPIDA\nO FANTASMA FOI SUPERADO", Color("#FFF27A"))
			_flash_screen(Color("#FFF27A"), 0.58, 0.78)
		"invasion_failed": _show_feedback("O FANTASMA RESISTIU", Color("#FF506D"), 32)
		"invasion_evolution": _show_feedback("MUTACAO EXPONENCIAL  //  NIVEL %d" % int(event.get("level", 3)), Color("#FF6B8A"), 28)
		"invasion_duplicate": _show_feedback("RECURSAO x%d" % int(event.get("count", 1)), Color("#D77BFF"), 24)
		"ghost_construct_hijack": _show_feedback("PORTAIS E ESPELHOS SEQUESTRADOS", Color("#D77BFF"), 30)
		"close_evolution":
			_show_multiplier_slam(float(event.get("factor", 2.0)), pow(float(event.get("factor", 2.0)), int(event.get("count", 1))))
			_flash_screen(Color("#FF506D"), 0.38, 0.5)

func reset_display() -> void:
	display_score = 0.0
	peak_damage_display = 0.0
	for tween in [feedback_tween, multiplier_tween, damage_tween, screen_flash_tween, rank_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	hide_draft()
	hide_result()
	if legendary_overlay != null: legendary_overlay.visible = false
	if feedback_label != null: feedback_label.visible = false
	if multiplier_label != null: multiplier_label.visible = false
	if damage_label != null: damage_label.visible = false
	if screen_flash != null: screen_flash.visible = false
	if rank_label != null: rank_label.visible = false
	if boss_panel != null: boss_panel.visible = false

func set_battle_speed(multiplier: float) -> void:
	battle_speed = multiplier
	for value in speed_buttons:
		var button: Button = speed_buttons[value]
		var selected := is_equal_approx(float(value), battle_speed)
		button.add_theme_color_override("font_color", Color("#071519") if selected else Color("#A8CFCD"))
		button.add_theme_color_override("font_hover_color", Color("#071519") if selected else Color.WHITE)
		button.add_theme_stylebox_override("normal", _speed_style(selected, false))
		button.add_theme_stylebox_override("hover", _speed_style(selected, true))
		button.add_theme_stylebox_override("pressed", _speed_style(true, true))

func _build_theme() -> void:
	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var theme := Theme.new()
	theme.default_font = ui_font
	theme.default_font_size = 18
	root_control.theme = theme
	add_child(root_control)

func _build_runtime_hud() -> void:
	_add_runtime_panel(Rect2(14, 14, 250, 108), Color(0.01, 0.028, 0.045, 0.7), Color(0.2, 0.9, 0.82, 0.52))
	_add_runtime_panel(Rect2(14, 136, 250, 198), Color(0.01, 0.028, 0.045, 0.66), Color(0.2, 0.72, 0.7, 0.38))
	_add_runtime_panel(Rect2(320, 12, 640, 140), Color(0.008, 0.025, 0.042, 0.72), Color(0.25, 0.95, 0.86, 0.52))
	_add_runtime_panel(Rect2(972, 14, 294, 92), Color(0.01, 0.028, 0.045, 0.68), Color(0.2, 0.72, 0.7, 0.42))
	_add_runtime_panel(Rect2(1000, 122, 266, 214), Color(0.01, 0.028, 0.045, 0.66), Color(0.2, 0.78, 0.75, 0.4))
	_add_runtime_panel(Rect2(270, 562, 740, 140), Color(0.012, 0.03, 0.045, 0.7), Color(1.0, 0.56, 0.2, 0.52))

	var score_stack := VBoxContainer.new()
	score_stack.position = Vector2(344, 18)
	score_stack.size = Vector2(592, 132)
	score_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	root_control.add_child(score_stack)

	score_label = Label.new()
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", 50)
	score_label.add_theme_color_override("font_color", Color("#F1FFFC"))
	score_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	score_label.add_theme_constant_override("shadow_offset_x", 3)
	score_label.add_theme_constant_override("shadow_offset_y", 3)
	score_label.text = "0"
	score_stack.add_child(score_label)

	combo_label = Label.new()
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_label.add_theme_font_size_override("font_size", 18)
	combo_label.text = "SEQUENCIA 0  |  x1"
	score_stack.add_child(combo_label)

	progress_bar = ProgressBar.new()
	progress_bar.custom_minimum_size = Vector2(592, 10)
	progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress_bar.show_percentage = false
	progress_bar.add_theme_stylebox_override("background", _flat_style(Color("#102E34"), Color("#24545A"), 1, 5))
	progress_bar.add_theme_stylebox_override("fill", _flat_style(Color("#27D7C3"), Color("#8AFFF0"), 1, 5))
	score_stack.add_child(progress_bar)

	next_card_label = Label.new()
	next_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	next_card_label.add_theme_font_size_override("font_size", 14)
	next_card_label.add_theme_color_override("font_color", Color("#81A6A8"))
	score_stack.add_child(next_card_label)

	boss_panel = Panel.new()
	boss_panel.position = Vector2(360, 162)
	boss_panel.size = Vector2(560, 58)
	boss_panel.add_theme_stylebox_override("panel", _flat_style(Color(0.025, 0.07, 0.065, 0.9), Color("#D8F58A"), 2, 5))
	boss_panel.visible = false
	root_control.add_child(boss_panel)
	boss_label = Label.new()
	boss_label.position = Vector2(12, 6)
	boss_label.size = Vector2(536, 24)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_font_size_override("font_size", 13)
	boss_label.add_theme_color_override("font_color", Color("#E9FF9A"))
	boss_panel.add_child(boss_label)
	boss_bar = ProgressBar.new()
	boss_bar.position = Vector2(14, 35)
	boss_bar.size = Vector2(532, 9)
	boss_bar.show_percentage = false
	boss_bar.add_theme_stylebox_override("background", _flat_style(Color("#091719"), Color("#365549"), 1, 4))
	boss_bar.add_theme_stylebox_override("fill", _flat_style(Color("#D8F58A"), Color("#FFFFFF"), 1, 4))
	boss_panel.add_child(boss_bar)

	level_label = Label.new()
	level_label.position = Vector2(28, 26)
	level_label.size = Vector2(222, 30)
	level_label.add_theme_font_size_override("font_size", 20)
	level_label.add_theme_color_override("font_color", Color("#35F2DB"))
	root_control.add_child(level_label)

	time_label = Label.new()
	time_label.position = Vector2(28, 62)
	time_label.size = Vector2(220, 42)
	time_label.add_theme_font_size_override("font_size", 30)
	time_label.add_theme_color_override("font_color", Color("#EAFBF7"))
	root_control.add_child(time_label)

	stats_label = Label.new()
	stats_label.position = Vector2(28, 150)
	stats_label.size = Vector2(222, 172)
	stats_label.add_theme_font_size_override("font_size", 13)
	stats_label.add_theme_color_override("font_color", Color("#7EAAAC"))
	stats_label.add_theme_constant_override("line_spacing", 6)
	root_control.add_child(stats_label)

	build_label = Label.new()
	build_label.position = Vector2(1014, 136)
	build_label.size = Vector2(238, 188)
	build_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	build_label.add_theme_font_size_override("font_size", 13)
	build_label.add_theme_color_override("font_color", Color("#8FC7C5"))
	build_label.add_theme_constant_override("line_spacing", 5)
	root_control.add_child(build_label)

	var power_stack := VBoxContainer.new()
	power_stack.position = Vector2(290, 574)
	power_stack.size = Vector2(700, 118)
	power_stack.add_theme_constant_override("separation", 5)
	root_control.add_child(power_stack)

	overdrive_bar = ProgressBar.new()
	overdrive_bar.custom_minimum_size = Vector2(700, 9)
	overdrive_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	overdrive_bar.show_percentage = false
	overdrive_bar.add_theme_stylebox_override("background", _flat_style(Color("#211B13"), Color("#684A25"), 1, 4))
	overdrive_bar.add_theme_stylebox_override("fill", _flat_style(Color("#FF8E32"), Color("#FFD27A"), 1, 4))
	power_stack.add_child(overdrive_bar)

	power_label = Label.new()
	power_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	power_label.add_theme_font_size_override("font_size", 12)
	power_label.add_theme_color_override("font_color", Color("#8FC7C5"))
	power_label.add_theme_constant_override("line_spacing", 2)
	power_stack.add_child(power_label)

	var rule_label := Label.new()
	rule_label.position = Vector2(386, 528)
	rule_label.size = Vector2(508, 30)
	rule_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rule_label.add_theme_font_size_override("font_size", 14)
	rule_label.add_theme_color_override("font_color", Color("#618C8F"))
	rule_label.text = "COMBATE AUTOMATICO  //  UM CONTATO ENCERRA A RUN"
	root_control.add_child(rule_label)

func _build_speed_controls() -> void:
	speed_panel = VBoxContainer.new()
	speed_panel.position = Vector2(984, 22)
	speed_panel.size = Vector2(270, 76)
	speed_panel.add_theme_constant_override("separation", 4)
	root_control.add_child(speed_panel)

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color("#81A6A8"))
	title.text = "VELOCIDADE"
	speed_panel.add_child(title)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	speed_panel.add_child(row)
	for multiplier in [1.0, 2.0, 4.0, 8.0]:
		var button := Button.new()
		button.custom_minimum_size = Vector2(50, 34)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_size_override("font_size", 14)
		button.text = "%dX" % roundi(multiplier)
		button.pressed.connect(_on_speed_pressed.bind(multiplier))
		row.add_child(button)
		speed_buttons[multiplier] = button
	set_battle_speed(battle_speed)

func _add_runtime_panel(rect: Rect2, background: Color, border: Color) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _flat_style(background, border, 1, 12))
	root_control.add_child(panel)

func _build_draft() -> void:
	draft_overlay = ColorRect.new()
	draft_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draft_overlay.color = Color(0.015, 0.055, 0.068, 0.91)
	draft_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root_control.add_child(draft_overlay)

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_CENTER)
	column.position = Vector2(-520, -270)
	column.size = Vector2(1040, 550)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 28)
	draft_overlay.add_child(column)

	draft_title = Label.new()
	draft_title.custom_minimum_size = Vector2(1040, 64)
	draft_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	draft_title.add_theme_font_size_override("font_size", 28)
	draft_title.add_theme_color_override("font_color", Color("#35F2DB"))
	column.add_child(draft_title)

	cards_row = HBoxContainer.new()
	cards_row.custom_minimum_size = Vector2(1040, 410)
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 24)
	column.add_child(cards_row)

	var pause_label := Label.new()
	pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_label.text = "O TEMPO PAROU. A ANIQUILACAO PODE ESPERAR."
	pause_label.add_theme_font_size_override("font_size", 13)
	pause_label.add_theme_color_override("font_color", Color("#6C9B9B"))
	column.add_child(pause_label)

func _build_result() -> void:
	result_overlay = ColorRect.new()
	result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_overlay.color = Color(0.02, 0.035, 0.045, 0.95)
	result_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	result_overlay.visible = false
	root_control.add_child(result_overlay)

	var panel := VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-310, -260)
	panel.size = Vector2(620, 520)
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation", 22)
	result_overlay.add_child(panel)

	result_title = Label.new()
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 42)
	result_title.add_theme_color_override("font_color", Color("#FF765B"))
	panel.add_child(result_title)

	result_text = Label.new()
	result_text.custom_minimum_size = Vector2(560, 320)
	result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_text.add_theme_font_size_override("font_size", 18)
	result_text.add_theme_color_override("font_color", Color("#D6ECE8"))
	result_text.add_theme_constant_override("line_spacing", 8)
	panel.add_child(result_text)

	restart_button = Button.new()
	restart_button.custom_minimum_size = Vector2(330, 58)
	restart_button.text = "REINICIAR IMEDIATAMENTE"
	restart_button.add_theme_font_size_override("font_size", 18)
	restart_button.add_theme_stylebox_override("normal", _flat_style(Color("#143C40"), Color("#35F2DB"), 2, 8))
	restart_button.add_theme_stylebox_override("hover", _flat_style(Color("#1F5557"), Color("#9CFFF3"), 3, 8))
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	panel.add_child(restart_button)

	var menu_button := Button.new()
	menu_button.custom_minimum_size = Vector2(330, 46)
	menu_button.text = "VOLTAR A SELECAO DE MODO"
	menu_button.add_theme_font_size_override("font_size", 15)
	menu_button.add_theme_stylebox_override("normal", _flat_style(Color("#101D23"), Color("#547477"), 1, 8))
	menu_button.add_theme_stylebox_override("hover", _flat_style(Color("#182C32"), Color("#9CFFF3"), 2, 8))
	menu_button.pressed.connect(func() -> void: menu_requested.emit())
	panel.add_child(menu_button)

func _build_mode_select() -> void:
	mode_overlay = ColorRect.new()
	mode_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mode_overlay.color = Color(0.008, 0.018, 0.026, 0.97)
	mode_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	mode_overlay.visible = false
	root_control.add_child(mode_overlay)

	var title := Label.new()
	title.position = Vector2(110, 58)
	title.size = Vector2(1060, 92)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "SOBRECARGA INFINITA\nESCOLHA O LADO DO CORREDOR"
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("#E8FFFF"))
	mode_overlay.add_child(title)

	var invasion_panel := Panel.new()
	invasion_panel.position = Vector2(105, 176)
	invasion_panel.size = Vector2(650, 430)
	invasion_panel.add_theme_stylebox_override("panel", _flat_style(Color("#260B16"), Color("#FF506D"), 4, 18))
	mode_overlay.add_child(invasion_panel)

	var invasion_box := VBoxContainer.new()
	invasion_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 28)
	invasion_box.add_theme_constant_override("separation", 18)
	invasion_panel.add_child(invasion_box)

	var invasion_title := Label.new()
	invasion_title.text = "FANTASMA DA SUA RUN"
	invasion_title.add_theme_font_size_override("font_size", 31)
	invasion_title.add_theme_color_override("font_color", Color("#FF9BB0"))
	invasion_box.add_child(invasion_title)

	mode_ghost_label = Label.new()
	mode_ghost_label.custom_minimum_size = Vector2(580, 245)
	mode_ghost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mode_ghost_label.add_theme_font_size_override("font_size", 17)
	mode_ghost_label.add_theme_color_override("font_color", Color("#F6DCE3"))
	invasion_box.add_child(mode_ghost_label)

	var invade_button := Button.new()
	invade_button.custom_minimum_size = Vector2(580, 70)
	invade_button.text = "INVADIR A BUILD MAIS FORTE"
	invade_button.add_theme_font_size_override("font_size", 22)
	invade_button.add_theme_stylebox_override("normal", _flat_style(Color("#561127"), Color("#FF506D"), 3, 10))
	invade_button.add_theme_stylebox_override("hover", _flat_style(Color("#7A1836"), Color("#FFF27A"), 5, 10))
	invade_button.pressed.connect(func() -> void: mode_selected.emit("invasion"))
	invasion_box.add_child(invade_button)

	var defense_panel := Panel.new()
	defense_panel.position = Vector2(785, 176)
	defense_panel.size = Vector2(390, 430)
	defense_panel.add_theme_stylebox_override("panel", _flat_style(Color("#09272B"), Color("#35F2DB"), 3, 18))
	mode_overlay.add_child(defense_panel)

	var defense_box := VBoxContainer.new()
	defense_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 28)
	defense_box.add_theme_constant_override("separation", 24)
	defense_panel.add_child(defense_box)

	var defense_title := Label.new()
	defense_title.text = "DEFESA INFINITA"
	defense_title.add_theme_font_size_override("font_size", 28)
	defense_title.add_theme_color_override("font_color", Color("#8AFFF0"))
	defense_box.add_child(defense_title)

	var defense_text := Label.new()
	defense_text.custom_minimum_size = Vector2(330, 245)
	defense_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	defense_text.text = "Volte para a pistola automatica, construa sinergias e registre uma run ainda mais forte.\n\nSe o novo placar superar o Fantasma atual, esta build passara a defender o corredor no modo alternativo."
	defense_text.add_theme_font_size_override("font_size", 17)
	defense_text.add_theme_color_override("font_color", Color("#CDE9E5"))
	defense_box.add_child(defense_text)

	var defend_button := Button.new()
	defend_button.custom_minimum_size = Vector2(330, 70)
	defend_button.text = "DEFENDER O CORREDOR"
	defend_button.add_theme_font_size_override("font_size", 20)
	defend_button.add_theme_stylebox_override("normal", _flat_style(Color("#123E42"), Color("#35F2DB"), 3, 10))
	defend_button.add_theme_stylebox_override("hover", _flat_style(Color("#1A5B5C"), Color("#9CFFF3"), 5, 10))
	defend_button.pressed.connect(func() -> void: mode_selected.emit("defense"))
	defense_box.add_child(defend_button)

	var validation_button := Button.new()
	validation_button.position = Vector2(785, 620)
	validation_button.size = Vector2(390, 62)
	validation_button.text = "VALIDAR ÁUDIO, VFX E TIROS"
	validation_button.add_theme_font_size_override("font_size", 18)
	validation_button.add_theme_stylebox_override("normal", _flat_style(Color("#161A2D"), Color("#8790E8"), 2, 10))
	validation_button.add_theme_stylebox_override("hover", _flat_style(Color("#252A4B"), Color("#C8CDFF"), 4, 10))
	validation_button.pressed.connect(func() -> void: validation_requested.emit())
	mode_overlay.add_child(validation_button)

func show_mode_select(snapshot: Dictionary, catalog = null) -> void:
	draft_overlay.visible = false
	result_overlay.visible = false
	mode_overlay.visible = true
	var rank: Dictionary = snapshot.get("rank", {})
	var top_cards: Array[String] = []
	var entries: Array[Dictionary] = []
	for card_id in (snapshot.get("levels", {}) as Dictionary):
		entries.append({"id": str(card_id), "level": int((snapshot.get("levels", {}) as Dictionary)[card_id])})
	entries.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return int(left.level) > int(right.level))
	for entry in entries.slice(0, mini(4, entries.size())):
		var card_name := str(entry.id)
		if catalog != null:
			var card: Dictionary = catalog.get_card(str(entry.id))
			if not card.is_empty():
				card_name = str(card.name)
		top_cards.append("%s x%d" % [card_name.to_upper(), int(entry.level)])
	mode_ghost_label.text = "%s\nPATENTE %s  //  PLACAR %s\nDPS REGISTRADO %s  //  %d CARTAS\n%d CHEFES DESTRUIDOS\n\nNUCLEO DA BUILD\n%s" % [
		str(snapshot.get("name", "FANTASMA TRANSFINITO")),
		str(rank.get("name", "TRANSFINITO")),
		_format_large(float(snapshot.get("score", 0.0))),
		_format_large(float(snapshot.get("offense", 0.0))),
		int(snapshot.get("cards_chosen", 0)),
		int(snapshot.get("bosses_defeated", 0)),
		"\n".join(top_cards) if not top_cards.is_empty() else "BUILD DE REFERENCIA",
	]

func hide_mode_select() -> void:
	mode_overlay.visible = false

func _build_pause_menu() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.color = Color(0.006, 0.012, 0.025, 0.92)
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_overlay.visible = false
	root_control.add_child(pause_overlay)

	var panel := VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-245, -275)
	panel.size = Vector2(490, 550)
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation", 14)
	pause_overlay.add_child(panel)

	var title := Label.new()
	title.custom_minimum_size = Vector2(490, 96)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "SOBRECARGA SUSPENSA\nMENU DE PAUSA"
	title.add_theme_font_size_override("font_size", 31)
	title.add_theme_color_override("font_color", Color("#E8FFFF"))
	panel.add_child(title)

	var subtitle := Label.new()
	subtitle.custom_minimum_size = Vector2(490, 48)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.text = "ESC continua a batalha"
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color("#8FC7C5"))
	panel.add_child(subtitle)

	var buttons := [
		["CONTINUAR", "resume", Color("#35F2DB")],
		["REINICIAR RUN", "restart", Color("#FFF27A")],
		["VALIDAR AUDIO, VFX, INIMIGOS E CENARIOS", "validation", Color("#B99CFF")],
		["SELECAO DE MODO", "menu", Color("#70D7FF")],
		["SAIR DO JOGO", "quit", Color("#FF6B8A")],
	]
	for entry in buttons:
		var button := Button.new()
		button.custom_minimum_size = Vector2(470, 56)
		button.text = str(entry[0])
		button.add_theme_font_size_override("font_size", 17)
		var accent: Color = entry[2]
		button.add_theme_stylebox_override("normal", _flat_style(Color("#101D27"), Color(accent, 0.62), 2, 9))
		button.add_theme_stylebox_override("hover", _flat_style(Color(accent, 0.22), accent, 4, 9))
		match str(entry[1]):
			"resume": button.pressed.connect(func() -> void: resume_requested.emit())
			"restart": button.pressed.connect(func() -> void: restart_requested.emit())
			"validation": button.pressed.connect(func() -> void: validation_requested.emit())
			"menu": button.pressed.connect(func() -> void: menu_requested.emit())
			"quit": button.pressed.connect(func() -> void: quit_requested.emit())
		panel.add_child(button)

func show_pause_menu() -> void:
	if pause_overlay != null:
		pause_overlay.visible = true

func hide_pause_menu() -> void:
	if pause_overlay != null:
		pause_overlay.visible = false

func is_pause_menu_visible() -> bool:
	return pause_overlay != null and pause_overlay.visible

func _build_feedback_overlays() -> void:
	legendary_overlay = ColorRect.new()
	legendary_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	legendary_overlay.color = Color(0.18, 0.105, 0.015, 0.94)
	legendary_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legendary_overlay.visible = false
	root_control.add_child(legendary_overlay)

	legendary_panel = Panel.new()
	legendary_panel.set_anchors_preset(Control.PRESET_CENTER)
	legendary_panel.position = Vector2(-390, -115)
	legendary_panel.size = Vector2(780, 230)
	legendary_panel.add_theme_stylebox_override("panel", _flat_style(Color("#2B1C0C"), Color("#FFB547"), 5, 18))
	legendary_overlay.add_child(legendary_panel)

	legendary_label = Label.new()
	legendary_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	legendary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legendary_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	legendary_label.add_theme_font_size_override("font_size", 32)
	legendary_label.add_theme_color_override("font_color", Color("#FFE1A3"))
	legendary_panel.add_child(legendary_label)

	for index in 7:
		var slash := ColorRect.new()
		slash.position = Vector2(index * 205.0 - 90.0, -60.0)
		slash.size = Vector2(3.0 + index % 2, 850.0)
		slash.rotation = -0.42 + index * 0.035
		slash.color = Color(0.78, 1.0, 1.0, 0.74)
		slash.visible = false
		slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		legendary_overlay.add_child(slash)
		rupture_lines.append(slash)

	feedback_label = Label.new()
	feedback_label.position = Vector2(310, 168)
	feedback_label.size = Vector2(660, 104)
	feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	feedback_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feedback_label.visible = false
	root_control.add_child(feedback_label)

	screen_flash = ColorRect.new()
	screen_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_flash.visible = false
	root_control.add_child(screen_flash)

	multiplier_label = Label.new()
	multiplier_label.position = Vector2(315, 220)
	multiplier_label.size = Vector2(650, 210)
	multiplier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	multiplier_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	multiplier_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	multiplier_label.visible = false
	root_control.add_child(multiplier_label)

	damage_label = Label.new()
	damage_label.position = Vector2(720, 245)
	damage_label.size = Vector2(420, 74)
	damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	damage_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	damage_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	damage_label.visible = false
	root_control.add_child(damage_label)

	rank_label = Label.new()
	rank_label.position = Vector2(270, 275)
	rank_label.size = Vector2(740, 145)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rank_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	rank_label.add_theme_constant_override("shadow_offset_x", 7)
	rank_label.add_theme_constant_override("shadow_offset_y", 7)
	rank_label.visible = false
	root_control.add_child(rank_label)

func _show_legendary_entry(card: Dictionary) -> void:
	legendary_overlay.color = Color(0.18, 0.105, 0.015, 0.94)
	legendary_panel.add_theme_stylebox_override("panel", _flat_style(Color("#2B1C0C"), Color("#FFB547"), 5, 18))
	legendary_label.add_theme_color_override("font_color", Color("#FFE1A3"))
	for slash in rupture_lines: slash.visible = false
	legendary_label.text = "PROTOCOLO LENDARIO\n%s" % str(card.get("name", "DESCONHECIDO")).to_upper()
	legendary_overlay.visible = true
	legendary_overlay.modulate.a = 0.0
	legendary_overlay.scale = Vector2(0.96, 0.96)
	legendary_overlay.pivot_offset = Vector2(640, 360)
	var tween := create_tween()
	tween.tween_property(legendary_overlay, "modulate:a", 1.0, 0.12)
	tween.parallel().tween_property(legendary_overlay, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.48)
	tween.tween_property(legendary_overlay, "modulate:a", 0.0, 0.24)
	tween.tween_callback(func() -> void: legendary_overlay.visible = false)

func _show_heroic_entry(card: Dictionary) -> void:
	legendary_overlay.color = Color(0.018, 0.022, 0.028, 0.97)
	legendary_panel.add_theme_stylebox_override("panel", _flat_style(Color("#071216"), Color("#DFFFFF"), 7, 4))
	legendary_label.add_theme_color_override("font_color", Color("#E8FFFF"))
	legendary_label.text = "RUPTURA HEROICA\n%s\nA REGRA DO CORREDOR FOI QUEBRADA" % str(card.get("name", "DESCONHECIDO")).to_upper()
	for slash in rupture_lines: slash.visible = true
	legendary_overlay.visible = true
	legendary_overlay.modulate.a = 0.0
	legendary_overlay.scale = Vector2(1.08, 0.94)
	legendary_overlay.pivot_offset = Vector2(640, 360)
	var tween := create_tween()
	tween.tween_property(legendary_overlay, "modulate:a", 1.0, 0.05)
	tween.parallel().tween_property(legendary_overlay, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.72)
	tween.tween_property(legendary_overlay, "modulate:a", 0.0, 0.18)
	tween.tween_callback(func() -> void:
		legendary_overlay.visible = false
		for slash in rupture_lines: slash.visible = false
	)

func _show_rank_announcement(message: String, color: Color) -> void:
	if rank_tween != null and rank_tween.is_valid():
		rank_tween.kill()
	rank_label.text = message
	rank_label.add_theme_font_size_override("font_size", 31)
	rank_label.add_theme_color_override("font_color", color)
	rank_label.visible = true
	rank_label.modulate.a = 0.0
	rank_label.scale = Vector2(1.24, 0.72)
	rank_label.rotation = -0.025
	rank_label.pivot_offset = rank_label.size * 0.5
	rank_tween = create_tween()
	rank_tween.tween_property(rank_label, "modulate:a", 1.0, 0.045)
	rank_tween.parallel().tween_property(rank_label, "scale", Vector2(1.05, 1.05), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rank_tween.parallel().tween_property(rank_label, "rotation", 0.0, 0.15)
	rank_tween.tween_property(rank_label, "scale", Vector2.ONE, 0.08)
	rank_tween.tween_interval(0.62)
	rank_tween.tween_property(rank_label, "modulate:a", 0.0, 0.22)
	rank_tween.tween_callback(func() -> void: rank_label.visible = false)

func _show_feedback(message: String, color: Color, font_size: int) -> void:
	if feedback_tween != null and feedback_tween.is_valid():
		feedback_tween.kill()
	feedback_label.text = message
	feedback_label.add_theme_font_size_override("font_size", font_size)
	feedback_label.add_theme_color_override("font_color", color)
	feedback_label.visible = true
	feedback_label.modulate.a = 0.0
	feedback_label.scale = Vector2(0.82, 0.82)
	feedback_label.pivot_offset = feedback_label.size * 0.5
	feedback_tween = create_tween()
	feedback_tween.tween_property(feedback_label, "modulate:a", 1.0, 0.08)
	feedback_tween.parallel().tween_property(feedback_label, "scale", Vector2(1.08, 1.08), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	feedback_tween.tween_interval(0.48)
	feedback_tween.tween_property(feedback_label, "modulate:a", 0.0, 0.24)
	feedback_tween.tween_callback(func() -> void: feedback_label.visible = false)

func _show_multiplier_slam(factor: float, total: float) -> void:
	if multiplier_tween != null and multiplier_tween.is_valid():
		multiplier_tween.kill()
	var factor_text := _format_multiplier(factor)
	multiplier_label.text = "x%s\nTOTAL x%s" % [factor_text, _format_multiplier(total)]
	multiplier_label.add_theme_font_size_override("font_size", 54)
	multiplier_label.add_theme_color_override("font_color", Color("#FFF27A"))
	multiplier_label.add_theme_color_override("font_shadow_color", Color(1.0, 0.2, 0.05, 0.9))
	multiplier_label.add_theme_constant_override("shadow_offset_x", 5)
	multiplier_label.add_theme_constant_override("shadow_offset_y", 5)
	multiplier_label.visible = true
	multiplier_label.modulate.a = 0.0
	multiplier_label.scale = Vector2(0.45, 0.45)
	multiplier_label.pivot_offset = multiplier_label.size * 0.5
	_flash_screen(Color("#FFB547"), 0.22, 0.28)
	multiplier_tween = create_tween()
	multiplier_tween.tween_property(multiplier_label, "modulate:a", 1.0, 0.06)
	multiplier_tween.parallel().tween_property(multiplier_label, "scale", Vector2(1.18, 1.18), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	multiplier_tween.tween_property(multiplier_label, "scale", Vector2.ONE, 0.1)
	multiplier_tween.tween_interval(0.45)
	multiplier_tween.tween_property(multiplier_label, "modulate:a", 0.0, 0.2)
	multiplier_tween.tween_callback(func() -> void: multiplier_label.visible = false)

func _consider_damage_callout(event: Dictionary) -> void:
	var damage := float(event.get("damage", 0.0))
	var critical := bool(event.get("critical", false))
	var record := damage >= maxf(1000.0, peak_damage_display * 1.35)
	peak_damage_display = maxf(peak_damage_display, damage)
	if not critical and not record:
		return
	if damage_tween != null and damage_tween.is_valid():
		damage_tween.kill()
	damage_label.text = "%s  %s" % ["CRITICO" if critical else "NOVO PICO", _format_compact(damage)]
	damage_label.add_theme_font_size_override("font_size", 25 if critical else 21)
	damage_label.add_theme_color_override("font_color", Color("#FFF27A") if critical else Color("#71FFF2"))
	damage_label.visible = true
	damage_label.modulate.a = 1.0
	damage_label.position.x = 690.0
	damage_tween = create_tween()
	damage_tween.tween_property(damage_label, "position:x", 720.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	damage_tween.tween_interval(0.32)
	damage_tween.tween_property(damage_label, "modulate:a", 0.0, 0.2)
	damage_tween.tween_callback(func() -> void: damage_label.visible = false)

func _show_theme_shift(stage: int) -> void:
	var names := ["NEON", "FORJA", "PULSO MAGENTA", "COLAPSO RUBRO", "SOL ABSOLUTO"]
	var safe_stage := clampi(stage, 0, names.size() - 1)
	var color := _score_color(safe_stage)
	_show_feedback("SETOR CROMATICO  //  %s" % names[safe_stage], color, 30)
	_flash_screen(color, 0.38, 0.52)

func _flash_screen(color: Color, strength: float, duration: float) -> void:
	if screen_flash_tween != null and screen_flash_tween.is_valid():
		screen_flash_tween.kill()
	screen_flash.color = Color(color, strength)
	screen_flash.visible = true
	screen_flash.modulate.a = 0.0
	screen_flash_tween = create_tween()
	screen_flash_tween.tween_property(screen_flash, "modulate:a", 1.0, minf(0.08, duration * 0.25))
	screen_flash_tween.tween_property(screen_flash, "modulate:a", 0.0, maxf(0.1, duration * 0.75))
	screen_flash_tween.tween_callback(func() -> void: screen_flash.visible = false)

func _score_color(stage: int) -> Color:
	var colors := [Color("#F1FFFC"), Color("#FFB547"), Color("#FF6EB4"), Color("#FF593D"), Color("#FFF27A")]
	return colors[clampi(stage, 0, colors.size() - 1)]

func _on_card_pressed(index: int) -> void:
	card_selected.emit(index)

func _on_speed_pressed(multiplier: float) -> void:
	battle_speed_selected.emit(multiplier)

func _card_style(rarity: String, hovered: bool) -> StyleBoxFlat:
	var border := Color("#38D7C7")
	var background := Color("#0B242A")
	if rarity == "rare":
		border = Color("#3F9DFF")
		background = Color("#0C2036")
	elif rarity == "legendary":
		border = Color("#FFB547")
		background = Color("#2B1C0C")
	elif rarity == "heroic":
		border = Color("#DFFFFF")
		background = Color("#06161B")
	elif rarity == "apex":
		border = Color("#FF506D")
		background = Color("#2B0713")
	if hovered:
		background = background.lightened(0.12)
		border = border.lightened(0.18)
	return _flat_style(background, border, 7 if rarity == "heroic" and hovered else (5 if rarity == "heroic" else (4 if hovered else 2)), 4 if rarity == "heroic" else 12)

func _flat_style(background: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	return style

func _speed_style(selected: bool, hovered: bool) -> StyleBoxFlat:
	var background := Color("#35F2DB") if selected else Color("#102C32")
	var border := Color("#9CFFF3") if selected else Color("#35666A")
	if hovered:
		background = background.lightened(0.12)
		border = border.lightened(0.16)
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(2 if selected else 1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

func _rarity_label(rarity: String) -> String:
	match rarity:
		"rare": return "RARA"
		"legendary": return "LENDARIA"
		"heroic": return "HEROICA"
		"apex": return "APEX"
		_: return "COMUM"

func _format_multiplier(value: float) -> String:
	if not is_finite(value):
		return "INF"
	if absf(value) >= 1.0e12:
		var exponent := floori(log(absf(value)) / log(10.0))
		var mantissa := value / pow(10.0, exponent)
		return "%.2fe%s%d" % [mantissa, "+" if exponent >= 0 else "", exponent]
	return "%.1f" % value if absf(value - roundf(value)) > 0.01 else str(roundi(value))

func _format_time(seconds: float) -> String:
	var total := floori(seconds)
	return "%02d:%02d" % [total / 60, total % 60]

func _format_integer(value: int) -> String:
	var source := str(absi(value))
	var result := ""
	for index in source.length():
		if index > 0 and (source.length() - index) % 3 == 0:
			result += "."
		result += source[index]
	return ("-" if value < 0 else "") + result

func _format_compact(value: float) -> String:
	if value >= 1.0e15: return _format_large(value)
	if value >= 1_000_000_000.0: return "%.2f B" % (value / 1_000_000_000.0)
	if value >= 1_000_000.0: return "%.2f M" % (value / 1_000_000.0)
	if value >= 1_000.0: return "%.1f K" % (value / 1_000.0)
	return _format_integer(roundi(value))

func _format_large(value: float) -> String:
	if value < 1_000_000.0:
		return _format_compact(value)
	var exponent := floori(log(maxf(1.0, value)) / log(10.0))
	var mantissa := value / pow(10.0, exponent)
	return "%.2f e+%d" % [mantissa, exponent]
