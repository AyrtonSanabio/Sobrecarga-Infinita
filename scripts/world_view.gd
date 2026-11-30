extends Node2D

const ReviewPolicy = preload("res://scripts/review_policy.gd")

const PORTAL_X := 74.0
const PLAYER_X := 1160.0
const LANE_Y := 390.0
const CORRIDOR_LENGTH := 1000.0
const MAX_SPRITE_VFX := 96
const VFX_SPECS := {
	"small_hit": {"path": "res://assets/vfx/small_hit.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.34},
	"big_hit": {"path": "res://assets/vfx/big_hit.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.52},
	"charged": {"path": "res://assets/vfx/charged.png", "columns": 7, "rows": 6, "frames": 40, "duration": 0.72},
	"impact": {"path": "res://assets/vfx/impact.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.48},
	"electric_shield": {"path": "res://assets/vfx/electric_shield.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.58},
	"explosion": {"path": "res://assets/vfx/explosion.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.62},
	"hyperspeed": {"path": "res://assets/vfx/hyperspeed.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.52},
	"vortex": {"path": "res://assets/vfx/vortex.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.72},
	"anima": {"path": "res://assets/vfx/anima.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.78},
	"constellation": {"path": "res://assets/vfx/constellation.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.82},
	"magma": {"path": "res://assets/vfx/magma.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.72},
	"tentacles": {"path": "res://assets/vfx/tentacles.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.82},
	"wheel": {"path": "res://assets/vfx/wheel.png", "columns": 6, "rows": 5, "frames": 30, "duration": 0.74},
}
const VFX_REVIEW_IDS := {
	"small_hit": "vfx_small_hit", "big_hit": "vfx_big_hit", "charged": "vfx_charged",
	"impact": "vfx_impact", "electric_shield": "vfx_shield", "explosion": "vfx_explosion",
	"hyperspeed": "vfx_hyperspeed", "vortex": "vfx_vortex", "anima": "vfx_anima",
	"constellation": "vfx_constellation", "magma": "vfx_magma", "tentacles": "vfx_tentacles",
	"wheel": "vfx_wheel",
}
const ENEMY_REVIEW_IDS := {
	"eye_drone": "enemy_eye_drone", "quad_shell": "enemy_quad_shell", "trilobite": "enemy_trilobite",
	"imp": "enemy_imp", "puglin": "enemy_puglin", "shell_skull": "enemy_shell_skull",
	"spider": "enemy_spider", "eye_cake": "enemy_eye_cake", "alien_bulb": "enemy_alien_bulb",
	"wasp": "enemy_wasp", "frog": "enemy_frog", "rat": "enemy_rat",
	"snake": "enemy_snake", "snake_angry": "enemy_snake_angry",
}

var model
var ambient_time := 0.0
var fire_remaining := 0.0
var fire_bullets := 1
var fire_projectiles := 1
var fire_target_x := 0.0
var fire_tier := 0
var level_flash := 0.0
var shake_remaining := 0.0
var shake_duration := 0.0
var shake_strength := 0.0
var battle_speed := 1.0
var electric_arcs: Array[Dictionary] = []
var mechanic_beams: Array[Dictionary] = []
var electric_shocks: Array[Dictionary] = []
var plasma_remaining := 0.0
var orbital_remaining := 0.0
var orbital_x := 0.0
var temporal_remaining := 0.0
var theme_flash := 0.0
var distortion_remaining := 0.0
var heroic_freeze_remaining := 0.0
var score_bloom_remaining := 0.0
var score_bloom_stage := 0
var spectrum_remaining := 0.0
var player_art: Texture2D
var player_body_art: Texture2D
var portal_art: Texture2D
var boss_art: Dictionary = {}
var enemy_art: Dictionary = {}
var background_art: Array[Texture2D] = []
var boss_convergence_remaining := 0.0
var boss_signal_remaining := 0.0
var vfx_textures: Dictionary = {}
var sprite_vfx: Array[Dictionary] = []
var projectile_trails: Array[Dictionary] = []
var review_policy
var edge_pulse_remaining := 0.0
var edge_pulse_duration := 0.0
var edge_pulse_color := Color("#FFF27A")

func _ready() -> void:
	review_policy = ReviewPolicy.new()
	player_art = load("res://assets/art/runtime/player_ship_left.png") as Texture2D
	player_body_art = load("res://assets/art/player/player_guardian.png") as Texture2D
	portal_art = load("res://assets/art/runtime/portal_core.png") as Texture2D
	boss_art = {
		"leviathan": load("res://assets/art/bosses/runtime/boss_leviathan.png") as Texture2D,
		"medusa": load("res://assets/art/bosses/runtime/boss_medusa.png") as Texture2D,
		"eye": load("res://assets/art/bosses/runtime/boss_eye.png") as Texture2D,
		"serpent": load("res://assets/art/bosses/runtime/boss_serpent.png") as Texture2D,
	}
	enemy_art = {
		"eye_drone": load("res://assets/art/enemies/enemy_eye_drone.png") as Texture2D,
		"quad_shell": load("res://assets/art/enemies/enemy_quad_shell.png") as Texture2D,
		"trilobite": load("res://assets/art/enemies/enemy_trilobite.png") as Texture2D,
		"imp": load("res://assets/art/enemies/enemy_imp.png") as Texture2D,
		"puglin": load("res://assets/art/enemies/enemy_puglin.png") as Texture2D,
		"shell_skull": load("res://assets/art/enemies/enemy_shell_skull.png") as Texture2D,
		"spider": load("res://assets/art/enemies/enemy_spider.png") as Texture2D,
		"eye_cake": load("res://assets/art/enemies/enemy_eye_cake.png") as Texture2D,
		"alien_bulb": load("res://assets/art/enemies/enemy_alien_bulb.png") as Texture2D,
		"wasp": load("res://assets/art/enemies/enemy_wasp.png") as Texture2D,
		"frog": load("res://assets/art/enemies/enemy_frog.png") as Texture2D,
		"rat": load("res://assets/art/enemies/enemy_rat.png") as Texture2D,
		"snake": load("res://assets/art/enemies/enemy_snake.png") as Texture2D,
		"snake_angry": load("res://assets/art/enemies/enemy_snake_angry.png") as Texture2D,
	}
	background_art = [
		load("res://assets/art/backgrounds/biome_cyan.png") as Texture2D,
		load("res://assets/art/backgrounds/biome_forge.png") as Texture2D,
		load("res://assets/art/backgrounds/biome_magenta.png") as Texture2D,
		load("res://assets/art/backgrounds/biome_ruby.png") as Texture2D,
		load("res://assets/art/backgrounds/biome_solar.png") as Texture2D,
	]
	for effect_id in VFX_SPECS:
		var spec: Dictionary = VFX_SPECS[effect_id]
		vfx_textures[effect_id] = load(str(spec.path)) as Texture2D

func set_model(model_value) -> void:
	model = model_value
	fire_remaining = 0.0
	electric_arcs.clear()
	mechanic_beams.clear()
	electric_shocks.clear()
	plasma_remaining = 0.0
	orbital_remaining = 0.0
	temporal_remaining = 0.0
	theme_flash = 0.0
	distortion_remaining = 0.0
	heroic_freeze_remaining = 0.0
	score_bloom_remaining = 0.0
	score_bloom_stage = 0
	spectrum_remaining = 0.0
	boss_convergence_remaining = 0.0
	boss_signal_remaining = 0.0
	edge_pulse_remaining = 0.0
	edge_pulse_duration = 0.0
	sprite_vfx.clear()
	projectile_trails.clear()
	position = Vector2.ZERO
	queue_redraw()

func set_battle_speed(multiplier: float) -> void:
	battle_speed = multiplier

func _process(delta: float) -> void:
	ambient_time += delta
	fire_remaining = maxf(0.0, fire_remaining - delta)
	level_flash = maxf(0.0, level_flash - delta)
	plasma_remaining = maxf(0.0, plasma_remaining - delta)
	orbital_remaining = maxf(0.0, orbital_remaining - delta)
	temporal_remaining = maxf(0.0, temporal_remaining - delta)
	theme_flash = maxf(0.0, theme_flash - delta)
	distortion_remaining = maxf(0.0, distortion_remaining - delta)
	heroic_freeze_remaining = maxf(0.0, heroic_freeze_remaining - delta)
	score_bloom_remaining = maxf(0.0, score_bloom_remaining - delta)
	spectrum_remaining = maxf(0.0, spectrum_remaining - delta)
	boss_convergence_remaining = maxf(0.0, boss_convergence_remaining - delta)
	boss_signal_remaining = maxf(0.0, boss_signal_remaining - delta)
	edge_pulse_remaining = maxf(0.0, edge_pulse_remaining - delta)
	for arc in electric_arcs:
		arc.life = float(arc.life) - delta
	electric_arcs = electric_arcs.filter(func(arc: Dictionary) -> bool: return float(arc.life) > 0.0)
	for beam in mechanic_beams:
		beam.life = float(beam.life) - delta
	mechanic_beams = mechanic_beams.filter(func(beam: Dictionary) -> bool: return float(beam.life) > 0.0)
	for shock in electric_shocks:
		shock.life = float(shock.life) - delta
	electric_shocks = electric_shocks.filter(func(shock: Dictionary) -> bool: return float(shock.life) > 0.0)
	shake_remaining = maxf(0.0, shake_remaining - delta)
	if shake_remaining > 0.0:
		var fade := shake_remaining / maxf(0.001, shake_duration)
		var reduced_strength := shake_strength / sqrt(battle_speed)
		position = Vector2(sin(ambient_time * 91.0), cos(ambient_time * 73.0)) * reduced_strength * fade
	else:
		position = Vector2.ZERO
		shake_strength = 0.0
		shake_duration = 0.0
	for effect in sprite_vfx:
		if float(effect.get("delay", 0.0)) > 0.0:
			effect.delay = float(effect.delay) - delta
		else:
			effect.life = float(effect.life) - delta
	sprite_vfx = sprite_vfx.filter(func(effect: Dictionary) -> bool: return float(effect.life) > 0.0)
	for trail in projectile_trails:
		trail.life = float(trail.life) - delta
	projectile_trails = projectile_trails.filter(func(trail: Dictionary) -> bool: return float(trail.life) > 0.0)
	queue_redraw()

func play_event(event: Dictionary) -> void:
	match str(event.get("type", "")):
		"shot":
			fire_remaining = 0.085
			fire_bullets = int(event.get("bullets", 1))
			fire_projectiles = int(event.get("projectiles", 1))
			fire_target_x = float(event.get("target_x", 0.0))
			fire_tier = int(event.get("visual_tier", 0))
			if _shot_style_allowed(event):
				_add_projectile_trail(event)
			var shot_color := Color.from_hsv(fmod(0.47 + float(int(event.get("serial", 0)) % 7) * 0.08, 1.0), 0.72, 1.0)
			_spawn_sprite_vfx("small_hit", fire_target_x, 118.0 + fire_tier * 16.0, shot_color)
			if int(event.get("serial", 0)) % 2 == 0:
				_spawn_sprite_vfx("hyperspeed", lerpf(fire_target_x, 1000.0, 0.5), 210.0 + fire_tier * 22.0, Color(shot_color, 0.78), -18.0)
			if bool(event.get("critical", false)):
				_spawn_sprite_vfx("big_hit", fire_target_x, 174.0 + fire_tier * 14.0, Color("#FFF27A"))
			if fire_tier >= 2 and int(event.get("serial", 0)) % 4 == 0:
				_spawn_sprite_vfx("charged", 1000.0, 118.0 + fire_tier * 9.0, Color("#66F7FF"), -24.0)
			var layers := maxi(1, int(event.get("electric_layers", 1)))
			var previous_x := fire_target_x
			for chain_x in event.get("chain_targets", []):
				var target_x := float(chain_x)
				if absf(target_x - previous_x) > 1.0:
					electric_arcs.append({"from": previous_x, "to": target_x, "life": 0.22, "max_life": 0.22, "seed": int(event.get("serial", 0)) + electric_arcs.size(), "layers": layers})
					electric_shocks.append({"x": target_x, "life": 0.25, "max_life": 0.25, "layers": layers})
					previous_x = target_x
			var return_targets: Array = event.get("return_targets", [])
			if not return_targets.is_empty():
				mechanic_beams.append({"kind": "return", "targets": return_targets.duplicate(), "life": 0.18, "max_life": 0.18})
			for portal_shot in event.get("portal_shots", []):
				mechanic_beams.append({"kind": "portal", "from": float(portal_shot.from), "to": float(portal_shot.to), "lane": int(portal_shot.get("lane", 0)), "power": int(portal_shot.get("power", 1)), "phase": int(portal_shot.get("portal_id", 0)), "life": 0.18, "max_life": 0.18})
			for mirror_shot in event.get("mirror_shots", []):
				mechanic_beams.append({"kind": "mirror", "from": float(mirror_shot.from), "mirror": float(mirror_shot.mirror), "to": float(mirror_shot.to), "lane": int(mirror_shot.get("lane", 0)), "power": int(mirror_shot.get("power", 1)), "phase": int(mirror_shot.get("mirror_id", 0)), "growth": float(mirror_shot.get("growth", 1.0)), "life": 0.48, "max_life": 0.48})
				_spawn_sprite_vfx("impact", float(mirror_shot.mirror), 112.0, Color("#B8FFFF"), 48.0 + int(mirror_shot.get("lane", 0)) * 48.0)
				_spawn_sprite_vfx("small_hit", float(mirror_shot.to), 104.0, Color("#FF8FF5"), 0.0, 0.08)
			if bool(event.get("railgun", false)):
				_trigger_shake(4.5, 0.13)
			if bool(event.get("jackpot", false)):
				_trigger_shake(7.0, 0.18)
		"kill":
			_spawn_sprite_vfx("big_hit", float(event.get("x", 0.0)), 132.0 if bool(event.get("elite", false)) else 86.0, Color("#FFF27A") if bool(event.get("elite", false)) else Color("#62F5FF"))
			_spawn_sprite_vfx("small_hit", float(event.get("x", 0.0)), 106.0 if bool(event.get("elite", false)) else 74.0, Color("#FFF27A") if bool(event.get("elite", false)) else Color("#62F5FF"))
			if bool(event.get("elite", false)):
				_spawn_sprite_vfx("impact", float(event.get("x", 0.0)), 152.0, Color("#FFF27A"))
		"level":
			level_flash = 0.75
		"combo_tier":
			var multiplier := maxf(2.0, float(event.get("multiplier", 2.0)))
			_celebrate(clampi(1 + int(log(multiplier) / log(4.0)), 1, 3), Color("#FF6EB4"))
		"split":
			_spawn_sprite_vfx("small_hit", float(event.get("x", 0.0)), 82.0, Color("#FF9B82"))
		"shield_break":
			_add_burst(float(event.get("x", 0.0)), Color("#76C7FF"), 45.0)
			_spawn_sprite_vfx("electric_shield", float(event.get("x", 0.0)), 108.0)
			_trigger_shake(3.5, 0.12)
		"armor_break", "stage_break":
			_add_burst(float(event.get("x", 0.0)), Color("#E7EDF2"), 58.0)
			_spawn_sprite_vfx("impact", float(event.get("x", 0.0)), 104.0, Color("#DFFFFF"))
			_trigger_shake(5.0, 0.15)
		"execution":
			_add_burst(float(event.get("x", 0.0)), Color("#FF3E66"), 72.0)
			_spawn_sprite_vfx("impact", float(event.get("x", 0.0)), 138.0, Color("#FF6B8A"))
			_trigger_shake(7.0, 0.18)
		"death_burst":
			_add_burst(float(event.get("x", 0.0)), Color("#FFCA3A"), float(event.get("radius", 72.0)) * 0.55)
			_spawn_sprite_vfx("explosion", float(event.get("x", 0.0)), minf(178.0, float(event.get("radius", 72.0)) * 1.25))
			_trigger_shake(5.5, 0.14)
			distortion_remaining = maxf(distortion_remaining, 0.24)
		"fusion":
			_add_burst(float(event.get("x", 0.0)), Color("#D77BFF"), 76.0)
			_spawn_sprite_vfx("constellation", float(event.get("x", 0.0)), 142.0, Color("#D77BFF"), -32.0)
			_spawn_sprite_vfx("impact", float(event.get("x", 0.0)), 112.0, Color("#F5C8FF"), 18.0, 0.08)
			_trigger_shake(5.0, 0.2)
		"incubate":
			_add_burst(float(event.get("x", 0.0)), Color("#E8A6FF"), 30.0)
			_spawn_sprite_vfx("electric_shield", float(event.get("x", 0.0)), 84.0, Color("#E8A6FF"))
		"enrage":
			_add_burst(float(event.get("x", 0.0)), Color("#FF3E66"), 42.0)
			_spawn_sprite_vfx("impact", float(event.get("x", 0.0)), 92.0, Color("#FF3E66"))
		"massacre":
			_add_burst(float(event.get("x", 0.0)), Color("#FFB547"), 96.0)
			_spawn_sprite_vfx("explosion", float(event.get("x", 0.0)), 178.0, Color("#FFF27A"))
			_spawn_sprite_vfx("magma", float(event.get("x", 0.0)), 210.0, Color("#FF7A32"), 18.0, 0.08)
			_spawn_sprite_vfx("constellation", float(event.get("x", 0.0)), 228.0, Color("#FFF27A"), -38.0, 0.14)
			_trigger_shake(9.0, 0.23)
		"overdrive":
			_spawn_sprite_vfx("constellation", 320.0, 192.0, Color("#FFB547"), -20.0)
			spectrum_remaining = maxf(spectrum_remaining, 0.42)
			_trigger_shake(4.0, 0.28)
		"plasma_beam":
			plasma_remaining = 0.28
			distortion_remaining = 0.32
			_spawn_sprite_vfx("impact", 370.0, 126.0, Color("#8DFFFF"))
			_spawn_sprite_vfx("impact", 610.0, 154.0, Color("#FF8FF5"), 8.0, 0.06)
			_spawn_sprite_vfx("constellation", 500.0, 210.0, Color("#FFFFFF"), -44.0, 0.1)
			_trigger_shake(10.0, 0.25)
		"orbital_strike":
			orbital_remaining = 0.42
			orbital_x = float(event.get("x", 0.0))
			_add_burst(orbital_x, Color("#FFB547"), float(event.get("radius", 135.0)) * 0.7)
			_spawn_sprite_vfx("explosion", orbital_x, minf(240.0, float(event.get("radius", 135.0)) * 1.45))
			_spawn_sprite_vfx("magma", orbital_x, minf(280.0, float(event.get("radius", 135.0)) * 1.7), Color("#FFB547"), 18.0)
			_trigger_shake(11.0, 0.28)
		"temporal_reversal":
			temporal_remaining = 0.46
			_spawn_sprite_vfx("hyperspeed", 500.0, 540.0, Color("#B99CFF"))
			_spawn_sprite_vfx("constellation", 500.0, 260.0, Color("#B99CFF"), -42.0)
			_spawn_sprite_vfx("small_hit", 360.0, 92.0, Color("#8DFFFF"), 10.0, 0.05)
			_spawn_sprite_vfx("small_hit", 640.0, 92.0, Color("#FF8FF5"), -10.0, 0.1)
			_trigger_shake(6.0, 0.24)
		"score_overflow":
			score_bloom_stage = int(event.get("stage", score_bloom_stage))
			score_bloom_remaining = maxf(score_bloom_remaining, 0.52)
			theme_flash = maxf(theme_flash, 0.82)
			distortion_remaining = maxf(distortion_remaining, 0.22)
			_trigger_shake(6.5, 0.18)
		"theme_shift":
			theme_flash = 0.65
			_spawn_sprite_vfx("constellation", 500.0, 520.0, _theme_palette().accent, -54.0)
			_trigger_shake(5.0, 0.3)
		"portal_open":
			var portal: Dictionary = event.get("portal", {})
			_add_burst(float(portal.get("x", 0.0)), Color("#D46BFF"), 46.0)
			_spawn_sprite_vfx("vortex", float(portal.get("x", 0.0)), 118.0, Color("#E8A6FF"), -48.0)
			_spawn_sprite_vfx("tentacles", float(portal.get("x", 0.0)), 152.0, Color("#D77BFF"), -22.0)
			_spawn_sprite_vfx("electric_shield", float(portal.get("x", 0.0)), 126.0, Color("#D77BFF"), -42.0)
			_spawn_sprite_vfx("constellation", float(portal.get("x", 0.0)), 174.0, Color("#E8A6FF"), -62.0, 0.08)
		"portal_overcharge":
			var portal: Dictionary = event.get("portal", {})
			_add_burst(float(portal.get("x", 0.0)), Color("#FF55E8"), 76.0)
			_spawn_sprite_vfx("explosion", float(portal.get("x", 0.0)), 148.0, Color("#FF55E8"))
			_spawn_sprite_vfx("constellation", float(portal.get("x", 0.0)), 192.0, Color("#FFFFFF"), -40.0, 0.08)
			distortion_remaining = maxf(distortion_remaining, 0.18)
			_trigger_shake(5.5, 0.16)
		"portal_power_echo":
			distortion_remaining = maxf(distortion_remaining, 0.28)
			_trigger_shake(7.0, 0.2)
		"mirror_open":
			var mirror: Dictionary = event.get("mirror", {})
			_add_burst(float(mirror.get("x", 0.0)), Color("#DFFFFF"), 38.0)
			_spawn_sprite_vfx("electric_shield", float(mirror.get("x", 0.0)), 96.0, Color("#DFFFFF"), -24.0)
			_spawn_sprite_vfx("constellation", float(mirror.get("x", 0.0)), 124.0, Color("#FF8FF5"), -36.0, 0.06)
		"mirror_overcharge":
			var mirror: Dictionary = event.get("mirror", {})
			_add_burst(float(mirror.get("x", 0.0)), Color("#8DFFFF"), 68.0)
			_spawn_sprite_vfx("impact", float(mirror.get("x", 0.0)), 134.0, Color("#FFFFFF"))
			_spawn_sprite_vfx("electric_shield", float(mirror.get("x", 0.0)), 150.0, Color("#8DFFFF"), -18.0, 0.08)
			_trigger_shake(4.5, 0.15)
		"mirror_break":
			_add_burst(float(event.get("x", 0.0)), Color("#FFFFFF"), 92.0)
			_spawn_sprite_vfx("impact", float(event.get("x", 0.0)), 156.0, Color("#DFFFFF"))
			distortion_remaining = maxf(distortion_remaining, 0.34)
			_trigger_shake(9.0, 0.22)
		"electric_circuit":
			var targets: Array = event.get("targets", [])
			for index in targets.size():
				var from_x := float(targets[index])
				var to_x := float(targets[(index + 1) % targets.size()])
				electric_arcs.append({"from": from_x, "to": to_x, "life": 0.34, "max_life": 0.34, "seed": index * 31 + targets.size(), "layers": maxi(3, int(event.get("layers", 3)))})
				electric_shocks.append({"x": from_x, "life": 0.38, "max_life": 0.38, "layers": maxi(3, int(event.get("layers", 3)))})
			_trigger_shake(8.0, 0.2)
		"emergency_shot":
			_add_burst(float(event.get("x", 0.0)), Color("#FF3E66"), 58.0)
		"sequence_guard":
			_spawn_sprite_vfx("wheel", 940.0, 142.0, Color("#8DFFFF"), -24.0)
			_spawn_sprite_vfx("electric_shield", 940.0, 128.0, Color("#8DFFFF"), -22.0)
			_trigger_shake(3.0, 0.12)
		"projectile_spectrum":
			spectrum_remaining = 0.72
			theme_flash = maxf(theme_flash, 0.34)
			_trigger_shake(5.0 + minf(5.0, float(event.get("gain", 1))), 0.2)
		"high_stakes_unlocked":
			spectrum_remaining = 1.1
			distortion_remaining = maxf(distortion_remaining, 0.65)
			theme_flash = maxf(theme_flash, 1.0)
			_trigger_shake(15.0, 0.48)
		"enemy_rule_escalation":
			distortion_remaining = maxf(distortion_remaining, 0.28)
			_trigger_shake(8.0, 0.22)
		"draft":
			if str(event.get("kind", "normal")) == "heroic":
				heroic_freeze_remaining = 1.0
				_trigger_shake(12.0, 0.34)
		"heroic_evolution":
			heroic_freeze_remaining = 0.75
			distortion_remaining = 0.55
			_spawn_sprite_vfx("anima", 500.0, 420.0, Color("#FFFFFF"), -42.0)
			_spawn_sprite_vfx("constellation", 500.0, 390.0, Color("#FFFFFF"), -48.0)
			_spawn_sprite_vfx("explosion", 500.0, 198.0, Color("#DFFFFF"), 12.0, 0.1)
			_trigger_shake(14.0, 0.4)
			_celebrate(4, Color("#DFFFFF"))
		"rank_up":
			spectrum_remaining = maxf(spectrum_remaining, 0.9)
			theme_flash = maxf(theme_flash, 0.72)
			_spawn_sprite_vfx("constellation", 500.0, 440.0, _score_rank_color(int(event.get("index", 0))), -48.0)
			_trigger_shake(8.0 + int(event.get("index", 0)) * 1.2, 0.28)
			_celebrate(clampi(2 + int(event.get("index", 0)) / 2, 2, 4), _score_rank_color(int(event.get("index", 0))))
		"record_broken":
			score_bloom_remaining = maxf(score_bloom_remaining, 0.9)
			distortion_remaining = maxf(distortion_remaining, 0.28)
			_trigger_shake(10.0, 0.32)
			_celebrate(4, Color("#FFF27A"))
		"boss_convergence":
			boss_convergence_remaining = 1.15
			distortion_remaining = maxf(distortion_remaining, 0.7)
			_trigger_shake(13.0, 0.55)
		"boss_spawn":
			boss_signal_remaining = 1.2
			boss_convergence_remaining = 0.0
			theme_flash = maxf(theme_flash, 0.85)
			distortion_remaining = maxf(distortion_remaining, 0.42)
			_add_burst(float(event.get("x", 220.0)), Color("#D8F58A"), 150.0)
			_spawn_sprite_vfx("vortex", float(event.get("x", 220.0)), 220.0, Color("#D8F58A"))
			_spawn_sprite_vfx("constellation", float(event.get("x", 220.0)), 250.0, Color("#D8F58A"), -48.0)
			_spawn_sprite_vfx("impact", float(event.get("x", 220.0)), 192.0, Color("#FFFFFF"), 18.0, 0.08)
			_spawn_sprite_vfx("explosion", float(event.get("x", 220.0)), 220.0, Color("#E9FF9A"), 30.0, 0.16)
			_trigger_shake(18.0, 0.62)
		"boss_segment_break":
			_add_burst(float(event.get("x", 0.0)), Color("#E9FF9A"), 82.0)
			_spawn_sprite_vfx("impact", float(event.get("x", 0.0)), 138.0, Color("#FFFFFF"))
			_spawn_sprite_vfx("explosion", float(event.get("x", 0.0)), 162.0, Color("#E9FF9A"), 12.0, 0.08)
			distortion_remaining = maxf(distortion_remaining, 0.18)
			_trigger_shake(8.0, 0.2)
		"boss_phase":
			boss_signal_remaining = 0.72
			distortion_remaining = maxf(distortion_remaining, 0.5)
			_add_burst(float(event.get("x", 0.0)), Color("#FFFFFF"), 128.0)
			_spawn_sprite_vfx("explosion", float(event.get("x", 0.0)), 210.0, Color("#E9FF9A"))
			_trigger_shake(15.0, 0.42)
		"boss_defeated":
			boss_signal_remaining = 1.4
			score_bloom_remaining = maxf(score_bloom_remaining, 1.1)
			spectrum_remaining = maxf(spectrum_remaining, 1.2)
			distortion_remaining = maxf(distortion_remaining, 0.72)
			_trigger_shake(22.0, 0.75)
			_celebrate(5, Color("#E9FF9A"))
		"near_breach", "near_breach_kill":
			_add_burst(float(event.get("x", 900.0)), Color("#FF506D"), 92.0)
			theme_flash = maxf(theme_flash, 0.52)
			_trigger_shake(9.0, 0.24)
		"invasion_portal":
			_add_burst(float(event.get("x", 420.0)), Color("#D77BFF"), 64.0)
			distortion_remaining = maxf(distortion_remaining, 0.22)
		"invasion_duplicate":
			_add_burst(float(event.get("x", 500.0)), Color("#FF6B8A"), 74.0)
			spectrum_remaining = maxf(spectrum_remaining, 0.34)
		"invasion_nemesis":
			boss_signal_remaining = 1.0
			distortion_remaining = maxf(distortion_remaining, 0.62)
			_add_burst(float(event.get("x", 200.0)), Color("#FF284F"), 142.0)
			_trigger_shake(17.0, 0.55)
		"invasion_success":
			score_bloom_remaining = 1.3
			spectrum_remaining = 1.4
			distortion_remaining = 0.8
			theme_flash = 1.0
			_add_burst(1000.0, Color("#FFF27A"), 190.0)
			_trigger_shake(24.0, 0.85)
			_celebrate(5, Color("#FFF27A"))
		"invasion_evolution", "close_evolution":
			spectrum_remaining = maxf(spectrum_remaining, 0.9)
			theme_flash = maxf(theme_flash, 0.72)
			_trigger_shake(12.0, 0.34)
		"ghost_construct_hijack":
			distortion_remaining = 0.75
			_trigger_shake(16.0, 0.48)

func _add_burst(logical_x: float, color: Color, radius: float) -> void:
	var effect_id := "small_hit"
	if radius >= 100.0:
		effect_id = "explosion"
	elif radius >= 52.0:
		effect_id = "impact"
	_spawn_sprite_vfx(effect_id, logical_x, clampf(radius * 1.55, 68.0, 260.0), color)

func _shot_style_allowed(event: Dictionary) -> bool:
	if review_policy == null:
		return true
	var review_id := "shot_common"
	if bool(event.get("railgun", false)):
		review_id = "shot_railgun"
	elif int(event.get("projectiles", 1)) >= 3:
		review_id = "shot_multishot"
	return review_policy.is_allowed(review_id)

func _add_projectile_trail(event: Dictionary) -> void:
	if projectile_trails.size() >= 18:
		projectile_trails.pop_front()
	projectile_trails.append({
		"from": Vector2(PLAYER_X - 48.0, LANE_Y - 24.0),
		"to": Vector2(_world_x(float(event.get("target_x", 0.0))), LANE_Y),
		"life": 0.18,
		"max_life": 0.18,
		"tier": int(event.get("visual_tier", 0)),
		"projectiles": maxi(1, int(event.get("projectiles", 1))),
		"serial": int(event.get("serial", 0)),
		"critical": bool(event.get("critical", false)),
	})

func _spawn_sprite_vfx(effect_id: String, logical_x: float, size: float, tint: Color = Color.WHITE, y_offset: float = 0.0, delay: float = 0.0) -> void:
	if not VFX_SPECS.has(effect_id) or not vfx_textures.has(effect_id) or vfx_textures[effect_id] == null:
		return
	var review_id := str(VFX_REVIEW_IDS.get(effect_id, ""))
	if review_policy != null and not review_id.is_empty() and review_policy.is_rejected(review_id):
		return
	if sprite_vfx.size() >= MAX_SPRITE_VFX:
		sprite_vfx.pop_front()
	var duration := float(VFX_SPECS[effect_id].duration)
	sprite_vfx.append({
		"id": effect_id,
		"x": _world_x(logical_x),
		"y": LANE_Y - 6.0 + y_offset,
		"size": size,
		"tint": tint,
		"life": duration,
		"max_life": duration,
		"delay": delay,
	})

func _trigger_shake(strength: float, duration: float) -> void:
	shake_strength = maxf(shake_strength, strength)
	shake_remaining = maxf(shake_remaining, duration)
	shake_duration = maxf(shake_duration, duration)

func _draw() -> void:
	_draw_background()
	_draw_lane()
	if model != null:
		_draw_constructs()
		_draw_enemies()
		_draw_global_powers()
		_draw_fire()
		_draw_mechanic_beams()
		_draw_electric_arcs()
	_draw_player()
	_draw_sprite_vfx()
	_draw_boss_signal()
	if level_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.10, 0.78, 0.76, level_flash * 0.08), true)
	if theme_flash > 0.0:
		var palette := _theme_palette()
		draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(palette.accent, theme_flash * 0.32), true)
	if temporal_remaining > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.55, 0.25, 1.0, temporal_remaining * 0.18), true)
	if score_bloom_remaining > 0.0:
		_draw_score_bloom()
	if spectrum_remaining > 0.0:
		_draw_projectile_spectrum()
	_draw_distortion()
	_draw_heroic_rupture()
	_draw_edge_pulse()

func _draw_sprite_vfx() -> void:
	for effect in sprite_vfx:
		if float(effect.get("delay", 0.0)) > 0.0:
			continue
		var effect_id := str(effect.id)
		var spec: Dictionary = VFX_SPECS[effect_id]
		var texture: Texture2D = vfx_textures[effect_id]
		var columns := int(spec.columns)
		var rows := int(spec.rows)
		var frame_count := int(spec.frames)
		var duration := float(effect.max_life)
		var progress := clampf(1.0 - float(effect.life) / duration, 0.0, 0.9999)
		var frame := mini(frame_count - 1, int(progress * frame_count))
		var texture_size := texture.get_size()
		var cell_size := Vector2(texture_size.x / columns, texture_size.y / rows)
		var row := mini(rows - 1, floori(float(frame) / float(columns)))
		var source := Rect2(Vector2((frame % columns) * cell_size.x, row * cell_size.y), cell_size)
		var width := float(effect.size)
		var draw_size := Vector2(width, width * cell_size.y / cell_size.x)
		var center := Vector2(float(effect.x), float(effect.y))
		var fade := clampf(float(effect.life) / maxf(0.12, duration * 0.3), 0.0, 1.0)
		draw_texture_rect_region(texture, Rect2(center - draw_size * 0.5, draw_size), source, Color(effect.tint, fade))

func _draw_edge_pulse() -> void:
	if edge_pulse_remaining <= 0.0:
		return
	var ratio := edge_pulse_remaining / maxf(0.01, edge_pulse_duration)
	var width := 16.0 + (1.0 - ratio) * 36.0
	var color := Color(edge_pulse_color, ratio * 0.42)
	draw_rect(Rect2(0.0, 0.0, 1280.0, width), color, true)
	draw_rect(Rect2(0.0, 720.0 - width, 1280.0, width), color, true)
	draw_rect(Rect2(0.0, width, width, 720.0 - width * 2.0), color, true)
	draw_rect(Rect2(1280.0 - width, width, width, 720.0 - width * 2.0), color, true)

func _celebrate(intensity: int, color: Color = Color("#FFF27A")) -> void:
	var count := clampi(intensity * 3, 3, 15)
	var approved_effects := ["explosion", "impact", "constellation", "magma", "small_hit"]
	for index in count:
		var effect_id: String = approved_effects[index % approved_effects.size()]
		var logical_x := fmod(93.0 + index * 181.0, 940.0) + 30.0
		var hue := fmod(color.h + index * 0.137, 1.0)
		var tint := Color.from_hsv(hue, 0.72, 1.0)
		var y_offset := -175.0 + fmod(float(index * 73), 310.0)
		_spawn_sprite_vfx(effect_id, logical_x, 120.0 + intensity * 22.0 + (index % 3) * 18.0, tint, y_offset, index * 0.065)
	edge_pulse_color = color
	edge_pulse_duration = 0.42 + intensity * 0.13
	edge_pulse_remaining = edge_pulse_duration

func _draw_background() -> void:
	var stage := clampi(int(model.score_theme_stage) if model != null else 0, 0, background_art.size() - 1)
	var texture := background_art[stage] if stage < background_art.size() else null
	if texture != null:
		draw_texture_rect(texture, Rect2(0, 0, 1280, 720), false, Color(0.78, 0.82, 0.86, 1.0))
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.005, 0.012, 0.02, 0.16), true)
	else:
		draw_rect(Rect2(0, 0, 1280, 720), Color("#07121A"), true)

func _draw_lane() -> void:
	var palette := _theme_palette()
	var invasion: bool = model != null and model.has_method("is_invasion_mode") and bool(model.is_invasion_mode())
	draw_rect(Rect2(PORTAL_X, LANE_Y - 70, PLAYER_X - PORTAL_X, 168), Color(0.005, 0.012, 0.018, 0.13), true)
	var ruler_font: Font = ThemeDB.fallback_font
	for logical_distance in [0, 250, 500, 750, 1000]:
		var ruler_x := _world_x(float(logical_distance))
		var tick_height := 22.0 if logical_distance in [0, 500, 1000] else 15.0
		draw_line(Vector2(ruler_x, LANE_Y + 92), Vector2(ruler_x, LANE_Y + 92 + tick_height), Color(palette.accent, 0.72), 2.0)
		var label := ("INVASAO 0" if invasion else "ENTRADA 0") if logical_distance == 0 else (("FANTASMA 1000" if invasion else "DEFESA 1000") if logical_distance == 1000 else str(logical_distance))
		var label_width := 142.0 if logical_distance in [0, 1000] else 96.0
		var label_x := clampf(ruler_x - label_width * 0.5, 6.0, get_viewport_rect().size.x - label_width - 6.0)
		draw_string(ruler_font, Vector2(label_x, LANE_Y + 132), label, HORIZONTAL_ALIGNMENT_CENTER, label_width, 13, Color(palette.accent, 0.82))
	if model != null:
		var range_start := _world_x(model.get_attack_boundary())
		draw_rect(Rect2(range_start, LANE_Y - 66, PLAYER_X - range_start, 156), Color(0.14, 0.92, 0.82, 0.035), true)
		draw_line(Vector2(range_start, LANE_Y - 76), Vector2(range_start, LANE_Y + 98), Color(palette.accent, 0.58), 2.0, true)
		draw_circle(Vector2(range_start, LANE_Y + 99), 5.0, palette.accent)
		var range_title := "ALCANCE FANTASMA" if model.has_method("is_invasion_mode") and bool(model.is_invasion_mode()) else "ALCANCE"
		draw_string(ruler_font, Vector2(range_start - 75, LANE_Y - 91), "%s %d" % [range_title, roundi(CORRIDOR_LENGTH - model.get_attack_boundary())], HORIZONTAL_ALIGNMENT_CENTER, 150, 14, palette.accent)

func _draw_portal() -> void:
	var pulse := 0.72 + sin(ambient_time * 3.0) * 0.16
	var palette := _theme_palette()
	draw_rect(Rect2(PORTAL_X - 38, LANE_Y - 122, 76, 240), Color("#071519"), true)
	if portal_art != null:
		draw_texture_rect(portal_art, Rect2(PORTAL_X - 78.0, LANE_Y - 78.0, 156.0, 156.0), false, Color(1.0, 1.0, 1.0, 0.92))
	draw_arc(Vector2(PORTAL_X, LANE_Y), 65, -PI / 2.0, PI / 2.0, 32, Color(palette.accent, pulse), 7.0, true)
	draw_arc(Vector2(PORTAL_X, LANE_Y), 48, -PI / 2.0, PI / 2.0, 24, Color(1.0, 0.55, 0.18, pulse * 0.8), 3.0, true)
	draw_rect(Rect2(PORTAL_X - 31, LANE_Y - 96, 34, 192), Color(0.03, 0.48, 0.45, 0.18), true)

func _draw_player() -> void:
	var tier: int = model.get_visual_tier() if model != null else 0
	var invasion: bool = model != null and model.has_method("is_invasion_mode") and bool(model.is_invasion_mode())
	var aura_radius: float = 43.0 + tier * 6.0 + sin(ambient_time * 4.0) * 2.0
	if invasion:
		for ring in 3:
			draw_arc(Vector2(PLAYER_X, LANE_Y), aura_radius + 12.0 + ring * 9.0, -ambient_time * (1.2 + ring * 0.3), -ambient_time * (1.2 + ring * 0.3) + PI * 1.35, 28, Color(1.0, 0.31, 0.48, 0.38 - ring * 0.08), 3.0, true)
		draw_string(ThemeDB.fallback_font, Vector2(PLAYER_X - 105.0, LANE_Y - 112.0), "FANTASMA", HORIZONTAL_ALIGNMENT_CENTER, 150, 15, Color("#FF9BB0"))
	if model != null and float(model.overdrive_active_remaining) > 0.0:
		draw_circle(Vector2(PLAYER_X, LANE_Y), aura_radius + 20.0 + sin(ambient_time * 13.0) * 6.0, Color(1.0, 0.55, 0.15, 0.14))
		draw_arc(Vector2(PLAYER_X, LANE_Y), aura_radius + 14.0, ambient_time * 3.0, ambient_time * 3.0 + PI * 1.45, 30, Color("#FFB547"), 4.0, true)
	if player_art != null:
		draw_texture_rect(player_art, Rect2(PLAYER_X - 156.0, LANE_Y - 78.0, 150.0, 88.0), false, Color("#FFB7C8") if invasion else Color(1.0, 1.0, 1.0, 0.90))
	draw_circle(Vector2(PLAYER_X, LANE_Y), aura_radius, Color(0.15, 0.86, 0.78, 0.06 + tier * 0.025))
	if player_body_art != null:
		var body_tint := Color("#FFB7C8") if invasion else Color(1.0, 1.0, 1.0, 0.98)
		draw_texture_rect(player_body_art, Rect2(PLAYER_X - 100.0, LANE_Y - 100.0, 200.0, 200.0), false, body_tint)

func _draw_enemies() -> void:
	var count: int = model.enemies.size()
	for enemy in model.enemies:
		var pos := Vector2(_world_x(float(enemy.x)), LANE_Y + sin(float(enemy.id) * 2.17) * 7.0)
		if bool(enemy.get("boss", false)):
			_draw_boss_part(enemy, pos)
			continue
		var elite := bool(enemy.elite)
		var kind := str(enemy.get("kind", "marcher"))
		var radius := 10.0 if kind in ["fragment", "brood"] else (34.0 if kind == "colossus" else (25.0 if elite else (22.0 if kind == "armored" else 18.0)))
		radius += int(enemy.get("fusion_rank", 0)) * 6.0
		var color := Color(str(enemy.get("color", "#30D5C8")))
		if elite:
			draw_circle(pos, radius + 9.0 + sin(ambient_time * 5.0) * 2.0, Color(1.0, 0.52, 0.16, 0.13))
		if int(enemy.get("fusion_rank", 0)) > 0:
			for ring in int(enemy.fusion_rank):
				draw_arc(pos, radius + 7.0 + ring * 5.0, ambient_time * (1.4 + ring), ambient_time * (1.4 + ring) + PI * 1.25, 24, Color(0.85, 0.48, 1.0, 0.58), 2.0, true)
		if bool(enemy.get("enraged", false)):
			draw_line(pos + Vector2(-radius - 24, -7), pos + Vector2(-radius, -7), Color("#FF3E66"), 4.0)
			draw_line(pos + Vector2(-radius - 17, 7), pos + Vector2(-radius, 7), Color(1.0, 0.25, 0.4, 0.55), 3.0)
		_draw_enemy_model(kind, pos, radius, color, elite, int(enemy.id))
		if elite or count <= 55:
			var health_ratio := clampf(float(enemy.hp) / float(enemy.max_hp), 0.0, 1.0)
			draw_rect(Rect2(pos.x - radius, pos.y - radius - 11, radius * 2.0, 4), Color("#071014"), true)
			draw_rect(Rect2(pos.x - radius, pos.y - radius - 11, radius * 2.0 * health_ratio, 4), color, true)
			var max_shield := float(enemy.get("max_shield", 0.0))
			if max_shield > 0.0:
				var shield_ratio := clampf(float(enemy.get("shield", 0.0)) / max_shield, 0.0, 1.0)
				draw_rect(Rect2(pos.x - radius, pos.y - radius - 17, radius * 2.0, 3), Color("#071014"), true)
				draw_rect(Rect2(pos.x - radius, pos.y - radius - 17, radius * 2.0 * shield_ratio, 3), Color("#76C7FF"), true)
			var max_plates := int(enemy.get("max_armor_plates", 0))
			if max_plates > 0:
				var armor_ratio := clampf(float(enemy.get("armor_plates", 0)) / max_plates, 0.0, 1.0)
				draw_rect(Rect2(pos.x - radius, pos.y - radius - 17, radius * 2.0, 3), Color("#071014"), true)
				draw_rect(Rect2(pos.x - radius, pos.y - radius - 17, radius * 2.0 * armor_ratio, 3), Color("#DDE8EF"), true)

func _draw_enemy_model(kind: String, pos: Vector2, radius: float, color: Color, elite: bool, enemy_id: int) -> void:
	var marcher_skins := ["trilobite", "eye_drone", "puglin", "rat", "frog", "snake"]
	var art_id: String = marcher_skins[absi(enemy_id) % marcher_skins.size()]
	match kind:
		"runner": art_id = "wasp"
		"splitter": art_id = "rat"
		"fragment": art_id = "frog"
		"regenerator": art_id = "puglin" if enemy_id % 2 == 0 else "frog"
		"incubator": art_id = "snake"
		"brood": art_id = "rat"
		"shielded": art_id = "quad_shell"
		"armored": art_id = "trilobite"
		"unstable": art_id = "snake_angry"
		"colossus": art_id = "snake"
		"berserker": art_id = "snake_angry"
	art_id = _allowed_enemy_art(art_id, enemy_id)
	if art_id.is_empty():
		return
	var texture: Texture2D = enemy_art.get(art_id)
	if texture == null:
		return
	var pulse := 1.0 + sin(ambient_time * 3.8 + enemy_id * 0.71) * 0.045
	var width := maxf(34.0, radius * (3.9 if art_id in ["quad_shell", "snake", "snake_angry"] else 3.55)) * pulse
	var height := width
	var tint := Color(1.0, 0.9, 0.72, 1.0) if elite else Color(0.92 + color.r * 0.08, 0.92 + color.g * 0.08, 0.95 + color.b * 0.05, 0.98)
	if elite:
		draw_circle(pos, width * 0.42, Color(Color("#FFB547"), 0.11))
	draw_texture_rect(texture, Rect2(pos.x - width * 0.5, pos.y - height * 0.54, width, height), false, tint)

func _allowed_enemy_art(preferred_id: String, enemy_id: int) -> String:
	if review_policy == null or review_policy.is_allowed(str(ENEMY_REVIEW_IDS.get(preferred_id, ""))):
		return preferred_id
	var allowed: Array[String] = []
	for candidate in ["puglin", "eye_drone", "quad_shell", "trilobite", "wasp", "frog", "rat", "snake", "snake_angry"]:
		if review_policy.is_allowed(str(ENEMY_REVIEW_IDS[candidate])):
			allowed.append(candidate)
	return allowed[absi(enemy_id) % allowed.size()] if not allowed.is_empty() else ""

func _score_rank_color(index: int) -> Color:
	var colors := [Color("#FFB547"), Color("#E8FFFF"), Color("#FFF27A"), Color("#70D7FF"), Color("#FF6EB4"), Color("#FF674D"), Color.WHITE]
	return colors[clampi(index, 0, colors.size() - 1)]

func _draw_boss_part(enemy: Dictionary, pos: Vector2) -> void:
	var color := Color(str(enemy.get("color", "#D8F58A")))
	var health_ratio := clampf(float(enemy.hp) / maxf(1.0, float(enemy.max_hp)), 0.0, 1.0)
	if not bool(enemy.get("boss_core", false)):
		var segment_index := int(enemy.get("boss_segment", 0))
		var orbit := 18.0 + (segment_index % 3) * 4.0
		var segment_pos := pos + Vector2(0.0, sin(ambient_time * 2.8 + segment_index) * orbit)
		draw_circle(segment_pos, 20.0, Color("#071519"))
		draw_arc(segment_pos, 22.0, ambient_time * 1.7 + segment_index, ambient_time * 1.7 + segment_index + PI * 1.55, 18, Color(color, 0.85), 5.0, true)
		draw_circle(segment_pos, 7.0 + sin(ambient_time * 6.0 + segment_index) * 2.0, Color("#F4FFC4"))
		draw_rect(Rect2(segment_pos.x - 21.0, segment_pos.y - 34.0, 42.0, 4.0), Color("#071014"), true)
		draw_rect(Rect2(segment_pos.x - 21.0, segment_pos.y - 34.0, 42.0 * health_ratio, 4.0), color, true)
		return
	var kind := str(enemy.get("boss_kind", "leviathan"))
	var texture: Texture2D = boss_art.get(kind)
	var width := 360.0 if kind == "serpent" else (310.0 if kind == "medusa" else 286.0)
	var aspect := float(texture.get_height()) / maxf(1.0, float(texture.get_width())) if texture != null else 0.7
	var height := width * aspect
	var pulse := 0.86 + sin(ambient_time * 5.0) * 0.09
	draw_circle(pos, 76.0 + sin(ambient_time * 2.7) * 7.0, Color(color, 0.09))
	draw_arc(pos, 84.0, -ambient_time, -ambient_time + PI * 1.55, 38, Color(color, 0.58), 4.0, true)
	if texture != null:
		draw_texture_rect(texture, Rect2(pos.x - width * 0.5, pos.y - height * 0.5, width, height), false, Color(1.0, 1.0, 1.0, pulse))
	else:
		draw_circle(pos, 54.0, color)
	draw_rect(Rect2(pos.x - 92.0, pos.y - height * 0.5 - 17.0, 184.0, 7.0), Color("#071014"), true)
	draw_rect(Rect2(pos.x - 92.0, pos.y - height * 0.5 - 17.0, 184.0 * health_ratio, 7.0), color, true)

func _draw_boss_signal() -> void:
	if boss_convergence_remaining > 0.0:
		var strength := clampf(boss_convergence_remaining, 0.0, 1.0)
		for index in 18:
			var offset := fmod(ambient_time * (110.0 + index * 3.0) + index * 73.0, 1120.0)
			var x := PORTAL_X + offset
			draw_line(Vector2(x, LANE_Y - 104.0), Vector2(640.0, LANE_Y), Color(0.84, 1.0, 0.55, strength * 0.18), 2.0)
		draw_arc(Vector2(640.0, LANE_Y), 90.0 + sin(ambient_time * 18.0) * 25.0, 0.0, TAU, 42, Color(0.92, 1.0, 0.65, strength * 0.72), 6.0, true)
	if boss_signal_remaining > 0.0:
		var alpha := clampf(boss_signal_remaining, 0.0, 1.0)
		for y in range(0, 720, 18):
			draw_rect(Rect2(0.0, y, 1280.0, 2.0), Color(0.85, 1.0, 0.55, alpha * 0.055), true)

func _draw_global_powers() -> void:
	if plasma_remaining > 0.0:
		var alpha := clampf(plasma_remaining / 0.28, 0.0, 1.0)
		var start := Vector2(PORTAL_X + 6.0, LANE_Y)
		var finish := Vector2(PLAYER_X - 48.0, LANE_Y)
		draw_line(start, finish, Color(0.1, 1.0, 0.92, alpha * 0.22), 42.0, true)
		draw_line(start, finish, Color(0.35, 0.95, 1.0, alpha * 0.72), 18.0, true)
		draw_line(start, finish, Color(0.95, 1.0, 1.0, alpha), 5.0, true)
		for node_index in 12:
			var node_x := lerpf(start.x, finish.x, float(node_index) / 11.0)
			draw_circle(Vector2(node_x, LANE_Y + sin(ambient_time * 22.0 + node_index) * 13.0), 3.0 + alpha * 3.0, Color(0.55, 1.0, 0.96, alpha * 0.8))
	if orbital_remaining > 0.0:
		var alpha := clampf(orbital_remaining / 0.42, 0.0, 1.0)
		var x := _world_x(orbital_x)
		draw_line(Vector2(x, 0), Vector2(x, LANE_Y), Color(1.0, 0.66, 0.2, alpha * 0.34), 34.0, true)
		draw_line(Vector2(x, 0), Vector2(x, LANE_Y), Color(1.0, 0.94, 0.72, alpha), 7.0, true)
		draw_circle(Vector2(x, LANE_Y), 30.0 + (1.0 - alpha) * 75.0, Color(1.0, 0.55, 0.1, alpha * 0.16))
	if temporal_remaining > 0.0:
		var alpha := clampf(temporal_remaining / 0.46, 0.0, 1.0)
		for line_index in 7:
			var y := LANE_Y - 60.0 + line_index * 20.0
			var slide := fmod(ambient_time * 420.0 + line_index * 47.0, 180.0)
			draw_line(Vector2(PLAYER_X - slide, y), Vector2(PLAYER_X - slide - 95.0, y), Color(0.72, 0.42, 1.0, alpha * 0.65), 3.0, true)

func _draw_constructs() -> void:
	for portal in model.portals:
		var lane := int(portal.get("lane", 0))
		var power := maxi(1, int(portal.get("power", 1)))
		var center := Vector2(_world_x(float(portal.x)), LANE_Y - 52.0 - lane * 54.0)
		var heroic := bool(portal.get("heroic", false))
		var pulse := 1.0 + sin(ambient_time * 8.0 + float(portal.id)) * 0.12
		var direction := float(portal.direction)
		var portal_color := Color.from_hsv(fmod(0.76 + float(portal.id) * 0.071, 1.0), 0.78, 1.0)
		draw_circle(center, (31.0 + minf(10.0, power * 1.2)) * pulse, Color(portal_color, 0.18 if not heroic else 0.28))
		draw_arc(center, 25.0 * pulse, ambient_time * direction * 2.2, ambient_time * direction * 2.2 + PI * 1.55, 28, portal_color, 5.0 + minf(5.0, power * 0.45), true)
		draw_arc(center, 15.0, -ambient_time * direction * 3.1, -ambient_time * direction * 3.1 + PI * 1.25, 20, Color("#77FFF0"), 2.0, true)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(direction * 32.0, 0.0),
			center + Vector2(direction * 21.0, -7.0),
			center + Vector2(direction * 21.0, 7.0),
		]), Color("#FFFFFF"))
		if power > 1:
			draw_string(ThemeDB.fallback_font, center + Vector2(-18.0, 47.0), "x%d" % power, HORIZONTAL_ALIGNMENT_CENTER, 36, 12, Color("#FFFFFF"))
		if heroic:
			draw_arc(center, 36.0 + sin(ambient_time * 5.0) * 2.0, 0.0, TAU, 28, Color("#FFF5C7"), 2.0, true)
	for mirror in model.mirrors:
		var lane := int(mirror.get("lane", 0))
		var power := maxi(1, int(mirror.get("power", 1)))
		var center := Vector2(_world_x(float(mirror.x)), LANE_Y + 48.0 + lane * 48.0)
		var heroic := bool(mirror.get("heroic", false))
		var tilt := float(mirror.tilt)
		var mirror_color := Color.from_hsv(fmod(0.48 + float(mirror.id) * 0.083, 1.0), 0.48, 1.0)
		var shield_texture: Texture2D = vfx_textures.get("electric_shield")
		if shield_texture != null and (review_policy == null or review_policy.is_allowed("vfx_shield")):
			var spec: Dictionary = VFX_SPECS.electric_shield
			var columns := int(spec.columns)
			var rows := int(spec.rows)
			var frame := int(fmod(ambient_time * 18.0 + float(mirror.id) * 3.0, float(spec.frames)))
			var cell := Vector2(shield_texture.get_width() / columns, shield_texture.get_height() / rows)
			var source := Rect2(Vector2((frame % columns) * cell.x, floori(float(frame) / columns) * cell.y), cell)
			var mirror_size := 78.0 + minf(20.0, power * 2.0)
			draw_set_transform(center, tilt + PI * 0.5, Vector2(0.55, 1.0))
			draw_texture_rect_region(shield_texture, Rect2(-mirror_size * 0.5, -mirror_size * 0.5, mirror_size, mirror_size), source, Color(mirror_color, 0.92))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for glint in 3:
			var angle := tilt + ambient_time * (0.65 + glint * 0.18) + glint * TAU / 3.0
			var glint_pos := center + Vector2.from_angle(angle) * (28.0 + power)
			draw_circle(glint_pos, 2.0 + glint, Color("#FFFFFF"))
		if heroic:
			draw_arc(center, 42.0 + sin(ambient_time * 6.0) * 3.0, ambient_time * 2.0, ambient_time * 2.0 + PI * 1.5, 28, Color("#FFF5C7"), 3.0, true)
		if power > 1:
			draw_string(ThemeDB.fallback_font, center + Vector2(-18.0, 43.0), "x%d" % power, HORIZONTAL_ALIGNMENT_CENTER, 36, 12, Color("#FFFFFF"))

func _draw_mechanic_beams() -> void:
	for beam in mechanic_beams:
		var alpha := clampf(float(beam.life) / float(beam.max_life), 0.0, 1.0)
		match str(beam.kind):
			"portal":
				var from := Vector2(_world_x(float(beam.from)), LANE_Y - 52.0 - int(beam.get("lane", 0)) * 54.0)
				var to := Vector2(_world_x(float(beam.to)), LANE_Y)
				var power := maxi(1, int(beam.get("power", 1)))
				var color := Color.from_hsv(fmod(0.76 + float(beam.get("phase", 0)) * 0.071, 1.0), 0.78, 1.0)
				draw_line(from, to, Color(color, alpha * 0.34), 10.0 + minf(12.0, power * 1.4), true)
				draw_line(from, to, Color.WHITE.lerp(color, 0.38), 2.5 + minf(5.0, power * 0.45), true)
			"mirror":
				var start := Vector2(PLAYER_X - 46.0, LANE_Y - 24.0)
				var reflection := Vector2(_world_x(float(beam.mirror)), LANE_Y + 48.0 + int(beam.get("lane", 0)) * 48.0)
				var finish := Vector2(_world_x(float(beam.to)), LANE_Y)
				var growth := clampf(float(beam.growth), 1.0, 6.0)
				var color := Color.from_hsv(fmod(0.48 + float(beam.get("phase", 0)) * 0.083, 1.0), 0.54, 1.0)
				var phase := float(beam.get("phase", 0))
				var bend_a := -52.0 - growth * 7.0 + sin(phase * 1.7) * 18.0
				var bend_b := 58.0 + growth * 9.0 + cos(phase * 1.3) * 21.0
				var curve_a := _bezier_points(start, reflection, bend_a, 20)
				var curve_b := _bezier_points(reflection, finish, bend_b, 20)
				_draw_prismatic_curve(curve_a, color, alpha, 5.0 + growth)
				_draw_prismatic_curve(curve_b, Color.from_hsv(fmod(color.h + 0.16, 1.0), 0.68, 1.0), alpha, 4.0 + growth * 0.8)
				var travel := clampf(1.0 - alpha + 0.12, 0.0, 1.0)
				var head := _quadratic_at(start, _bezier_control(start, reflection, bend_a), reflection, travel)
				draw_circle(head, 5.0 + growth, Color(1.0, 1.0, 1.0, alpha))
				draw_circle(reflection, 16.0 + growth * 2.4 + sin(ambient_time * 32.0) * 4.0, Color(color, alpha * 0.30))
				for spark in 8:
					var direction := Vector2.from_angle(spark * TAU / 8.0 + ambient_time * 4.0 + phase)
					draw_line(reflection + direction * 8.0, reflection + direction * (20.0 + growth * 3.0), Color(1.0, 0.88, 1.0, alpha), 2.0, true)
			"return":
				var targets: Array = beam.targets
				if targets.is_empty():
					continue
				var points := PackedVector2Array([Vector2(_world_x(float(targets[0])), LANE_Y - 7.0)])
				for target_x in targets:
					points.append(Vector2(_world_x(float(target_x)), LANE_Y - 7.0 - sin(float(target_x) * 0.03) * 10.0))
				points.append(Vector2(PLAYER_X - 46.0, LANE_Y - 24.0))
				draw_polyline(points, Color(1.0, 0.46, 0.12, alpha * 0.30), 12.0, true)
				draw_polyline(points, Color(1.0, 0.92, 0.62, alpha), 3.0, true)

func _bezier_control(from: Vector2, to: Vector2, bend: float) -> Vector2:
	var direction := (to - from).normalized()
	var normal := Vector2(-direction.y, direction.x)
	return from.lerp(to, 0.5) + normal * bend

func _quadratic_at(from: Vector2, control: Vector2, to: Vector2, progress: float) -> Vector2:
	var inverse := 1.0 - progress
	return from * inverse * inverse + control * 2.0 * inverse * progress + to * progress * progress

func _bezier_points(from: Vector2, to: Vector2, bend: float, segments: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	var control := _bezier_control(from, to, bend)
	for index in range(segments + 1):
		points.append(_quadratic_at(from, control, to, float(index) / float(segments)))
	return points

func _draw_prismatic_curve(points: PackedVector2Array, color: Color, alpha: float, width: float) -> void:
	draw_polyline(points, Color(color, alpha * 0.16), width * 4.5, true)
	draw_polyline(points, Color(color, alpha * 0.58), width * 1.75, true)
	draw_polyline(points, Color(1.0, 1.0, 1.0, alpha * 0.95), maxf(1.5, width * 0.42), true)

func _draw_electric_arcs() -> void:
	for arc in electric_arcs:
		var alpha := clampf(float(arc.life) / float(arc.max_life), 0.0, 1.0)
		var from := Vector2(_world_x(float(arc.from)), LANE_Y)
		var to := Vector2(_world_x(float(arc.to)), LANE_Y)
		var layers := clampi(int(arc.get("layers", 1)), 1, 5)
		for layer in layers:
			var points := PackedVector2Array([from])
			for segment in range(1, 7):
				var ratio := float(segment) / 7.0
				var point := from.lerp(to, ratio)
				point.y += sin(float(arc.seed) * 1.73 + segment * 2.41 + ambient_time * 28.0 + layer * 2.2) * (11.0 + layer * 4.0)
				points.append(point)
			points.append(to)
			var layer_color := Color("#2BC8FF").lerp(Color("#FFF7B0"), float(layer) / maxf(1.0, layers - 1.0))
			draw_polyline(points, Color(layer_color, alpha * (0.38 + layer * 0.1)), 8.0 - layer, true)
		draw_line(from, to, Color(0.88, 0.99, 1.0, alpha * 0.34), 1.0, true)
	for shock in electric_shocks:
		var alpha := clampf(float(shock.life) / float(shock.max_life), 0.0, 1.0)
		var center := Vector2(_world_x(float(shock.x)), LANE_Y)
		var radius := 22.0 + int(shock.get("layers", 1)) * 3.0
		draw_circle(center, radius, Color(0.25, 0.9, 1.0, alpha * 0.14))
		draw_arc(center, radius + sin(ambient_time * 32.0) * 4.0, 0.0, TAU, 16, Color(0.8, 0.98, 1.0, alpha), 2.0, true)
		for spark in 6:
			var direction := Vector2.from_angle(spark * TAU / 6.0 + ambient_time * 5.0)
			draw_line(center + direction * 8.0, center + direction * (radius + 8.0), Color(0.96, 1.0, 0.72, alpha), 2.0, true)

func _draw_fire() -> void:
	for trail in projectile_trails:
		_draw_projectile_trail(trail)

func _draw_projectile_trail(trail: Dictionary) -> void:
	var origin: Vector2 = trail.from
	var target: Vector2 = trail.to
	var life_ratio := clampf(float(trail.life) / float(trail.max_life), 0.0, 1.0)
	var tier := int(trail.tier)
	var serial := int(trail.serial)
	var projectile_count := mini(5, int(trail.projectiles))
	var base_color := Color("#FFF27A") if bool(trail.critical) else Color.from_hsv(fmod(0.47 + float(serial % 7) * 0.08, 1.0), 0.72, 1.0)
	for projectile_index in projectile_count:
		var lane_offset := (projectile_index - (projectile_count - 1) * 0.5) * (7.0 + tier * 1.5)
		var points := PackedVector2Array()
		for point_index in 11:
			var progress := float(point_index) / 10.0
			var point := origin.lerp(target, progress)
			var curve := sin(progress * PI) * sin(progress * 11.0 + serial * 0.73 + projectile_index) * (9.0 + tier * 2.5)
			point.y += lane_offset * (0.35 + progress * 0.65) + curve
			points.append(point)
		var width := 3.0 + tier * 1.15
		draw_polyline(points, Color(base_color, life_ratio * 0.18), width * 4.2, true)
		draw_polyline(points, Color(base_color, life_ratio * 0.72), width * 1.6, true)
		draw_polyline(points, Color(1.0, 1.0, 1.0, life_ratio * 0.92), maxf(1.0, width * 0.42), true)
		var head_progress := clampf(1.15 - life_ratio + projectile_index * 0.035, 0.08, 0.96)
		var head_index := mini(points.size() - 2, int(head_progress * float(points.size() - 1)))
		var head := points[head_index]
		var direction := (points[head_index + 1] - head).normalized()
		var normal := Vector2(-direction.y, direction.x)
		var head_size := 11.0 + tier * 2.5
		var shard := PackedVector2Array([
			head + direction * head_size,
			head - direction * head_size * 0.9 + normal * head_size * 0.42,
			head - direction * head_size * 0.45,
			head - direction * head_size * 0.9 - normal * head_size * 0.42,
		])
		draw_colored_polygon(shard, Color(base_color, life_ratio * 0.9))
		draw_polyline(shard + PackedVector2Array([shard[0]]), Color(1.0, 1.0, 1.0, life_ratio), 1.5, true)

func _draw_projectile_spectrum() -> void:
	var alpha := clampf(spectrum_remaining / 0.72, 0.0, 1.0)
	var origin := Vector2(PLAYER_X - 44.0, LANE_Y - 24.0)
	for index in 16:
		var ratio := float(index) / 15.0
		var color := Color.from_hsv(fmod(ratio + ambient_time * 0.16, 1.0), 0.72, 1.0)
		var end := Vector2(70.0, 150.0 + ratio * 470.0)
		draw_line(origin, end, Color(color, alpha * 0.11), 16.0, true)
	draw_circle(origin, 38.0 + (1.0 - alpha) * 140.0, Color(1.0, 1.0, 1.0, alpha * 0.12))
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color.from_hsv(fmod(ambient_time * 0.12, 1.0), 0.55, 1.0, alpha * 0.045), true)

func _draw_distortion() -> void:
	if distortion_remaining <= 0.0:
		return
	var alpha := clampf(distortion_remaining / 0.55, 0.0, 1.0)
	for index in 9:
		var y := fmod(index * 83.0 + ambient_time * 260.0, 720.0)
		var offset := sin(index * 2.7 + ambient_time * 19.0) * 28.0 * alpha
		draw_line(Vector2(offset, y), Vector2(1280.0 + offset, y), Color(0.15, 1.0, 0.92, alpha * 0.12), 3.0 + index % 3, true)
		draw_line(Vector2(-offset, y + 5.0), Vector2(1280.0 - offset, y + 5.0), Color(1.0, 0.15, 0.3, alpha * 0.08), 2.0, true)

func _draw_score_bloom() -> void:
	var alpha := clampf(score_bloom_remaining / 0.52, 0.0, 1.0)
	var palette := _theme_palette()
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(1.0, 1.0, 1.0, alpha * 0.06), true)
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(palette.accent, alpha * 0.18), true)
	for line_index in 11:
		var y := line_index * 64.0 + fmod(ambient_time * 480.0, 64.0)
		draw_line(Vector2(0.0, y), Vector2(1280.0, y + 8.0), Color(1.0, 1.0, 1.0, alpha * 0.08), 3.0, true)
	var center := Vector2(640.0, 360.0)
	var ring := 88.0 + float(score_bloom_stage) * 18.0 + (1.0 - alpha) * 84.0
	draw_circle(center, ring, Color(palette.accent, alpha * 0.05))
	draw_arc(center, ring + 26.0, ambient_time * 3.6, ambient_time * 3.6 + PI * 1.6, 48, Color("#FFFFFF"), 5.0, true)

func _draw_heroic_rupture() -> void:
	if heroic_freeze_remaining <= 0.0:
		return
	var alpha := clampf(heroic_freeze_remaining, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.03, 0.04, 0.05, alpha * 0.72), true)
	for index in 8:
		var start := Vector2(index * 187.0 - 80.0, -10.0)
		var middle := Vector2(index * 151.0 + 110.0, 320.0 + sin(index * 4.1) * 120.0)
		var finish := Vector2(index * 173.0 - 15.0, 730.0)
		draw_polyline(PackedVector2Array([start, middle, finish]), Color(0.84, 1.0, 1.0, alpha * 0.72), 2.0 + index % 3, true)

func _world_x(logical_x: float) -> float:
	return lerpf(PORTAL_X + 15.0, PLAYER_X - 62.0, clampf(logical_x / 1000.0, 0.0, 1.0))

func _theme_palette() -> Dictionary:
	var stage := int(model.score_theme_stage) if model != null else 0
	match clampi(stage, 0, 4):
		1: return {"top": Color("#170D05"), "bottom": Color("#4A2810"), "lane": Color("#352319"), "accent": Color("#FF9A3D")}
		2: return {"top": Color("#150817"), "bottom": Color("#3F173A"), "lane": Color("#321B35"), "accent": Color("#FF62C7")}
		3: return {"top": Color("#190606"), "bottom": Color("#4D1510"), "lane": Color("#3C1715"), "accent": Color("#FF513D")}
		4: return {"top": Color("#1A1302"), "bottom": Color("#514008"), "lane": Color("#403716"), "accent": Color("#FFE45E")}
		_: return {"top": Color("#07121A"), "bottom": Color("#102A32"), "lane": Color("#132B31"), "accent": Color("#35F2DB")}
