extends SceneTree

const UpgradeCatalog = preload("res://scripts/upgrade_catalog.gd")
const RunModel = preload("res://scripts/run_model.gd")
const WorldView = preload("res://scripts/world_view.gd")

const OUTPUTS := [
	"res://assets/art/scenarios/corridor_neon.png",
	"res://assets/art/scenarios/corridor_forge.png",
	"res://assets/art/scenarios/corridor_magenta.png",
	"res://assets/art/scenarios/corridor_ruby.png",
	"res://assets/art/scenarios/corridor_solar.png",
]

func _initialize() -> void:
	call_deferred("_generate")

func _generate() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/art/scenarios"))
	var catalog = UpgradeCatalog.new()
	if catalog.load_from_file() != OK:
		push_error("Nao foi possivel carregar o catalogo para gerar os cenarios.")
		quit(1)
		return
	var model = RunModel.new(catalog, 31415)
	model.state = "combat"
	var world = WorldView.new()
	root.add_child(world)
	world.set_model(model)
	for _frame in 4:
		await process_frame
	for stage in OUTPUTS.size():
		model.score_theme_stage = stage
		world.queue_redraw()
		for _frame in 3:
			await process_frame
		var image := root.get_texture().get_image()
		var error := image.save_png(OUTPUTS[stage])
		if error != OK:
			push_error("Falha ao salvar %s: %s" % [OUTPUTS[stage], error_string(error)])
			quit(1)
			return
		print("SCENARIO_PREVIEW_OK %s" % OUTPUTS[stage])
	quit(0)
