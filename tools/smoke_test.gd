extends SceneTree

func _init() -> void:
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	assert(main.units.size() >= 8)
	assert(main.buildings.size() >= 4)
	assert(main.resource_nodes.size() >= 20)
	assert(main.resources.player.wood >= 0)
	assert(main.visible_cells.size() > 0)
	assert(main.explored_cells.size() >= main.visible_cells.size())
	var starting_cap: int = main._population_cap("player")
	var house_id: int = main._add_building("player", "house", Vector2(610, 820), false)
	assert(house_id != -1)
	var house: Dictionary = main._building_by_id(house_id)
	assert(not bool(house.get("complete", true)))
	assert(main._population_cap("player") == starting_cap)
	main._complete_building(house)
	assert(bool(house.get("complete", false)))
	assert(main._population_cap("player") == starting_cap + 5)
	assert(not main._can_build_in_current_age("archery_range"))
	main.current_age = "village"
	assert(main._can_build_in_current_age("archery_range"))
	assert(main._can_build_in_current_age("stable"))
	var tc: Dictionary = main._first_building("player", "town_center")
	var rally := Vector2(700, 900)
	main._set_building_rally(int(tc.id), rally)
	assert(tc.rally_pos == rally)
	var sheep: Dictionary = {}
	for node in main.resource_nodes:
		if node.type == "food" and str(node.get("source", "")) == "sheep":
			sheep = node
			break
	assert(not sheep.is_empty())
	main._set_building_rally(int(tc.id), sheep.pos)
	assert(str(tc.rally_kind) == "resource")
	assert(int(tc.rally_id) == int(sheep.id))
	main.selected_building = int(tc.id)
	var units_before_queue: int = main.units.size()
	main._train_from_selected("villager")
	main._train_from_selected("villager")
	assert(main._training_queue_for_building(int(tc.id)).size() == 2)
	main._update_training(2.6)
	assert(main.units.size() == units_before_queue + 1)
	assert(main._training_queue_for_building(int(tc.id)).size() == 1)
	var food_before_cancel: int = int(main.resources.player.food)
	main._cancel_training_from_selected()
	assert(main._training_queue_for_building(int(tc.id)).is_empty())
	assert(int(main.resources.player.food) > food_before_cancel)
	main.selected_units.clear()
	for unit in main.units:
		if unit.owner == "player":
			main.selected_units.append(int(unit.id))
			break
	main._issue_attack_move(Vector2(900, 900))
	var ordered: Dictionary = main._unit_by_id(int(main.selected_units[0]))
	assert(str(ordered.task) == "attack_move")
	var wood_before: int = int(main.resources.player.wood)
	var cancel_id: int = main._add_building("player", "house", Vector2(690, 820), false)
	main.selected_building = cancel_id
	main._cancel_selected_foundation()
	assert(main._building_by_id(cancel_id).is_empty())
	assert(int(main.resources.player.wood) > wood_before - 35)
	print("first-kingdoms smoke ok: units=%d buildings=%d resources=%d" % [main.units.size(), main.buildings.size(), main.resource_nodes.size()])
	quit()
