extends SceneTree
## Headless smoke test for the city hub scaffold.
## Run:
##   godot --headless --path . --script res://tools/smoke_test.gd

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		push_error("Could not load res://scenes/main.tscn")
		quit(1)
		return

	var main := packed.instantiate()
	root.add_child(main)
	for index in 3:
		await process_frame

	var sim := main.get_node_or_null("Simulation") as CitySimulation
	if sim == null:
		push_error("Simulation node is missing or not a CitySimulation")
		quit(1)
		return
	if main.get_node_or_null("HUD") == null:
		push_error("HUD is missing from main.tscn")
		quit(1)
		return
	if main.get_node_or_null("City/ForegroundCity") == null:
		push_error("City layers are missing")
		quit(1)
		return

	var failures: Array[String] = []
	var total := sim.get_total_buildings()
	var expected_revealed := 0 if total == 0 else mini(sim.starting_buildings, total)

	# HUD layout contract: resources top-left, custom emblem top-centre, and a
	# dismissible menu top-right. These are real controls, not decorative labels.
	var hud := main.get_node_or_null("HUD")
	if hud == null:
		failures.append("HUD instance is missing")
	else:
		var menu_button := hud.get_node_or_null("Root/MenuButton") as Button
		var menu_panel := hud.get_node_or_null("Root/MenuPanel") as PanelContainer
		var menu_dismiss := hud.get_node_or_null("Root/MenuDismiss") as Control
		var menu_close := hud.get_node_or_null("Root/MenuPanel/Content/Header/MenuCloseButton") as Button
		if menu_button == null or menu_panel == null or menu_dismiss == null:
			failures.append("The top-right menu controls are missing")
		else:
			if menu_panel.visible:
				failures.append("The city menu should start closed")
			menu_button.pressed.emit()
			if not menu_panel.visible or not menu_dismiss.visible:
				failures.append("The menu button did not open the city menu")
			if menu_close:
				menu_close.pressed.emit()
				if menu_panel.visible:
					failures.append("The menu close button did not close the city menu")
			menu_button.pressed.emit()
			var dismiss_event := InputEventMouseButton.new()
			dismiss_event.button_index = MOUSE_BUTTON_LEFT
			dismiss_event.pressed = true
			menu_dismiss.gui_input.emit(dismiss_event)
			if menu_panel.visible:
				failures.append("Clicking outside did not dismiss the city menu")

		var emblem := hud.get_node_or_null("Root/EmblemPanel/Emblem")
		if emblem == null:
			failures.append("The customizable city emblem is missing")
		else:
			var monogram := emblem.get_node_or_null("Monogram") as Label
			var emblem_sprite := emblem.get_node_or_null("EmblemTexture") as TextureRect
			emblem.monogram = "F"
			if monogram == null or monogram.text != "F":
				failures.append("The emblem monogram is not customizable")
			var test_texture: Texture2D = load("res://assets/derived/icons/sparkle.png")
			emblem.emblem_texture = test_texture
			if emblem_sprite == null or not emblem_sprite.visible or monogram.visible:
				failures.append("Assigning an emblem texture did not replace the monogram")
			emblem.emblem_texture = null
			emblem.monogram = "V"
		var souls_label := hud.find_child("SoulsValue", true, false) as Label
		var halls_label := hud.find_child("HallsValue", true, false) as Label
		if souls_label == null or halls_label == null:
			failures.append("The top-left resource counters are missing")
		elif souls_label.text != str(sim.get_population()) or halls_label.text != "%d / %d" % [sim.get_revealed_count(), sim.get_total_buildings()]:
			failures.append("The top-left resource counters are not bound to simulation state")

	if sim.get_revealed_count() != expected_revealed:
		failures.append("Expected %d visible halls, found %d" % [expected_revealed, sim.get_revealed_count()])
	if sim.get_population() < 0:
		failures.append("Population should never be negative")

	# Invariant: the middle/main hub is the largest building in the town.
	var hub = null
	var housing = null
	var main_building = null
	var backgrounds: Array = []
	var locked_mains: Array = []
	var initial_housing_size := Vector2.ZERO
	var initial_hub_size := Vector2.ZERO
	var initial_main_size := Vector2.ZERO
	var initial_background_sizes: Dictionary = {}
	for node in main.get_tree().get_nodes_in_group("city_buildings"):
		var role: int = int(node.get("building_role"))
		if role == 0:
			hub = node
			initial_hub_size = hub.building_size
		elif role == 1:
			main_building = node
			initial_main_size = main_building.building_size
		elif role == 2:
			housing = node
		elif role == 3:
			backgrounds.append(node)
		elif role == 4:
			locked_mains.append(node)

	for background in backgrounds:
		initial_background_sizes[background] = background.building_size

	for node in locked_mains:
		if node.visible:
			failures.append("%s should start hidden as a locked main" % node.name)

	# Every click area must own its own correctly sized rectangle. A shared
	# shape resource here silently makes buildings unclickable.
	for node in main.get_tree().get_nodes_in_group("city_buildings"):
		var collider := node.get_node_or_null("ClickArea/CollisionShape2D") as CollisionShape2D
		if collider and collider.shape is RectangleShape2D:
			var rect := collider.shape as RectangleShape2D
			if not rect.size.is_equal_approx(node.building_size):
				failures.append("%s has a mismatched click area" % node.name)

	if hub == null and total > 0:
		failures.append("No MAIN_HUB building is assigned")
	if housing == null and total > 0:
		failures.append("No HOUSING building is assigned")
	elif housing != null:
		initial_housing_size = housing.building_size
		var initial_background_visible := 0
		for background in backgrounds:
			if background.visible:
				initial_background_visible += 1
		if initial_background_visible != 0:
			failures.append("Housing backgrounds should be hidden before an upgrade")
		var seeded_shaped := false
		for background in backgrounds:
			if background.silhouette_texture != null:
				seeded_shaped = true
				break
		if not seeded_shaped:
			failures.append("The seed housing backgrounds have no shaped variety sample")

		# Emitting the same signal the building's click area emits tests the
		# actual click -> upgrade path, not just the public simulation method.
		housing.building_clicked.emit(housing)
		if housing.building_size.y <= initial_housing_size.y:
			failures.append("Housing did not become taller on click")
		if sim.get_housing_level() != 1:
			failures.append("Housing click did not advance the housing level")
		if not sim.upgrade_housing():
			failures.append("upgrade_housing() failed")
		if backgrounds.size() > 0:
			var any_background_visible := false
			for background in backgrounds:
				if background.visible:
					any_background_visible = true
					break
			if not any_background_visible:
				failures.append("Housing upgrade did not reveal a background building")

		# Record one visible background so we can prove existing pinks grow on
		# later housing upgrades, not only new ones.
		await create_timer(0.7).timeout
		var first_background = null
		var first_background_height := 0.0
		for background in backgrounds:
			if background.visible:
				first_background = background
				first_background_height = background.building_size.y
				break

		# Spam upgrades to verify the housing never overtakes the hub and that
		# background creation is no longer capped.
		for index in 8:
			sim.upgrade_housing()
		await create_timer(0.8).timeout
		if first_background == null:
			failures.append("Housing upgrade did not leave a visible background")
		elif first_background.building_size.y <= first_background_height:
			failures.append("An existing housing background did not grow on later upgrades")
		if hub != null and housing.building_size.y > hub.building_size.y:
			failures.append("Housing grew larger than the MAIN_HUB")
		var background_total := 0
		var generated_shaped := 0
		var generated_widths: Array[float] = []
		for node in main.get_tree().get_nodes_in_group("city_buildings"):
			if int(node.get("building_role")) != 3:
				continue
			background_total += 1
			if str(node.name).begins_with("HousingSpawn"):
				generated_widths.append(node.building_size.x)
				if node.silhouette_texture != null:
					generated_shaped += 1
		if background_total <= backgrounds.size():
			failures.append("Housing background spawn cap is still present")
		if generated_shaped == 0:
			failures.append("Generated housing backgrounds never use the shaped variety")
		if generated_widths.size() >= 2:
			var narrowest: float = generated_widths[0]
			var widest: float = generated_widths[0]
			for width in generated_widths:
				narrowest = minf(narrowest, width)
				widest = maxf(widest, width)
			if widest - narrowest < 6.0:
				failures.append("Generated housing backgrounds have no width variety")
		if hub != null:
			var nearest_background = null
			var farthest_background = null
			var nearest_distance := INF
			var farthest_distance := -INF
			var hub_size: Vector2 = hub.building_size
			for node in main.get_tree().get_nodes_in_group("city_buildings"):
				if int(node.get("building_role")) == 3 and node.visible:
					var distance: float = absf(node.position.x - hub.position.x)
					if distance < nearest_distance:
						nearest_distance = distance
						nearest_background = node
					if distance > farthest_distance:
						farthest_distance = distance
						farthest_background = node
				if node == hub:
					continue
				var node_size: Vector2 = node.building_size
				if node_size.x > hub_size.x or node_size.y > hub_size.y:
					failures.append("%s is bigger than the MAIN_HUB" % node.name)
			if nearest_background and farthest_background and nearest_background != farthest_background:
				if nearest_background.building_size.y <= farthest_background.building_size.y:
					failures.append("Housing backgrounds do not form a taller-centre bell curve")

	# Main buildings must also upgrade on click, and the hub must spawn a new
	# main building when clicked.
	if hub != null:
		var before_hub = hub.building_size.y
		var visible_mains_before := 0
		for node in main.get_tree().get_nodes_in_group("city_buildings"):
			if int(node.get("building_role")) == 1 and node.visible:
				visible_mains_before += 1
		hub.building_clicked.emit(hub)
		if hub.building_size.y <= before_hub:
			failures.append("Main hub did not become taller on click")
		var visible_mains_after := 0
		for node in main.get_tree().get_nodes_in_group("city_buildings"):
			if int(node.get("building_role")) == 1 and node.visible:
				visible_mains_after += 1
		if visible_mains_after <= visible_mains_before:
			failures.append("Main hub did not make a new main building")

		# Keep upgrading the hub to prove the main-building seed cap is gone.
		for index in 5:
			hub.building_clicked.emit(hub)
		var spawned_mains := 0
		for node in main.get_tree().get_nodes_in_group("city_buildings"):
			if int(node.get("building_role")) == 1 and node.visible:
				spawned_mains += 1
		if spawned_mains <= visible_mains_after:
			failures.append("Main building spawn cap is still present")
	if main_building != null:
		var before_main = main_building.building_size.y
		main_building.building_clicked.emit(main_building)
		if main_building.building_size.y <= before_main:
			failures.append("Main building did not become taller on click")

	if total == 0:
		if sim.grow_city() != null:
			failures.append("grow_city() should return null when no halls exist")
		if not sim.is_complete():
			failures.append("An empty scaffold should not report unfinished growth")
	else:
		var guard := 0
		while not sim.is_complete() and guard < 128:
			var before := sim.get_revealed_count()
			var building = sim.grow_city()
			if building == null:
				failures.append("grow_city() returned null at stage %d" % before)
				break
			if sim.get_revealed_count() != before + 1:
				failures.append("grow_city() did not advance exactly one hall")
				break
			guard += 1
			await process_frame
		if not sim.is_complete():
			failures.append("City did not reach the complete state")

	sim.reset_city()
	await process_frame
	await process_frame
	if sim.get_revealed_count() != expected_revealed:
		failures.append("reset_city() did not return to the starting state")
	if housing != null:
		if housing.building_size != initial_housing_size:
			failures.append("reset_city() did not restore the housing size")
		for background in backgrounds:
			if background.visible:
				failures.append("reset_city() left a housing background visible")
			if initial_background_sizes.has(background) and background.building_size != initial_background_sizes[background]:
				failures.append("reset_city() did not restore a seed background size")
	if hub != null and hub.building_size != initial_hub_size:
		failures.append("reset_city() did not restore the main hub size")
	if main_building != null and main_building.building_size != initial_main_size:
		failures.append("reset_city() did not restore the main building size")
	var backgrounds_after_reset := 0
	var locked_mains_after_reset := 0
	for node in main.get_tree().get_nodes_in_group("city_buildings"):
		var role: int = int(node.get("building_role"))
		if role == 4 and node.visible:
			failures.append("reset_city() left an unlocked main building visible")
		elif role == 3:
			backgrounds_after_reset += 1
		elif role == 4:
			locked_mains_after_reset += 1
	if backgrounds_after_reset != backgrounds.size():
		failures.append("reset_city() did not free generated housing backgrounds")
	if locked_mains_after_reset != locked_mains.size():
		failures.append("reset_city() did not restore the locked main pool")

	if failures.is_empty():
		if total == 0:
			print("SMOKE PASS: empty sky, HUD ready, simulation safe")
		else:
			print("SMOKE PASS: %d halls, growth, completion, population, reset" % total)
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
