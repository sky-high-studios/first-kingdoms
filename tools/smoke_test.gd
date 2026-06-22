extends SceneTree

func _init() -> void:
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	assert(main.units.size() >= 8)
	assert(main.buildings.size() >= 4)
	assert(main.resource_nodes.size() >= 20)
	assert(main.resources.player.wood >= 0)
	var starting_cap: int = main._population_cap("player")
	var house_id: int = main._add_building("player", "house", Vector2(610, 820), false)
	assert(house_id != -1)
	var house: Dictionary = main._building_by_id(house_id)
	assert(not bool(house.get("complete", true)))
	assert(main._population_cap("player") == starting_cap)
	main._complete_building(house)
	assert(bool(house.get("complete", false)))
	assert(main._population_cap("player") == starting_cap + 5)
	print("first-kingdoms smoke ok: units=%d buildings=%d resources=%d" % [main.units.size(), main.buildings.size(), main.resource_nodes.size()])
	quit()
