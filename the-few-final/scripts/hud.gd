extends CanvasLayer
## The Vespera HUD. Every widget is authored in hud.tscn; this script only
## reacts to CitySimulation, feeds the authored controls, and opens the menu.

@onready var _souls_value: Label = %SoulsValue
@onready var _halls_value: Label = %HallsValue
@onready var _age_value: Label = %AgeValue
@onready var _growth_bar: ProgressBar = %GrowthBar
@onready var _growth_percent: Label = %GrowthPercent
@onready var _next_label: Label = %NextLabel
@onready var _raise_button: Button = %RaiseButton
@onready var _hint: Label = %Hint
@onready var _people_button: Button = %PeopleButton
@onready var _sparkle_button: Button = %SparkleButton
@onready var _briefcase_button: Button = %BriefcaseButton
@onready var _home_button: Button = %HomeButton
@onready var _portal_button: TextureButton = %PortalButton
@onready var _portal_menu_button: Button = %PortalMenuButton
@onready var _menu_button: Button = %MenuButton
@onready var _menu_panel: PanelContainer = %MenuPanel
@onready var _menu_dismiss: Control = %MenuDismiss
@onready var _menu_close_button: Button = %MenuCloseButton
@onready var _resume_button: Button = %ResumeButton
@onready var _modal: CityModal = %Modal
@onready var _toast: PanelContainer = %Toast
@onready var _toast_message: Label = %ToastMessage
@onready var _toast_timer: Timer = %ToastTimer
@onready var _upgrade_box: PanelContainer = %UpgradeBox
@onready var _upgrade_title: Label = %UpgradeTitle
@onready var _upgrade_body: Label = %UpgradeBody

var _sim: CitySimulation
var _toast_tween: Tween
var _upgrade_tween: Tween
var _menu_tween: Tween
var _intro_shown := false


func _ready() -> void:
	_sim = get_tree().get_first_node_in_group("city_simulation") as CitySimulation
	if _sim:
		_sim.state_changed.connect(_refresh)
		_sim.building_revealed.connect(_on_building_revealed)
		_sim.building_selected.connect(_on_building_selected)
		_sim.housing_upgraded.connect(_on_housing_upgraded)
		_sim.main_building_upgraded.connect(_on_main_building_upgraded)
		_sim.all_buildings_raised.connect(_on_all_buildings_raised)
		_refresh()
	else:
		push_warning("HUD could not find a CitySimulation node in the 'city_simulation' group.")

	_people_button.pressed.connect(_open_people)
	_sparkle_button.pressed.connect(_on_grow_pressed)
	_briefcase_button.pressed.connect(_open_ledger)
	_home_button.pressed.connect(_open_reset_confirm)
	_portal_button.pressed.connect(_open_portal)
	_portal_menu_button.pressed.connect(_open_portal)
	_raise_button.pressed.connect(_on_grow_pressed)
	_menu_button.pressed.connect(_on_menu_button_pressed)
	_menu_close_button.pressed.connect(_set_menu_open.bind(false))
	_resume_button.pressed.connect(_set_menu_open.bind(false))
	_menu_dismiss.gui_input.connect(_on_menu_dismiss_input)
	_toast_timer.timeout.connect(_on_toast_timer_timeout)

	_toast.visible = false
	_upgrade_box.visible = false
	_set_menu_open(false)
	call_deferred("_show_intro")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _menu_panel.visible:
			_set_menu_open(false)
			get_viewport().set_input_as_handled()
			return
		if _modal.is_open():
			_modal.close()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_G:
			_on_grow_pressed()
			get_viewport().set_input_as_handled()


func _on_menu_button_pressed() -> void:
	_set_menu_open(not _menu_panel.visible)


func _set_menu_open(open: bool) -> void:
	if _menu_tween and _menu_tween.is_valid():
		_menu_tween.kill()
	_menu_button.text = "CLOSE" if open else "MENU"
	if not open:
		_menu_dismiss.hide()
		_menu_panel.hide()
		return

	_menu_dismiss.show()
	_menu_panel.show()
	_menu_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_menu_tween = create_tween()
	_menu_tween.tween_property(_menu_panel, "modulate:a", 1.0, 0.16)


func _on_menu_dismiss_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			_set_menu_open(false)
			get_viewport().set_input_as_handled()


func _refresh() -> void:
	if not _sim:
		return
	_souls_value.text = str(_sim.get_population())
	_halls_value.text = "%d / %d" % [_sim.get_revealed_count(), _sim.get_total_buildings()]
	_age_value.text = _sim.get_stage_name().to_upper()
	var progress := _sim.get_progress()
	_growth_bar.value = progress * 100.0
	_growth_percent.text = "%d%%" % roundi(progress * 100.0)

	var total_buildings := _sim.get_total_buildings()
	if total_buildings == 0:
		_next_label.text = "AWAITING THE FIRST HEARTH"
		_raise_button.disabled = true
		_raise_button.text = "NO HALLS YET"
		_hint.text = "Waiting for the first hall."
		return

	var next_building = _sim.get_next_building()
	if next_building:
		_next_label.text = "NEXT · %s" % next_building.display_name.to_upper()
	else:
		_next_label.text = "THE SKYLINE IS COMPLETE"

	_raise_button.disabled = _sim.is_complete()
	_raise_button.text = "CITY COMPLETE" if _sim.is_complete() else "RAISE A HALL"
	_hint.text = "Click a building to upgrade\nMiddle mouse to pan · Wheel to zoom"


func _on_grow_pressed() -> void:
	_set_menu_open(false)
	if not _sim:
		return
	if _sim.get_total_buildings() == 0:
		_show_toast("The sky is still empty.\nThe first hall has not been placed yet.", 3.4)
		return
	if _sim.is_complete():
		_show_toast("Vespera has no more room for towers tonight.\nThe last city keeps its light.", 3.4)
		return
	_sim.grow_city()


func _on_building_revealed(building) -> void:
	_show_toast(
		"%s has risen in the %s.\n%d souls now call Vespera home."
		% [building.display_name, building.get_district_label().to_lower(), _sim.get_population()],
		3.8
	)


func _on_building_selected(building) -> void:
	_show_toast("%s\n%s" % [building.display_name, building.description], 4.2)


func _on_housing_upgraded(level: int) -> void:
	_show_upgrade_box("HOUSING UPGRADED", "Level %d · The town grows taller." % level)


func _on_main_building_upgraded(_building) -> void:
	_show_upgrade_box("BUILDING UPGRADED", "The main building grew taller.")


func _show_upgrade_box(title_text: String, body_text: String) -> void:
	_upgrade_box.visible = true
	_upgrade_title.text = title_text
	_upgrade_body.text = body_text
	if _upgrade_tween and _upgrade_tween.is_valid():
		_upgrade_tween.kill()
	_upgrade_box.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_upgrade_tween = create_tween()
	_upgrade_tween.tween_property(_upgrade_box, "modulate:a", 1.0, 0.18)


func _on_all_buildings_raised() -> void:
	_show_toast("Vespera is whole.\nThe few endure.", 4.5)


func _show_intro() -> void:
	if _intro_shown or not _sim:
		return
	_intro_shown = true
	await get_tree().create_timer(0.9).timeout
	if _sim.get_total_buildings() == 0:
		_show_toast("The sky is empty.\nThe first hall waits for its shape.", 4.6)
	elif _sim.is_complete():
		return
	elif _sim.get_revealed_count() <= _sim.starting_buildings:
		_show_toast("A single hearth burns in the dark.\nRaise the next hall when you are ready.", 4.6)


func _open_people() -> void:
	_set_menu_open(false)
	if not _sim:
		return
	var body := (
		"%d souls keep the hearths lit across %d halls.\n\n"
		+ "Vespera is %s tonight. Every lit window is someone who chose to stay."
	) % [
		_sim.get_population(),
		_sim.get_revealed_count(),
		_sim.get_stage_name().to_lower(),
	]
	_modal.open("The Few", body, "RETURN")


func _open_ledger() -> void:
	_set_menu_open(false)
	if not _sim:
		return
	var districts := _sim.get_district_totals()
	var body := (
		"%d halls stand in the foreground.\n"
		+ "%d halls hold the midground.\n"
		+ "%d lights mark the far skyline.\n\n"
		+ "%d souls. One city."
	) % [
		districts[0],
		districts[1],
		districts[2],
		_sim.get_population(),
	]
	_modal.open("The City Ledger", body, "CLOSE")


func _open_reset_confirm() -> void:
	_set_menu_open(false)
	_modal.open(
		"Let the city fade?",
		"Vespera returns to the starting town: three small hearths, a quiet skyline, and the dark waiting to be filled again.",
		"LET IT FADE",
		Callable(self, "_reset_city"),
		"STAY",
	)


func _reset_city() -> void:
	if not _sim:
		return
	_sim.reset_city()
	_upgrade_box.visible = false
	_set_menu_open(false)
	_show_toast("The first hearth burns again.\nThe rest is yours to raise.", 4.0)


func _open_portal() -> void:
	_set_menu_open(false)
	var body := (
		"A ring of old light turns beyond the rooftops.\n\n"
		+ "Nothing comes through tonight. Not yet. But the air tastes of rain and iron, and the light leans toward the city as if listening."
	)
	if _sim and _sim.is_complete():
		body = (
			"The rift burns brighter now that the skyline is whole.\n\n"
			+ "Whatever waits on the other side has noticed Vespera. The next chapter begins beyond the ring."
		)
	_modal.open("The Rift", body, "KEEP WATCH")


func _show_toast(message: String, duration: float = 3.6) -> void:
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_message.text = message
	_toast.visible = true
	_toast.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.18)
	_toast_timer.start(duration)


func _on_toast_timer_timeout() -> void:
	if not _toast.visible:
		return
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.28)
	_toast_tween.tween_callback(_toast.hide)
