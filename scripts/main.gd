extends Node2D

const UpgradeCatalog = preload("res://scripts/upgrade_catalog.gd")
const RunModel = preload("res://scripts/run_model.gd")
const InvasionCatalog = preload("res://scripts/invasion_catalog.gd")
const InvasionModel = preload("res://scripts/invasion_model.gd")
const WorldView = preload("res://scripts/world_view.gd")
const Hud = preload("res://scripts/hud.gd")
const AudioDirector = preload("res://scripts/audio/audio_director.gd")
const ValidationGallery = preload("res://scripts/validation_gallery.gd")
const RECORD_PATH := "user://progress.cfg"
const REFERENCE_GHOST_PATH := "res://data/ghost_reference.json"

var catalog
var invasion_catalog
var model
var world
var hud
var sound
var validation_gallery
var observed_state := ""
var run_seed := 0
var battle_speed := 1.0
var impact_freeze_remaining := 0.0
var slow_motion_remaining := 0.0
var personal_best_score := 0.0
var ghost_snapshot: Dictionary = {}
var active_mode := "defense"
var paused_from_mode := "defense"
var validation_return_mode := "menu"

func _ready() -> void:
	_load_records()
	catalog = UpgradeCatalog.new()
	var load_error: Error = catalog.load_from_file()
	if load_error != OK:
		push_error("Nao foi possivel carregar os upgrades: %s" % error_string(load_error))
		return
	invasion_catalog = InvasionCatalog.new()
	var invasion_load_error: Error = invasion_catalog.load_from_file()
	if invasion_load_error != OK:
		push_error("Nao foi possivel carregar as cartas de invasao: %s" % error_string(invasion_load_error))
		return
	_load_reference_ghost()
	world = WorldView.new()
	add_child(world)
	hud = Hud.new()
	add_child(hud)
	sound = AudioDirector.new()
	add_child(sound)
	validation_gallery = ValidationGallery.new()
	add_child(validation_gallery)
	hud.card_selected.connect(_on_card_selected)
	hud.restart_requested.connect(_start_new_run)
	hud.battle_speed_selected.connect(_on_battle_speed_selected)
	hud.mode_selected.connect(_on_mode_selected)
	hud.menu_requested.connect(_show_mode_menu)
	hud.validation_requested.connect(_open_validation_gallery)
	hud.resume_requested.connect(_resume_game)
	hud.quit_requested.connect(func() -> void: get_tree().quit())
	validation_gallery.closed.connect(_close_validation_gallery)
	validation_gallery.preview_requested.connect(_on_validation_preview)
	_start_defense_run()
	_show_mode_menu()

func _process(delta: float) -> void:
	if model == null or hud == null:
		return
	if active_mode in ["menu", "validation", "paused"]:
		return
	var simulation_delta := delta * battle_speed
	if impact_freeze_remaining > 0.0:
		impact_freeze_remaining = maxf(0.0, impact_freeze_remaining - delta)
		simulation_delta = 0.0
	elif slow_motion_remaining > 0.0:
		slow_motion_remaining = maxf(0.0, slow_motion_remaining - delta)
		simulation_delta *= 0.24
	model.step(simulation_delta)
	for event in model.drain_events():
		if active_mode == "defense":
			_handle_persistence(event)
		_apply_feedback(event)
		world.play_event(event)
		hud.play_event(event)
		sound.play_event(event)
	sound.update_from_model(model, battle_speed)
	hud.update_from_model(model, catalog)
	if model.state != observed_state:
		observed_state = model.state
		match observed_state:
			"draft": hud.show_draft(model.offers, model.cards_chosen == 0, active_mode == "invasion", float(model.biomass) if active_mode == "invasion" else 0.0)
			"game_over": hud.show_result(model)

func _on_card_selected(index: int) -> void:
	if model.select_offer(index):
		hud.hide_draft()
		observed_state = ""

func _start_new_run() -> void:
	var run_mode := paused_from_mode if active_mode in ["paused", "validation"] else active_mode
	if run_mode == "invasion":
		_start_invasion_run()
	else:
		_start_defense_run()

func _start_defense_run() -> void:
	active_mode = "defense"
	run_seed = Time.get_ticks_usec() & 0x7FFFFFFF
	model = RunModel.new(catalog, run_seed)
	model.set_personal_best(personal_best_score)
	world.set_model(model)
	world.set_battle_speed(battle_speed)
	hud.reset_display()
	hud.set_battle_speed(battle_speed)
	impact_freeze_remaining = 0.0
	slow_motion_remaining = 0.0
	observed_state = ""
	if hud != null:
		hud.hide_mode_select()
		hud.hide_pause_menu()

func _start_invasion_run() -> void:
	active_mode = "invasion"
	run_seed = Time.get_ticks_usec() & 0x7FFFFFFF
	model = InvasionModel.new(invasion_catalog, ghost_snapshot, run_seed)
	world.set_model(model)
	world.set_battle_speed(battle_speed)
	hud.reset_display()
	hud.hide_mode_select()
	hud.hide_pause_menu()
	hud.set_battle_speed(battle_speed)
	impact_freeze_remaining = 0.0
	slow_motion_remaining = 0.0
	observed_state = ""

func _on_mode_selected(mode: String) -> void:
	if mode == "invasion":
		_start_invasion_run()
	else:
		_start_defense_run()

func _show_mode_menu() -> void:
	active_mode = "menu"
	if validation_gallery != null:
		validation_gallery.visible = false
	if hud != null:
		hud.hide_pause_menu()
		hud.show_mode_select(ghost_snapshot, catalog)

func _open_validation_gallery() -> void:
	validation_return_mode = "paused" if active_mode == "paused" else "menu"
	active_mode = "validation"
	hud.hide_mode_select()
	hud.hide_pause_menu()
	validation_gallery.open()

func _close_validation_gallery() -> void:
	validation_gallery.visible = false
	if world != null and world.review_policy != null:
		world.review_policy.reload()
	if sound != null and sound.review_policy != null:
		sound.review_policy.reload()
	if validation_return_mode == "paused":
		active_mode = "paused"
		hud.show_pause_menu()
	else:
		_show_mode_menu()

func _pause_game() -> void:
	if active_mode not in ["defense", "invasion"]:
		return
	paused_from_mode = active_mode
	active_mode = "paused"
	hud.show_pause_menu()

func _resume_game() -> void:
	if active_mode != "paused":
		return
	active_mode = paused_from_mode
	hud.hide_pause_menu()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if active_mode == "paused":
		_resume_game()
	elif active_mode == "validation":
		_close_validation_gallery()
	elif active_mode in ["defense", "invasion"]:
		_pause_game()

func _on_validation_preview(event: Dictionary, play_audio: bool) -> void:
	world.play_event(event)
	if play_audio:
		sound.play_event(event)

func _load_records() -> void:
	var config := ConfigFile.new()
	if config.load(RECORD_PATH) == OK:
		personal_best_score = maxf(0.0, float(config.get_value("records", "best_score", 0.0)))
		var saved_snapshot = config.get_value("ghost", "snapshot", {})
		if saved_snapshot is Dictionary:
			ghost_snapshot = saved_snapshot.duplicate(true)

func _load_reference_ghost() -> void:
	var file := FileAccess.open(REFERENCE_GHOST_PATH, FileAccess.READ)
	if file != null:
		var parsed = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary and float(parsed.get("score", 0.0)) > float(ghost_snapshot.get("score", 0.0)):
			ghost_snapshot = parsed.duplicate(true)
	if ghost_snapshot.is_empty():
		ghost_snapshot = _default_ghost_snapshot()

func _handle_persistence(event: Dictionary) -> void:
	var event_type := str(event.get("type", ""))
	if event_type not in ["draft", "rank_up", "boss_defeated", "game_over"] or model == null or float(model.score) <= personal_best_score:
		return
	personal_best_score = float(model.score)
	var config := ConfigFile.new()
	config.load(RECORD_PATH)
	config.set_value("records", "best_score", personal_best_score)
	config.set_value("records", "best_rank", str(model.get_score_rank().get("id", "recruit")))
	config.set_value("records", "updated_unix", Time.get_unix_time_from_system())
	if float(model.score) > float(ghost_snapshot.get("score", 0.0)):
		ghost_snapshot = model.export_ghost_snapshot("FANTASMA DO RECORDE PESSOAL", "player")
		config.set_value("ghost", "snapshot", ghost_snapshot)
	var save_error := config.save(RECORD_PATH)
	if save_error != OK:
		push_warning("Nao foi possivel salvar o recorde: %s" % error_string(save_error))

func _default_ghost_snapshot() -> Dictionary:
	return {
		"version": 1,
		"name": "FANTASMA IMPOSSIVEL DE REFERENCIA",
		"source": "bundled",
		"score": 1.0e60,
		"offense": 1.0e24,
		"elapsed": 420.0,
		"rank": {"id": "impossible", "name": "IMPOSSIVEL", "color": "#FF674D"},
		"cards_chosen": 32,
		"kills": 18000,
		"max_combo": 8000,
		"bosses_defeated": 6,
		"levels": {"accelerator_paradox": 2, "chromatic_doom_protocol": 2, "railgun_protocol": 5, "heroic_thousand_portals": 1, "heroic_mirror_corridor": 1},
		"stats": {"damage": 1.0e18, "attack_rate": 18.0, "weapon_range": 900.0, "projectiles": 18.0, "pierce": 8.0, "area_radius": 220.0, "area_ratio": 1.2, "chain": 14.0, "crit_chance": 0.75, "crit_multiplier": 8.0, "execute_threshold": 0.25, "plasma_enabled": 1.0, "plasma_cooldown": 6.0, "orbital_enabled": 1.0, "orbital_cooldown": 7.0, "temporal_enabled": 1.0, "temporal_cooldown": 14.0, "temporal_rewind": 140.0},
		"constructs": {"portals": 12, "portal_charge": 36, "permanent_portals": 12, "mirrors": 8, "mirror_charge": 20, "permanent_mirrors": 8},
	}

func _on_battle_speed_selected(multiplier: float) -> void:
	if multiplier not in [1.0, 2.0, 4.0, 8.0]:
		return
	battle_speed = multiplier
	hud.set_battle_speed(battle_speed)
	world.set_battle_speed(battle_speed)

func _apply_feedback(event: Dictionary) -> void:
	var speed_reduction := 1.0 / sqrt(battle_speed)
	match str(event.get("type", "")):
		"massacre":
			impact_freeze_remaining = maxf(impact_freeze_remaining, 0.06 * speed_reduction)
		"kill":
			if bool(event.get("elite", false)):
				impact_freeze_remaining = maxf(impact_freeze_remaining, 0.045 * speed_reduction)
			if bool(event.get("elite", false)) and bool(event.get("dangerous", false)):
				slow_motion_remaining = maxf(slow_motion_remaining, 0.28 * speed_reduction)
		"combo_tier":
			slow_motion_remaining = maxf(slow_motion_remaining, 0.16 * speed_reduction)
		"electric_circuit":
			impact_freeze_remaining = maxf(impact_freeze_remaining, 0.04 * speed_reduction)
		"mirror_break":
			impact_freeze_remaining = maxf(impact_freeze_remaining, 0.055 * speed_reduction)
		"draft":
			if str(event.get("kind", "normal")) == "heroic":
				impact_freeze_remaining = maxf(impact_freeze_remaining, 0.075 * speed_reduction)
				slow_motion_remaining = maxf(slow_motion_remaining, 0.42 * speed_reduction)
		"heroic_evolution":
			impact_freeze_remaining = maxf(impact_freeze_remaining, 0.06 * speed_reduction)
			slow_motion_remaining = maxf(slow_motion_remaining, 0.5 * speed_reduction)
		"boss_convergence":
			slow_motion_remaining = maxf(slow_motion_remaining, 0.28 * speed_reduction)
		"boss_spawn":
			impact_freeze_remaining = maxf(impact_freeze_remaining, 0.07 * speed_reduction)
			slow_motion_remaining = maxf(slow_motion_remaining, 0.62 * speed_reduction)
		"boss_phase":
			impact_freeze_remaining = maxf(impact_freeze_remaining, 0.055 * speed_reduction)
			slow_motion_remaining = maxf(slow_motion_remaining, 0.28 * speed_reduction)
		"boss_defeated":
			impact_freeze_remaining = maxf(impact_freeze_remaining, 0.085 * speed_reduction)
			slow_motion_remaining = maxf(slow_motion_remaining, 0.72 * speed_reduction)
		"near_breach", "near_breach_kill":
			impact_freeze_remaining = maxf(impact_freeze_remaining, 0.045 * speed_reduction)
			slow_motion_remaining = maxf(slow_motion_remaining, 0.20 * speed_reduction)
		"invasion_nemesis":
			impact_freeze_remaining = maxf(impact_freeze_remaining, 0.07 * speed_reduction)
			slow_motion_remaining = maxf(slow_motion_remaining, 0.48 * speed_reduction)
		"invasion_success":
			impact_freeze_remaining = maxf(impact_freeze_remaining, 0.09 * speed_reduction)
			slow_motion_remaining = maxf(slow_motion_remaining, 0.85 * speed_reduction)
