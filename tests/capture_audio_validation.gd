extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var instance = load("res://main.tscn").instantiate()
	root.add_child(instance)
	for _frame in 5:
		await process_frame
	instance._open_validation_gallery()
	instance.validation_gallery.category_filter.select(1)
	instance.validation_gallery._refresh_list()
	instance.validation_gallery.item_list.select(0)
	instance.validation_gallery._select_visible_entry(0)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png("res://artifacts/audio-validation-preview.png")
	var audio_count: int = instance.validation_gallery.visible_entries.size()
	if error == OK and audio_count == 12:
		print("AUDIO_VALIDATION_CAPTURE_OK entries=", audio_count)
		quit(0)
	else:
		push_error("Falha na validacao de audio: entries=%d error=%s" % [audio_count, error_string(error)])
		quit(1)
