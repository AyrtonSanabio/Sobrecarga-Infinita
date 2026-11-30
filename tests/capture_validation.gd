extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var instance = scene.instantiate()
	root.add_child(instance)
	for _frame in 5:
		await process_frame
	instance._open_validation_gallery()
	instance.validation_gallery.category_filter.select(4)
	instance.validation_gallery._refresh_list()
	instance.validation_gallery.item_list.select(0)
	instance.validation_gallery._select_visible_entry(0)
	instance.validation_gallery._preview_selected()
	for _frame in 4:
		await process_frame
	var image := root.get_texture().get_image()
	var error := image.save_png("res://artifacts/validation-preview.png")
	if error == OK:
		print("VALIDATION_CAPTURE_OK")
		quit(0)
	else:
		push_error("VALIDATION_CAPTURE_FAILURE: %s" % error_string(error))
		quit(1)
