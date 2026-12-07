extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1920, 1080)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for index in 24:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tools/_hud_default.png"))

	var hud = main.get_node_or_null("HUD")
	if hud:
		hud.call("_set_menu_open", true)
		for index in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tools/_hud_menu.png"))
		hud.call("_set_menu_open", false)
		hud.call("_show_upgrade_box", "HOUSING UPGRADED", "Level 2 · New magenta housing rises behind the old hall.")
		for index in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tools/_hud_upgrade.png"))
	quit()
