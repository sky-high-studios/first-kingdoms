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
	print("first-kingdoms smoke ok: units=%d buildings=%d resources=%d" % [main.units.size(), main.buildings.size(), main.resource_nodes.size()])
	quit()
