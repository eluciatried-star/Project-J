extends SceneTree
## Headless check for the temporary tactical battle scene.
## Run:
##   godot --headless --path . --script res://tools/battle_smoke_test.gd

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/battle.tscn")
	if packed == null:
		push_error("Could not load res://scenes/battle.tscn")
		quit(1)
		return

	var failures: Array[String] = []
	var battle := packed.instantiate()
	root.add_child(battle)
	for index in 3:
		await process_frame

	var units := battle.get_node_or_null("Units")
	if units == null:
		failures.append("Battle scene is missing its Units node")
	else:
		var expected_positions := {
			"AllyVanguard": Vector2(205, 505),
			"AllyBruiser": Vector2(360, 735),
			"AllyRanger": Vector2(565, 625),
			"EnemyStalker": Vector2(1355, 625),
			"EnemyGrove": Vector2(1715, 505),
			"EnemyScrapper": Vector2(1560, 735),
		}
		var allies := 0
		var enemies := 0
		for unit in units.get_children():
			if not unit.has_method("_refresh"):
				failures.append("%s is not a BattleUnit" % unit.name)
				continue
			if int(unit.get("team")) == 0:
				allies += 1
			else:
				enemies += 1
			if expected_positions.has(str(unit.name)):
				var expected: Vector2 = expected_positions[str(unit.name)]
				if (unit as Node2D).position != expected:
					failures.append("%s is not at its reference position" % unit.name)
			else:
				failures.append("Unexpected unit %s in the battle scene" % unit.name)
			var sprite := unit.get_node_or_null("Sprite") as AnimatedSprite2D
			if sprite == null or sprite.sprite_frames == null:
				failures.append("%s has no generated idle animation" % unit.name)
			elif not sprite.is_playing() or sprite.sprite_frames.get_frame_count("idle") < 2:
				failures.append("%s is not playing its idle animation" % unit.name)
		if units.get_child_count() != 6:
			failures.append("Expected 6 units, found %d" % units.get_child_count())
		if allies != 3 or enemies != 3:
			failures.append("Expected 3 allies and 3 enemies, found %d / %d" % [allies, enemies])

	if failures.is_empty():
		print("BATTLE SMOKE PASS: 6 units, 3 allies, 3 enemies, idle animations")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
