extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	scene._start_defense_run()
	await create_timer(0.15).timeout
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	Input.parse_input_event(escape)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	var error := image.save_png("res://artifacts/pause-preview.png")
	if scene.active_mode == "paused" and scene.hud.is_pause_menu_visible() and error == OK:
		print("PAUSE_CAPTURE_OK")
		quit(0)
	else:
		push_error("Menu de pausa nao respondeu ao ESC")
		quit(1)
