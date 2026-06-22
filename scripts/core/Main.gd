extends Node2D

const RESOURCE_TYPES := ["wood", "food", "stone", "gold"]
const MAP_SIZE := Vector2(2600, 1700)
const SELECT_COLOR := Color(1.0, 0.92, 0.35, 1.0)
const PLAYER := "player"
const ENEMY := "enemy"
const FOG_CELL := 80
const MINIMAP_SIZE := Vector2(210, 104)

var units: Array[Dictionary] = []
var buildings: Array[Dictionary] = []
var resource_nodes: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var command_markers: Array[Dictionary] = []
var explored_cells: Dictionary = {}
var visible_cells: Dictionary = {}
var selected_units: Array[int] = []
var selected_building := -1
var hovered_world := Vector2.ZERO
var resources := {
	PLAYER: {"wood": 220, "food": 180, "stone": 120, "gold": 80},
	ENEMY: {"wood": 500, "food": 500, "stone": 250, "gold": 160}
}
var camera_pos := Vector2(560, 690)
var zoom := 1.0
var drag_start := Vector2.ZERO
var drag_current := Vector2.ZERO
var dragging := false
var next_id := 1
var build_mode := ""
var command_mode := ""
var notice := "Opening: gather sheep or berries, build houses, scout, then add camps."
var game_over := false
var enemy_timer := 0.0
var match_time := 0.0
var current_age := "camp"
var age_up_timer := -1.0
var steward_timer := 2.0
var steward_hint := "Steward: open with sheep or berries, keep villagers working, and scout the map."
var last_enemy_tactic := "opening"
var post_match_recap := ""
var train_queue: Array[Dictionary] = []
var font := ThemeDB.fallback_font
var stats := {
	"houses_built": 0,
	"farms_built": 0,
	"barracks_built": 0,
	"buildings_completed": 0,
	"repairs_done": 0,
	"villagers_trained": 0,
	"spearmen_trained": 0,
	"first_barracks_time": -1.0,
	"population_block_events": 0,
	"failed_placements": 0,
	"enemy_raids": 0,
	"rally_orders": 0,
	"double_click_selects": 0,
	"attack_move_orders": 0,
	"build_cancels": 0,
	"resources_returned": {"wood": 0, "food": 0, "stone": 0, "gold": 0}
}

var unit_defs := {}
var building_defs := {}

func _ready() -> void:
	set_process(true)
	_load_data()
	_seed_map()
	_update_visibility()


func _process(delta: float) -> void:
	match_time += delta
	_update_camera(delta)
	_update_units(delta)
	_update_training(delta)
	_update_age_up(delta)
	_update_enemy_ai(delta)
	_update_steward(delta)
	_update_visibility()
	_update_command_markers(delta)
	_check_game_over()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_handle_key(event)
	if event.is_action_pressed("build_house"):
		_start_build_mode("house")
	if event.is_action_pressed("build_barracks"):
		_start_build_mode("barracks")
	if event.is_action_pressed("train_spearman"):
		_train_default_from_selected()
	if event.is_action_pressed("capture_screenshot"):
		get_viewport().get_texture().get_image().save_png("res://captures/first-kingdoms-slice.png")
		notice = "Captured first-kingdoms-slice.png"
	if event is InputEventMouseButton:
		_handle_mouse_button(event)
	if event is InputEventMouseMotion:
		hovered_world = _screen_to_world(event.position)
		drag_current = _screen_to_world(event.position)


func _handle_key(event: InputEventKey) -> void:
	match event.keycode:
		KEY_V:
			_train_from_selected("villager")
		KEY_L:
			_start_build_mode("lumber_camp")
		KEY_M:
			_start_build_mode("mining_camp")
		KEY_F:
			_start_build_mode("mill")
		KEY_R:
			_start_build_mode("farm")
		KEY_C:
			_start_build_mode("archery_range")
		KEY_Y:
			_start_build_mode("stable")
		KEY_N:
			_start_build_mode("market")
		KEY_E:
			_start_attack_move_mode()
		KEY_G:
			_start_age_up()
		KEY_I:
			_select_idle_villager()
		KEY_DELETE, KEY_BACKSPACE:
			_cancel_selected_foundation()
		KEY_X:
			_cancel_training_from_selected()


func _draw() -> void:
	_draw_world()
	_draw_resources()
	_draw_buildings()
	_draw_units()
	_draw_selection_box()
	_draw_fog()
	_draw_hud()


func _load_data() -> void:
	unit_defs = _load_json("res://data/units.json")
	building_defs = _load_json("res://data/buildings.json")


func _load_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		return {}
	var parsed = JSON.parse_string(text)
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _seed_map() -> void:
	_add_building(PLAYER, "town_center", Vector2(420, 840), true)
	_add_building(ENEMY, "town_center", Vector2(2030, 830), true)
	_add_building(ENEMY, "barracks", Vector2(1900, 720), true)
	_add_building(ENEMY, "house", Vector2(2125, 735), true)
	for offset in [Vector2(-42, -24), Vector2(18, -42), Vector2(-12, 36)]:
		_add_unit(PLAYER, "villager", Vector2(420, 840) + offset)
	_add_unit(PLAYER, "scout", Vector2(520, 760))
	for offset in [Vector2(-64, -30), Vector2(12, -42), Vector2(58, 24)]:
		_add_unit(ENEMY, "villager", Vector2(2030, 830) + offset)
	for offset in [Vector2(-95, 80), Vector2(-58, 112)]:
		_add_unit(ENEMY, "spearman", Vector2(2030, 830) + offset)
	_seed_food_animals(Vector2(500, 900), "sheep", 4)
	_seed_food_animals(Vector2(340, 990), "berries", 6)
	_seed_resource_cluster("wood", Vector2(210, 520), 12)
	_seed_resource_cluster("wood", Vector2(650, 555), 10)
	_seed_resource_cluster("stone", Vector2(765, 930), 6)
	_seed_resource_cluster("gold", Vector2(850, 710), 5)
	_seed_food_animals(Vector2(2120, 960), "sheep", 4)
	_seed_food_animals(Vector2(2200, 1080), "berries", 5)
	_seed_resource_cluster("wood", Vector2(1850, 1050), 12)
	_seed_resource_cluster("stone", Vector2(1810, 620), 5)
	_seed_resource_cluster("gold", Vector2(2200, 600), 5)


func _seed_resource_cluster(kind: String, center: Vector2, count: int) -> void:
	for i in range(count):
		var angle := TAU * float(i) / float(count)
		var radius := 34.0 + float((i * 19) % 62)
		resource_nodes.append({
			"id": _next_id(),
			"type": kind,
			"pos": center + Vector2(cos(angle), sin(angle)) * radius,
			"amount": 120 if kind == "wood" else 180,
			"radius": 18 if kind == "wood" else 15
		})


func _seed_food_animals(center: Vector2, source: String, count: int) -> void:
	for i in range(count):
		var angle := TAU * float(i) / float(count)
		var radius := 26.0 + float((i * 13) % 35)
		resource_nodes.append({
			"id": _next_id(),
			"type": "food",
			"source": source,
			"pos": center + Vector2(cos(angle), sin(angle)) * radius,
			"amount": 90 if source == "sheep" else 125,
			"radius": 13 if source == "sheep" else 15
		})


func _add_unit(owner: String, unit_type: String, pos: Vector2) -> int:
	var def: Dictionary = unit_defs.get(unit_type, {})
	var id := _next_id()
	units.append({
		"id": id,
		"owner": owner,
		"type": unit_type,
		"pos": pos,
		"target": pos,
		"hp": int(def.get("hp", 50)),
		"max_hp": int(def.get("hp", 50)),
		"carry_type": "",
		"carry_amount": 0,
		"task": "idle",
		"resource_id": -1,
		"build_id": -1,
		"attack_id": -1,
		"attack_kind": "",
		"attack_move_target": Vector2.INF,
		"cooldown": 0.0
	})
	return id


func _add_building(owner: String, building_type: String, pos: Vector2, free := false) -> int:
	var def: Dictionary = building_defs.get(building_type, {})
	if not free and not _spend(owner, def.get("cost", {})):
		notice = "Need resources for %s." % _display_building(building_type)
		return -1
	var id := _next_id()
	var hp := int(def.get("hp", 200))
	if owner == PLAYER:
		hp = int(float(hp) * 1.12)
	var build_time := float(def.get("build_time", 8.0))
	var complete := free
	var starting_hp := hp if complete else maxi(1, int(float(hp) * 0.22))
	buildings.append({
		"id": id,
		"owner": owner,
		"type": building_type,
		"pos": pos,
		"hp": starting_hp,
		"max_hp": hp,
		"complete": complete,
		"build_progress": build_time if complete else 0.0,
		"build_time": build_time,
		"rally_pos": pos + Vector2(86, 54),
		"rally_kind": "point",
		"rally_id": -1
	})
	if bool(def.get("food_source", false)) and complete:
		_add_farm_food_source(id)
	if owner == PLAYER and not free:
		if building_type == "house":
			stats.houses_built += 1
		if building_type == "farm":
			stats.farms_built += 1
		if building_type == "barracks":
			stats.barracks_built += 1
			if float(stats.first_barracks_time) < 0:
				stats.first_barracks_time = match_time
	return id


func _complete_building(building: Dictionary) -> void:
	if bool(building.get("complete", true)):
		return
	building.complete = true
	building.build_progress = float(building.get("build_time", 8.0))
	building.hp = int(building.max_hp)
	if bool(building_defs.get(building.type, {}).get("food_source", false)):
		_add_farm_food_source(int(building.id))
	if building.owner == PLAYER:
		stats.buildings_completed = int(stats.buildings_completed) + 1
		notice = "%s complete." % _display_building(building.type)


func _add_farm_food_source(building_id: int) -> void:
	var building := _building_by_id(building_id)
	if building.is_empty():
		return
	for node in resource_nodes:
		if str(node.get("source", "")) == "farm" and int(node.get("building_id", -1)) == building_id:
			return
	var def: Dictionary = building_defs.get(building.type, {})
	resource_nodes.append({
		"id": _next_id(),
		"type": "food",
		"source": "farm",
		"building_id": building_id,
		"owner": building.owner,
		"pos": building.pos + Vector2(0, 8),
		"amount": int(def.get("food_amount", 300)),
		"radius": 18
	})


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	var world := _screen_to_world(event.position)
	if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
		zoom = clamp(zoom * 1.08, 0.65, 1.8)
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
		zoom = clamp(zoom / 1.08, 0.65, 1.8)
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _minimap_rect().has_point(event.position):
				camera_pos = _minimap_to_world(event.position)
				notice = "Camera moved on minimap."
				return
			if build_mode != "":
				_place_building(build_mode, world)
				return
			if command_mode == "attack_move":
				_issue_attack_move(world)
				return
			if event.double_click and _select_same_type_at(world):
				return
			dragging = true
			drag_start = world
			drag_current = world
		else:
			if dragging:
				dragging = false
				_finish_selection(world)
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if build_mode != "":
			build_mode = ""
			notice = "Build cancelled."
		elif command_mode != "":
			command_mode = ""
			notice = "Command cancelled."
		else:
			_issue_right_click(world)


func _finish_selection(world: Vector2) -> void:
	var additive := Input.is_key_pressed(KEY_SHIFT)
	if not additive:
		selected_units.clear()
		selected_building = -1
	if drag_start.distance_to(world) > 8.0:
		var rect := Rect2(drag_start, world - drag_start).abs()
		for unit in units:
			if unit.owner == PLAYER and rect.has_point(unit.pos):
				if additive and selected_units.has(int(unit.id)):
					selected_units.erase(int(unit.id))
				else:
					selected_units.append(int(unit.id))
		notice = "%d unit(s) selected." % selected_units.size()
		return
	var unit_id := _unit_at(world, PLAYER)
	if unit_id != -1:
		if additive and selected_units.has(unit_id):
			selected_units.erase(unit_id)
			notice = "Unit removed from selection."
			return
		if not selected_units.has(unit_id):
			selected_units.append(unit_id)
		notice = "%s selected." % _display_unit(_unit_by_id(unit_id).type)
		return
	var building_id := _building_at(world, PLAYER)
	if building_id != -1 and not additive:
		selected_building = building_id
		notice = "%s selected. Press T if it can train." % _display_building(_building_by_id(selected_building).type)
	else:
		notice = "Nothing selected."


func _issue_right_click(world: Vector2) -> void:
	if selected_units.is_empty():
		if selected_building != -1:
			_set_building_rally(selected_building, world)
			_add_command_marker(world, "rally")
		return
	var enemy_unit := _unit_at(world, ENEMY)
	var enemy_building := _building_at(world, ENEMY)
	var own_building := _building_at(world, PLAYER)
	var resource_id := _resource_at(world)
	var ordered_units := selected_units.duplicate()
	var command_index := 0
	for id in selected_units:
		var unit := _unit_by_id(id)
		if unit.is_empty():
			continue
		if enemy_unit != -1:
			_set_unit_attack(unit, "unit", enemy_unit)
		elif enemy_building != -1:
			_set_unit_attack(unit, "building", enemy_building)
		elif own_building != -1 and unit.type == "villager":
			_set_unit_construct(unit, own_building)
		elif resource_id != -1 and unit.type == "villager":
			unit.task = "gather"
			unit.resource_id = resource_id
			unit.build_id = -1
			unit.target = _resource_by_id(resource_id).pos
			unit.attack_id = -1
		else:
			unit.task = "move"
			unit.target = _formation_pos(world, command_index, ordered_units.size())
			unit.build_id = -1
			unit.attack_id = -1
			command_index += 1
	if enemy_unit != -1 or enemy_building != -1:
		_add_command_marker(world, "attack")
		notice = "Attack command."
	elif resource_id != -1:
		_add_command_marker(world, "gather")
		notice = "Gather command."
	elif own_building != -1:
		_add_command_marker(world, "build")
		notice = "Build or repair command."
	else:
		_add_command_marker(world, "move")
		notice = "Move command."


func _start_attack_move_mode() -> void:
	if selected_units.is_empty():
		notice = "Select units before attack-moving."
		return
	build_mode = ""
	command_mode = "attack_move"
	notice = "Attack-move: left click ground. Right click cancels."


func _issue_attack_move(world: Vector2) -> void:
	if selected_units.is_empty():
		command_mode = ""
		return
	var ordered_units := selected_units.duplicate()
	var command_index := 0
	for id in selected_units:
		var unit := _unit_by_id(id)
		if unit.is_empty():
			continue
		unit.task = "attack_move"
		unit.attack_kind = ""
		unit.attack_id = -1
		unit.build_id = -1
		unit.resource_id = -1
		unit.attack_move_target = _formation_pos(world, command_index, ordered_units.size())
		unit.target = unit.attack_move_target
		command_index += 1
	stats.attack_move_orders = int(stats.attack_move_orders) + 1
	_add_command_marker(world, "attack")
	command_mode = ""
	notice = "Attack-move command."


func _set_building_rally(building_id: int, world: Vector2) -> void:
	var building := _building_by_id(building_id)
	if building.is_empty():
		return
	if not bool(building.get("complete", true)):
		notice = "%s must be finished before setting a rally point." % _display_building(building.type)
		return
	var def: Dictionary = building_defs.get(building.type, {})
	var trains: Array = def.get("trains", [])
	if trains.is_empty():
		notice = "%s has no rally point." % _display_building(building.type)
		return
	var resource_id := _resource_at(world)
	if resource_id != -1 and trains.has("villager"):
		var node := _resource_by_id(resource_id)
		building.rally_pos = node.pos
		building.rally_kind = "resource"
		building.rally_id = resource_id
		stats.rally_orders = int(stats.rally_orders) + 1
		notice = "%s rally set to %s." % [_display_building(building.type), _resource_display(node)]
		return
	building.rally_pos = world
	building.rally_kind = "point"
	building.rally_id = -1
	stats.rally_orders = int(stats.rally_orders) + 1
	notice = "%s rally point set." % _display_building(building.type)


func _select_same_type_at(world: Vector2) -> bool:
	var unit_id := _unit_at(world, PLAYER)
	if unit_id == -1:
		return false
	var clicked := _unit_by_id(unit_id)
	if clicked.is_empty():
		return false
	selected_units.clear()
	selected_building = -1
	for unit in units:
		if unit.owner == PLAYER and unit.type == clicked.type and _is_visible_pos(unit.pos):
			selected_units.append(int(unit.id))
	stats.double_click_selects = int(stats.double_click_selects) + 1
	notice = "%d %s unit(s) selected." % [selected_units.size(), _display_unit(clicked.type)]
	return true


func _select_idle_villager() -> void:
	for unit in units:
		if unit.owner == PLAYER and unit.type == "villager" and unit.task == "idle":
			selected_units.clear()
			selected_units.append(int(unit.id))
			selected_building = -1
			camera_pos = unit.pos
			notice = "Idle villager selected."
			return
	notice = "No idle villagers."


func _set_unit_attack(unit: Dictionary, attack_kind: String, target_id: int) -> void:
	unit.task = "attack"
	unit.attack_kind = attack_kind
	unit.attack_id = target_id
	unit.build_id = -1
	unit.attack_move_target = Vector2.INF
	var target := _target_position(attack_kind, target_id)
	unit.target = target


func _set_unit_construct(unit: Dictionary, building_id: int) -> void:
	var building := _building_by_id(building_id)
	if building.is_empty():
		return
	unit.task = "construct"
	unit.build_id = building_id
	unit.resource_id = -1
	unit.attack_id = -1
	unit.attack_move_target = Vector2.INF
	unit.target = building.pos
	if bool(building.get("complete", true)) and int(building.hp) >= int(building.max_hp):
		notice = "%s is already sound." % _display_building(building.type)
	else:
		notice = "Villager assigned to %s." % _display_building(building.type)


func _start_build_mode(kind: String) -> void:
	command_mode = ""
	if not _can_build_in_current_age(kind):
		notice = "%s unlocks in Village age." % _display_building(kind)
		return
	var has_builder := false
	for id in selected_units:
		var unit := _unit_by_id(id)
		if not unit.is_empty() and unit.type == "villager":
			has_builder = true
	if not has_builder:
		notice = "Select a villager before building."
		return
	build_mode = kind
	notice = "Place %s with left click. Right click cancels." % _display_building(kind)


func _cancel_selected_foundation() -> void:
	if selected_building == -1:
		notice = "Select an unfinished building to cancel."
		return
	var building := _building_by_id(selected_building)
	if building.is_empty() or building.owner != PLAYER:
		return
	if bool(building.get("complete", true)):
		notice = "Only unfinished foundations can be cancelled."
		return
	var cost: Dictionary = building_defs.get(building.type, {}).get("cost", {})
	for resource in cost.keys():
		resources[PLAYER][resource] = int(resources[PLAYER].get(resource, 0)) + int(round(float(cost[resource]) * 0.75))
	for unit in units:
		if int(unit.get("build_id", -1)) == selected_building:
			unit.task = "idle"
			unit.build_id = -1
	_remove_farm_food_source(selected_building)
	buildings.erase(building)
	stats.build_cancels = int(stats.build_cancels) + 1
	selected_building = -1
	notice = "Foundation cancelled. Most resources refunded."


func _place_building(kind: String, pos: Vector2) -> void:
	if not _can_place_building(kind, pos):
		stats.failed_placements += 1
		notice = "Cannot place %s there." % _display_building(kind)
		return
	var building_id := _add_building(PLAYER, kind, pos)
	if building_id == -1:
		return
	for id in selected_units:
		var unit := _unit_by_id(id)
		if not unit.is_empty() and unit.type == "villager":
			_set_unit_construct(unit, building_id)
	build_mode = ""
	notice = "Placed %s foundation. Villagers will build it." % _display_building(kind)


func _train_from_selected(unit_type: String) -> void:
	if selected_building == -1:
		notice = "Select a production building first."
		return
	var building := _building_by_id(selected_building)
	if not bool(building.get("complete", true)):
		notice = "%s is still under construction." % _display_building(building.type)
		return
	var def: Dictionary = building_defs.get(building.type, {})
	var trains: Array = def.get("trains", [])
	if not trains.has(unit_type):
		notice = "%s cannot train %s." % [_display_building(building.type), _display_unit(unit_type)]
		return
	if _population_used(PLAYER) + int(unit_defs[unit_type].get("population", 1)) > _population_cap(PLAYER):
		stats.population_block_events += 1
		notice = "Build houses for more population."
		return
	if not _spend(PLAYER, unit_defs[unit_type].get("cost", {})):
		notice = "Need resources for %s." % _display_unit(unit_type)
		return
	train_queue.append({
		"owner": PLAYER,
		"type": unit_type,
		"building_id": selected_building,
		"time": _train_time(unit_type),
		"total_time": _train_time(unit_type)
	})
	notice = "Queued %s." % _display_unit(unit_type)


func _cancel_training_from_selected() -> void:
	if selected_building == -1:
		notice = "Select a production building first."
		return
	for i in range(train_queue.size() - 1, -1, -1):
		var item: Dictionary = train_queue[i]
		if int(item.building_id) == selected_building and item.owner == PLAYER:
			_refund(PLAYER, unit_defs[str(item.type)].get("cost", {}), 1.0)
			train_queue.remove_at(i)
			notice = "Cancelled %s training." % _display_unit(str(item.type))
			return
	notice = "No queued unit to cancel."


func _train_default_from_selected() -> void:
	if selected_building == -1:
		notice = "Select a production building first."
		return
	var building := _building_by_id(selected_building)
	if building.is_empty():
		return
	var trains: Array = building_defs.get(building.type, {}).get("trains", [])
	if trains.is_empty():
		notice = "%s cannot train units." % _display_building(building.type)
		return
	_train_from_selected(str(trains[0]))


func _start_age_up() -> void:
	if current_age != "camp":
		notice = "Village age already reached."
		return
	if age_up_timer > 0:
		notice = "Village age research is underway."
		return
	var tc := _first_building(PLAYER, "town_center")
	if tc.is_empty() or selected_building != int(tc.id):
		notice = "Select the Town Center to advance to Village age."
		return
	if not _spend(PLAYER, {"food": 220, "gold": 60}):
		notice = "Need 220 food and 60 gold to advance."
		return
	age_up_timer = 24.0
	notice = "Advancing to Village age."


func _update_age_up(delta: float) -> void:
	if age_up_timer <= 0:
		return
	age_up_timer -= delta
	if age_up_timer <= 0:
		current_age = "village"
		age_up_timer = -1.0
		notice = "Village age reached. Archery Range, Stable, and Market unlocked."


func _update_units(delta: float) -> void:
	for unit in units:
		unit.cooldown = maxf(0.0, float(unit.cooldown) - delta)
		if unit.task == "gather":
			_update_gatherer(unit, delta)
		elif unit.task == "construct":
			_update_constructor(unit, delta)
		elif unit.task == "attack":
			_update_attacker(unit, delta)
		elif unit.task == "attack_move":
			_update_attack_mover(unit, delta)
		else:
			_move_toward(unit, unit.target, delta)
	_remove_dead()


func _update_gatherer(unit: Dictionary, delta: float) -> void:
	var node := _resource_by_id(int(unit.resource_id))
	if node.is_empty() or int(node.amount) <= 0:
		var next_node := _nearest_resource(unit.pos, unit.carry_type if unit.carry_type != "" else "food", 180.0)
		if not next_node.is_empty():
			unit.resource_id = int(next_node.id)
			unit.target = next_node.pos
		else:
			unit.task = "idle"
		return
	if int(unit.carry_amount) >= 10:
		var dropoff := _nearest_dropoff(unit.owner, unit.carry_type, unit.pos)
		if dropoff.is_empty():
			unit.task = "idle"
			return
		if unit.pos.distance_to(dropoff.pos) < 34:
			resources[unit.owner][unit.carry_type] += int(unit.carry_amount)
			if unit.owner == PLAYER:
				stats.resources_returned[unit.carry_type] = int(stats.resources_returned.get(unit.carry_type, 0)) + int(unit.carry_amount)
			unit.carry_amount = 0
			unit.target = node.pos
		else:
			_move_toward(unit, dropoff.pos, delta)
		return
	if unit.pos.distance_to(node.pos) > 25:
		_move_toward(unit, node.pos, delta)
		return
	if unit.cooldown <= 0:
		var amount := 2
		if node.type == "stone" and unit.owner == PLAYER:
			amount = 3
		node.amount = max(0, int(node.amount) - amount)
		unit.carry_type = node.type
		unit.carry_amount = int(unit.carry_amount) + amount
		unit.cooldown = 0.55


func _update_constructor(unit: Dictionary, delta: float) -> void:
	var building := _building_by_id(int(unit.build_id))
	if building.is_empty():
		unit.task = "idle"
		unit.build_id = -1
		return
	var def: Dictionary = building_defs.get(building.type, {})
	var size := _dict_size(def.get("size", {"x": 50, "y": 40}))
	var work_range := maxf(size.x, size.y) * 0.58 + 18.0
	if unit.pos.distance_to(building.pos) > work_range:
		_move_toward(unit, building.pos, delta)
		return
	if not bool(building.get("complete", true)):
		var build_time := maxf(1.0, float(building.get("build_time", 8.0)))
		building.build_progress = minf(build_time, float(building.build_progress) + delta)
		var progress_ratio := clampf(float(building.build_progress) / build_time, 0.0, 1.0)
		building.hp = maxi(int(building.hp), int(float(building.max_hp) * (0.22 + progress_ratio * 0.78)))
		if progress_ratio >= 1.0:
			_complete_building(building)
			unit.task = "idle"
			unit.build_id = -1
		return
	if int(building.hp) < int(building.max_hp):
		var repaired := mini(int(building.max_hp) - int(building.hp), int(24.0 * delta) + 1)
		building.hp = int(building.hp) + repaired
		if unit.owner == PLAYER:
			stats.repairs_done = int(stats.repairs_done) + repaired
		return
	unit.task = "idle"
	unit.build_id = -1


func _update_attacker(unit: Dictionary, delta: float) -> void:
	var target_pos := _target_position(unit.attack_kind, int(unit.attack_id))
	if target_pos == Vector2.INF:
		unit.task = "idle"
		return
	var range := float(unit_defs[unit.type].get("attack_range", 20))
	if unit.pos.distance_to(target_pos) > range:
		_move_toward(unit, target_pos, delta)
		return
	if unit.cooldown <= 0:
		var damage := int(unit_defs[unit.type].get("damage", 4))
		_damage_target(unit.attack_kind, int(unit.attack_id), damage)
		unit.cooldown = 0.9


func _update_attack_mover(unit: Dictionary, delta: float) -> void:
	var found := _nearest_enemy_target(unit.owner, unit.pos, 175.0)
	if not found.is_empty():
		unit.attack_kind = str(found.kind)
		unit.attack_id = int(found.id)
		var target_pos := _target_position(unit.attack_kind, int(unit.attack_id))
		unit.target = target_pos
		var range := float(unit_defs[unit.type].get("attack_range", 20))
		if unit.pos.distance_to(target_pos) > range:
			_move_toward(unit, target_pos, delta)
			return
		if unit.cooldown <= 0:
			var damage := int(unit_defs[unit.type].get("damage", 4))
			_damage_target(unit.attack_kind, int(unit.attack_id), damage)
			unit.cooldown = 0.9
		return
	var destination: Vector2 = unit.get("attack_move_target", unit.target)
	unit.target = destination
	if unit.pos.distance_to(destination) < 4.0:
		unit.task = "idle"
		unit.attack_move_target = Vector2.INF
		return
	_move_toward(unit, destination, delta)


func _move_toward(unit: Dictionary, target: Vector2, delta: float) -> void:
	var distance: float = unit.pos.distance_to(target)
	if distance < 2:
		unit.pos = target
		return
	var speed := float(unit_defs[unit.type].get("speed", 70))
	unit.pos = unit.pos.move_toward(target, speed * delta)


func _update_training(delta: float) -> void:
	var active_buildings: Dictionary = {}
	for item in train_queue:
		var building_id := int(item.building_id)
		if not active_buildings.has(building_id):
			item.time = float(item.time) - delta
			active_buildings[building_id] = true
	for item in train_queue.duplicate():
		if float(item.time) > 0:
			continue
		var building := _building_by_id(int(item.building_id))
		if not building.is_empty():
			var spawn: Vector2 = building.pos + Vector2(70, 54).rotated(randf() * TAU)
			var unit_id := _add_unit(item.owner, item.type, spawn)
			var new_unit := _unit_by_id(unit_id)
			var rally: Vector2 = building.get("rally_pos", spawn)
			if not new_unit.is_empty() and item.owner == PLAYER and item.type == "villager" and str(building.get("rally_kind", "point")) == "resource":
				var node := _resource_by_id(int(building.get("rally_id", -1)))
				if not node.is_empty() and int(node.amount) > 0:
					new_unit.task = "gather"
					new_unit.resource_id = int(node.id)
					new_unit.target = node.pos
					notice = "New villager rallied to %s." % _resource_display(node)
			elif not new_unit.is_empty() and rally.distance_to(spawn) > 18.0:
				new_unit.task = "move"
				new_unit.target = rally
			if item.owner == PLAYER:
				if item.type == "villager":
					stats.villagers_trained += 1
				if item.type == "spearman":
					stats.spearmen_trained += 1
		train_queue.erase(item)


func _update_enemy_ai(delta: float) -> void:
	enemy_timer -= delta
	if enemy_timer > 0:
		return
	enemy_timer = 5.0
	var enemy_tc := _first_building(ENEMY, "town_center")
	if enemy_tc.is_empty():
		return
	var enemy_units := _units_for(ENEMY)
	if enemy_units.size() < 10 and _spend(ENEMY, {"food": 45, "wood": 20}):
		_add_unit(ENEMY, "spearman", enemy_tc.pos + Vector2(randf_range(-90, 90), randf_range(-90, 90)))
	var player_tc := _first_building(PLAYER, "town_center")
	if player_tc.is_empty():
		return
	last_enemy_tactic = _choose_enemy_tactic()
	var target_kind := "building"
	var target_id := int(player_tc.id)
	if last_enemy_tactic == "punish_lumber":
		var lumber := _nearest_player_building("lumber_camp", enemy_tc.pos)
		if not lumber.is_empty():
			target_id = int(lumber.id)
	if last_enemy_tactic == "punish_greed":
		var worker := _nearest_player_unit("villager", enemy_tc.pos)
		if not worker.is_empty():
			target_kind = "unit"
			target_id = int(worker.id)
	if last_enemy_tactic == "defend":
		target_id = int(enemy_tc.id)
		target_kind = "building"
	stats.enemy_raids += 1
	for unit in enemy_units:
		if unit.type == "spearman":
			if last_enemy_tactic == "defend":
				unit.task = "move"
				unit.target = enemy_tc.pos + Vector2(randf_range(-120, 120), randf_range(-90, 90))
			else:
				_set_unit_attack(unit, target_kind, target_id)


func _choose_enemy_tactic() -> String:
	var enemy_tc := _first_building(ENEMY, "town_center")
	if not enemy_tc.is_empty() and int(enemy_tc.hp) < int(enemy_tc.max_hp) * 0.65:
		return "defend"
	if _military_count(PLAYER) == 0 and match_time > 80.0:
		return "punish_greed"
	if _military_count(PLAYER) < 3 and match_time > 120.0:
		return "punish_lumber"
	if _building_count(PLAYER, "barracks") == 0 and match_time > 90.0:
		return "early_spear_raid"
	return "town_center_pressure"


func _update_steward(delta: float) -> void:
	steward_timer -= delta
	if steward_timer > 0:
		return
	steward_timer = 8.0
	steward_hint = "Steward: " + _steward_hint()


func _steward_hint() -> String:
	if current_age == "camp" and age_up_timer < 0 and int(resources[PLAYER].food) >= 220 and int(resources[PLAYER].gold) >= 60:
		return "Arising: the Town Center can advance to Village age when you are ready."
	if _population_used(PLAYER) >= _population_cap(PLAYER):
		return "Return: the missing house comes back as stopped production."
	if _idle_villager_count(PLAYER) >= 2:
		return "Mirrors: idle villagers show idle attention. Put them on wood, food, stone, or gold."
	if _building_count(PLAYER, "barracks") == 0 and match_time > 55.0:
		if _building_count_any(PLAYER, "barracks") > 0:
			return "Arising: the barracks is promised, but villagers must finish the work."
		return "Arising: defense comes from a barracks, food, wood, and time."
	if _military_count(PLAYER) == 0 and match_time > 90.0:
		return "Tides: the first enemy wave is forming. Train spearmen before it arrives."
	if int(resources[PLAYER].food) < 70 and _active_gatherers(PLAYER, "food") == 0:
		return "Arising: your food shortage has a cause. Build a farm or gather berries."
	if int(resources[PLAYER].wood) > 220 and _building_count(PLAYER, "barracks") == 0:
		return "Return: banked wood only helps when turned into buildings."
	if _long_carry_villagers(PLAYER) >= 2:
		return "Arising: long walks slow the village. A nearby camp removes the cause."
	if last_enemy_tactic == "defend":
		return "Tides: the rival pulled back. This is an opening to expand or rebuild."
	if last_enemy_tactic == "punish_lumber":
		return "The rival saw your wood line. Spearmen near the lumber camp answer the cause."
	if _military_count(PLAYER) >= 4 and _building_count(ENEMY, "town_center") > 0:
		return "Tides: you have a fighting group. Scout, then choose the moment to push."
	return "Return: every villager second returns later as army, buildings, or safety."


func _update_camera(delta: float) -> void:
	var input := Vector2.ZERO
	if Input.is_action_pressed("camera_pan_left"):
		input.x -= 1
	if Input.is_action_pressed("camera_pan_right"):
		input.x += 1
	if Input.is_action_pressed("camera_pan_up"):
		input.y -= 1
	if Input.is_action_pressed("camera_pan_down"):
		input.y += 1
	if input != Vector2.ZERO:
		camera_pos += input.normalized() * 520 * delta / zoom
	camera_pos.x = clamp(camera_pos.x, 0, MAP_SIZE.x)
	camera_pos.y = clamp(camera_pos.y, 0, MAP_SIZE.y)


func _update_command_markers(delta: float) -> void:
	for marker in command_markers.duplicate():
		marker.life = float(marker.life) - delta * 1.45
		if float(marker.life) <= 0.0:
			command_markers.erase(marker)


func _add_command_marker(pos: Vector2, kind: String) -> void:
	command_markers.append({"pos": pos, "kind": kind, "life": 1.0})


func _formation_pos(center: Vector2, index: int, total: int) -> Vector2:
	if total <= 1:
		return center
	var columns := mini(4, maxi(2, int(ceil(sqrt(float(total))))))
	var col := index % columns
	var row := int(index / columns)
	var spacing := 28.0
	var width := float(columns - 1) * spacing
	return center + Vector2(float(col) * spacing - width * 0.5, float(row) * spacing)


func _update_visibility() -> void:
	visible_cells.clear()
	for building in buildings:
		if building.owner == PLAYER:
			var radius := 280.0 if bool(building.get("complete", true)) else 170.0
			_reveal_area(building.pos, radius)
	for unit in units:
		if unit.owner == PLAYER:
			var radius := 360.0 if unit.type == "scout" else 245.0
			_reveal_area(unit.pos, radius)


func _reveal_area(pos: Vector2, radius: float) -> void:
	var min_x := maxi(0, int(floor((pos.x - radius) / FOG_CELL)))
	var max_x := mini(int(ceil(MAP_SIZE.x / FOG_CELL)), int(ceil((pos.x + radius) / FOG_CELL)))
	var min_y := maxi(0, int(floor((pos.y - radius) / FOG_CELL)))
	var max_y := mini(int(ceil(MAP_SIZE.y / FOG_CELL)), int(ceil((pos.y + radius) / FOG_CELL)))
	for x in range(min_x, max_x + 1):
		for y in range(min_y, max_y + 1):
			var center := Vector2(float(x) * FOG_CELL + FOG_CELL * 0.5, float(y) * FOG_CELL + FOG_CELL * 0.5)
			if center.distance_to(pos) <= radius:
				var key := "%d:%d" % [x, y]
				visible_cells[key] = true
				explored_cells[key] = true


func _is_visible_pos(pos: Vector2) -> bool:
	return visible_cells.has(_fog_key(pos))


func _is_explored_pos(pos: Vector2) -> bool:
	return explored_cells.has(_fog_key(pos))


func _fog_key(pos: Vector2) -> String:
	var x := int(clampf(floor(pos.x / FOG_CELL), 0.0, floor(MAP_SIZE.x / FOG_CELL)))
	var y := int(clampf(floor(pos.y / FOG_CELL), 0.0, floor(MAP_SIZE.y / FOG_CELL)))
	return "%d:%d" % [x, y]


func _draw_world() -> void:
	draw_rect(_world_rect(Rect2(Vector2.ZERO, MAP_SIZE)), Color(0.42, 0.58, 0.35), true)
	for x in range(0, int(MAP_SIZE.x), 80):
		for y in range(0, int(MAP_SIZE.y), 80):
			var tint := Color(0.39, 0.54, 0.33, 0.18) if int((x + y) / 80) % 2 == 0 else Color(0.48, 0.62, 0.40, 0.12)
			draw_rect(_world_rect(Rect2(Vector2(x, y), Vector2(80, 80))), tint, true)
	for x in range(0, int(MAP_SIZE.x), 160):
		draw_line(_world_to_screen(Vector2(x, 0)), _world_to_screen(Vector2(x, MAP_SIZE.y)), Color(0.28, 0.42, 0.25, 0.28), 1)
	for y in range(0, int(MAP_SIZE.y), 160):
		draw_line(_world_to_screen(Vector2(0, y)), _world_to_screen(Vector2(MAP_SIZE.x, y)), Color(0.28, 0.42, 0.25, 0.28), 1)
	_draw_terrain_details()
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0, 0, 0, 0.0), false)
	if build_mode != "":
		var mouse := _screen_to_world(get_viewport().get_mouse_position())
		var def: Dictionary = building_defs.get(build_mode, {})
		var size := _dict_size(def.get("size", {"x": 50, "y": 40}))
		var ok := _can_place_building(build_mode, mouse)
		var fill := Color(0.25, 0.85, 0.32, 0.30) if ok else Color(0.95, 0.18, 0.12, 0.30)
		var outline := Color(0.45, 1.0, 0.55) if ok else Color(1.0, 0.28, 0.20)
		draw_rect(_world_rect(Rect2(mouse - size * 0.5, size)), fill, true)
		draw_rect(_world_rect(Rect2(mouse - size * 0.5, size)), outline, false, 2)


func _draw_terrain_details() -> void:
	for center in [Vector2(420, 840), Vector2(2030, 830)]:
		draw_circle(_world_to_screen(center), 105 * zoom, Color(0.48, 0.38, 0.22, 0.22))
	for path in [
		[Vector2(420, 840), Vector2(500, 900)],
		[Vector2(420, 840), Vector2(340, 990)],
		[Vector2(420, 840), Vector2(650, 555)],
		[Vector2(2030, 830), Vector2(2120, 960)],
		[Vector2(2030, 830), Vector2(1850, 1050)]
	]:
		draw_line(_world_to_screen(path[0]), _world_to_screen(path[1]), Color(0.48, 0.36, 0.20, 0.34), 18 * zoom)
		draw_line(_world_to_screen(path[0]), _world_to_screen(path[1]), Color(0.62, 0.50, 0.30, 0.20), 9 * zoom)


func _draw_resources() -> void:
	for node in resource_nodes:
		if int(node.amount) <= 0:
			continue
		if not _is_explored_pos(node.pos):
			continue
		if str(node.get("source", "")) == "farm":
			var source_building := _building_by_id(int(node.get("building_id", -1)))
			if source_building.is_empty() or not bool(source_building.get("complete", true)):
				continue
		if str(node.get("source", "")) == "farm":
			var farm_rect := Rect2(node.pos - Vector2(28, 20), Vector2(56, 40))
			draw_rect(_world_rect(farm_rect), Color(0.66, 0.50, 0.20), true)
			draw_rect(_world_rect(farm_rect), Color(0.24, 0.18, 0.08), false, 1.5)
			for stripe in range(4):
				var y: float = node.pos.y - 15 + stripe * 10
				draw_line(_world_to_screen(Vector2(node.pos.x - 24, y)), _world_to_screen(Vector2(node.pos.x + 24, y + 6)), Color(0.92, 0.77, 0.28), 1.5 * zoom)
			draw_string(font, _world_to_screen(node.pos + Vector2(-17, 6)), "FARM", HORIZONTAL_ALIGNMENT_LEFT, -1, 9 * zoom, Color(0.12, 0.09, 0.04))
			continue
		_draw_resource_node(node)


func _draw_buildings() -> void:
	for building in buildings:
		if building.owner == ENEMY and not _is_explored_pos(building.pos):
			continue
		var def: Dictionary = building_defs.get(building.type, {})
		var size := _dict_size(def.get("size", {"x": 50, "y": 40}))
		var rect := Rect2(building.pos - size * 0.5, size)
		var base := Color(0.72, 0.56, 0.34) if building.owner == PLAYER else Color(0.56, 0.25, 0.22)
		if building.owner == ENEMY and not _is_visible_pos(building.pos):
			base = Color(0.25, 0.20, 0.17)
		if not bool(building.get("complete", true)):
			base = Color(0.43, 0.34, 0.24) if building.owner == PLAYER else Color(0.36, 0.22, 0.19)
		draw_rect(_world_rect(rect), base, true)
		draw_rect(_world_rect(rect), Color(0.11, 0.08, 0.05), false, 2.5)
		if bool(building.get("complete", true)):
			var roof_rect := Rect2(rect.position + Vector2(4, 4), Vector2(rect.size.x - 8, maxf(10.0, rect.size.y * 0.28)))
			var roof_color := Color(0.28, 0.44, 0.70) if building.owner == PLAYER else Color(0.62, 0.18, 0.16)
			draw_rect(_world_rect(roof_rect), roof_color, true)
			draw_rect(_world_rect(roof_rect), Color(0.08, 0.07, 0.05), false, 1.5)
		if not bool(building.get("complete", true)):
			for beam in range(3):
				var y: float = rect.position.y + 10.0 + float(beam) * maxf(8.0, size.y / 4.0)
				draw_line(_world_to_screen(Vector2(rect.position.x + 6, y)), _world_to_screen(Vector2(rect.end.x - 6, y - 8)), Color(0.83, 0.69, 0.45), 2.0 * zoom)
		var label_pos := _world_to_screen(building.pos + Vector2(-size.x * 0.35, 8))
		draw_string(font, label_pos + Vector2(1, 1), _short_building(building.type), HORIZONTAL_ALIGNMENT_LEFT, -1, 13 * zoom, Color(0.05, 0.04, 0.03))
		draw_string(font, label_pos, _short_building(building.type), HORIZONTAL_ALIGNMENT_LEFT, -1, 13 * zoom, Color.WHITE)
		_draw_health_bar(building.pos + Vector2(-size.x * 0.5, -size.y * 0.65), size.x, building.hp, building.max_hp)
		if not bool(building.get("complete", true)):
			_draw_build_progress_bar(building.pos + Vector2(-size.x * 0.5, -size.y * 0.65 - 8), size.x, building)
		if int(building.id) == selected_building:
			draw_rect(_world_rect(rect.grow(5)), SELECT_COLOR, false, 3)
			if building.has("rally_pos"):
				draw_line(_world_to_screen(building.pos), _world_to_screen(building.rally_pos), Color(1.0, 0.86, 0.28), 1.5)
				_draw_rally_marker(building.rally_pos)


func _draw_units() -> void:
	for unit in units:
		if unit.owner == ENEMY and not _is_visible_pos(unit.pos):
			continue
		var color := _unit_color(unit)
		var screen := _world_to_screen(unit.pos)
		if unit.type == "spearman":
			var points := PackedVector2Array([screen + Vector2(0, -13 * zoom), screen + Vector2(-12 * zoom, 10 * zoom), screen + Vector2(12 * zoom, 10 * zoom)])
			draw_colored_polygon(points, color)
			_draw_polygon_outline(points, Color(0.06, 0.05, 0.04), 1.5)
			draw_line(screen + Vector2(8 * zoom, -12 * zoom), screen + Vector2(18 * zoom, -22 * zoom), Color(0.82, 0.75, 0.58), 2.0 * zoom)
		elif unit.type == "archer":
			draw_circle(screen, 10 * zoom, color)
			draw_arc(screen + Vector2(6, -2) * zoom, 12 * zoom, -1.25, 1.25, 12, Color(0.72, 0.48, 0.22), 2.0 * zoom)
			draw_line(screen + Vector2(8, -11) * zoom, screen + Vector2(18, -14) * zoom, Color(0.88, 0.82, 0.62), 1.5 * zoom)
			draw_circle(screen, 10 * zoom, Color(0.06, 0.05, 0.04), false, 1.5)
		elif unit.type == "horseman":
			draw_rect(Rect2(screen + Vector2(-15, -8) * zoom, Vector2(30, 16) * zoom), color, true)
			draw_circle(screen + Vector2(12, -8) * zoom, 6 * zoom, color)
			draw_rect(Rect2(screen + Vector2(-15, -8) * zoom, Vector2(30, 16) * zoom), Color(0.06, 0.05, 0.04), false, 1.5)
		elif unit.type == "scout":
			var points := PackedVector2Array([screen + Vector2(0, -13 * zoom), screen + Vector2(13 * zoom, 0), screen + Vector2(0, 13 * zoom), screen + Vector2(-13 * zoom, 0)])
			draw_colored_polygon(points, color)
			_draw_polygon_outline(points, Color(0.06, 0.05, 0.04), 1.5)
		else:
			draw_circle(screen, 11 * zoom, color)
			draw_circle(screen, 11 * zoom, Color(0.06, 0.05, 0.04), false, 1.8)
			draw_rect(Rect2(screen + Vector2(-5, -4) * zoom, Vector2(10, 8) * zoom), Color(0.88, 0.72, 0.48), true)
		if selected_units.has(int(unit.id)):
			draw_circle(screen, 18 * zoom, SELECT_COLOR, false, 2.5)
		if unit.task == "gather":
			draw_circle(screen + Vector2(10, -11) * zoom, 3.5 * zoom, _resource_color(unit.carry_type))
		elif unit.task == "construct":
			draw_line(screen + Vector2(-8, -12) * zoom, screen + Vector2(8, -20) * zoom, Color(0.95, 0.80, 0.38), 2.0 * zoom)
		_draw_health_bar(unit.pos + Vector2(-17, -23), 34, unit.hp, unit.max_hp)


func _draw_rally_marker(pos: Vector2) -> void:
	var screen := _world_to_screen(pos)
	draw_line(screen + Vector2(-7, 0), screen + Vector2(7, 0), Color(1.0, 0.86, 0.28), 2)
	draw_line(screen + Vector2(0, -7), screen + Vector2(0, 7), Color(1.0, 0.86, 0.28), 2)
	draw_circle(screen, 10 * zoom, Color(1.0, 0.86, 0.28), false, 1.5)


func _draw_resource_node(node: Dictionary) -> void:
	var screen := _world_to_screen(node.pos)
	var source := str(node.get("source", ""))
	match node.type:
		"wood":
			draw_circle(screen + Vector2(-5, -3) * zoom, 14 * zoom, Color(0.12, 0.34, 0.14))
			draw_circle(screen + Vector2(6, -7) * zoom, 13 * zoom, Color(0.18, 0.44, 0.18))
			draw_circle(screen + Vector2(3, 5) * zoom, 12 * zoom, Color(0.10, 0.30, 0.12))
			draw_line(screen + Vector2(0, 9) * zoom, screen + Vector2(0, -21) * zoom, Color(0.30, 0.17, 0.08), 4 * zoom)
		"stone":
			var points := PackedVector2Array([screen + Vector2(-15, 8) * zoom, screen + Vector2(-7, -10) * zoom, screen + Vector2(9, -13) * zoom, screen + Vector2(17, 5) * zoom, screen + Vector2(4, 14) * zoom])
			draw_colored_polygon(points, Color(0.62, 0.62, 0.60))
			_draw_polygon_outline(points, Color(0.24, 0.24, 0.23), 1.5)
		"gold":
			var points := PackedVector2Array([screen + Vector2(0, -16) * zoom, screen + Vector2(15, -2) * zoom, screen + Vector2(6, 14) * zoom, screen + Vector2(-13, 9) * zoom, screen + Vector2(-13, -7) * zoom])
			draw_colored_polygon(points, Color(0.96, 0.70, 0.16))
			_draw_polygon_outline(points, Color(0.38, 0.25, 0.04), 1.5)
		"food":
			if source == "sheep":
				draw_circle(screen, 12 * zoom, Color(0.95, 0.91, 0.78))
				draw_circle(screen + Vector2(9, -4) * zoom, 6 * zoom, Color(0.88, 0.82, 0.66))
				draw_line(screen + Vector2(-6, 10) * zoom, screen + Vector2(-8, 15) * zoom, Color(0.18, 0.12, 0.08), 1.5 * zoom)
				draw_line(screen + Vector2(5, 10) * zoom, screen + Vector2(7, 15) * zoom, Color(0.18, 0.12, 0.08), 1.5 * zoom)
			else:
				for offset in [Vector2(-8, 0), Vector2(0, -7), Vector2(8, 0), Vector2(-2, 7)]:
					draw_circle(screen + offset * zoom, 5.5 * zoom, Color(0.68, 0.08, 0.13))
				draw_line(screen + Vector2(0, -12) * zoom, screen + Vector2(0, 11) * zoom, Color(0.15, 0.32, 0.10), 2 * zoom)


func _draw_polygon_outline(points: PackedVector2Array, color: Color, width: float) -> void:
	for i in range(points.size()):
		draw_line(points[i], points[(i + 1) % points.size()], color, width)


func _unit_color(unit: Dictionary) -> Color:
	if unit.owner == ENEMY:
		if unit.type == "villager":
			return Color(0.96, 0.42, 0.32)
		return Color(0.80, 0.12, 0.10)
	if unit.type == "villager":
		return Color(0.24, 0.62, 0.95)
	if unit.type == "scout":
		return Color(0.95, 0.82, 0.22)
	if unit.type == "archer":
		return Color(0.22, 0.76, 0.42)
	if unit.type == "horseman":
		return Color(0.52, 0.36, 0.88)
	return Color(0.15, 0.35, 0.86)


func _draw_health_bar(pos: Vector2, width: float, hp: int, max_hp: int) -> void:
	var screen := _world_to_screen(pos)
	var w := width * zoom
	draw_rect(Rect2(screen, Vector2(w, 5)), Color(0.16, 0.06, 0.05), true)
	draw_rect(Rect2(screen, Vector2(w * float(hp) / float(max_hp), 5)), Color(0.2, 0.82, 0.25), true)


func _draw_build_progress_bar(pos: Vector2, width: float, building: Dictionary) -> void:
	var screen := _world_to_screen(pos)
	var w := width * zoom
	var build_time := maxf(1.0, float(building.get("build_time", 8.0)))
	var progress := clampf(float(building.get("build_progress", 0.0)) / build_time, 0.0, 1.0)
	draw_rect(Rect2(screen, Vector2(w, 4)), Color(0.12, 0.10, 0.08), true)
	draw_rect(Rect2(screen, Vector2(w * progress, 4)), Color(0.86, 0.72, 0.32), true)


func _draw_selection_box() -> void:
	if dragging:
		draw_rect(_world_rect(Rect2(drag_start, drag_current - drag_start).abs()), Color(1, 0.94, 0.45, 0.16), true)
		draw_rect(_world_rect(Rect2(drag_start, drag_current - drag_start).abs()), SELECT_COLOR, false, 1.5)
	for marker in command_markers:
		var pos: Vector2 = marker.pos
		var life := float(marker.life)
		var color := Color(0.8, 0.95, 1.0, life) if marker.kind == "move" else Color(1.0, 0.78, 0.22, life)
		if marker.kind == "attack":
			color = Color(1.0, 0.24, 0.16, life)
		if marker.kind == "gather":
			color = Color(0.45, 1.0, 0.38, life)
		var screen := _world_to_screen(pos)
		draw_line(screen + Vector2(-10, 0), screen + Vector2(10, 0), color, 2)
		draw_line(screen + Vector2(0, -10), screen + Vector2(0, 10), color, 2)
		draw_circle(screen, 15 * zoom * life, color, false, 1.5)


func _draw_fog() -> void:
	var cols := int(ceil(MAP_SIZE.x / FOG_CELL))
	var rows := int(ceil(MAP_SIZE.y / FOG_CELL))
	for x in range(cols):
		for y in range(rows):
			var key := "%d:%d" % [x, y]
			var world_rect := Rect2(Vector2(x * FOG_CELL, y * FOG_CELL), Vector2(FOG_CELL, FOG_CELL))
			if not explored_cells.has(key):
				draw_rect(_world_rect(world_rect), Color(0.015, 0.018, 0.015, 0.88), true)
			elif not visible_cells.has(key):
				draw_rect(_world_rect(world_rect), Color(0.015, 0.018, 0.015, 0.45), true)


func _draw_hud() -> void:
	var top_panel := Rect2(0, 0, get_viewport_rect().size.x, 72)
	draw_rect(top_panel, Color(0.07, 0.055, 0.035, 0.93), true)
	draw_rect(Rect2(0, 70, get_viewport_rect().size.x, 2), Color(0.78, 0.62, 0.32, 0.75), true)
	_draw_resource_chip(Vector2(16, 14), "WOOD", int(resources[PLAYER].wood), Color(0.18, 0.42, 0.18))
	_draw_resource_chip(Vector2(136, 14), "FOOD", int(resources[PLAYER].food), Color(0.72, 0.20, 0.16))
	_draw_resource_chip(Vector2(256, 14), "STONE", int(resources[PLAYER].stone), Color(0.58, 0.58, 0.56))
	_draw_resource_chip(Vector2(388, 14), "GOLD", int(resources[PLAYER].gold), Color(0.95, 0.72, 0.18))
	_draw_resource_chip(Vector2(508, 14), "POP", _population_used(PLAYER), Color(0.28, 0.52, 0.88), "/%d" % _population_cap(PLAYER))
	var age_text := "Age: %s" % current_age.capitalize()
	if age_up_timer > 0:
		age_text = "Advancing: %.0fs" % age_up_timer
	draw_string(font, Vector2(650, 28), "Old Earth: First Kingdoms    %s" % age_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.88, 0.62))
	draw_string(font, Vector2(650, 55), steward_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.72, 0.9, 1.0))
	_draw_selection_panel()
	_draw_minimap()
	_draw_command_bar()
	if game_over:
		draw_rect(get_viewport_rect(), Color(0, 0, 0, 0.55), true)
		draw_string(font, Vector2(420, 330), notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(1, 0.93, 0.66))
		draw_string(font, Vector2(250, 374), post_match_recap, HORIZONTAL_ALIGNMENT_LEFT, 790, 18, Color.WHITE)


func _check_game_over() -> void:
	if game_over:
		return
	if _first_building(ENEMY, "town_center").is_empty():
		game_over = true
		post_match_recap = _build_match_recap(true)
		notice = "Victory. Enemy Town Center destroyed."
	if _first_building(PLAYER, "town_center").is_empty():
		game_over = true
		post_match_recap = _build_match_recap(false)
		notice = "Defeat. Your Town Center was destroyed."


func _remove_dead() -> void:
	for unit in units.duplicate():
		if int(unit.hp) <= 0:
			selected_units.erase(int(unit.id))
			units.erase(unit)
	for building in buildings.duplicate():
		if int(building.hp) <= 0:
			if int(building.id) == selected_building:
				selected_building = -1
			_remove_farm_food_source(int(building.id))
			buildings.erase(building)


func _remove_farm_food_source(building_id: int) -> void:
	for node in resource_nodes.duplicate():
		if str(node.get("source", "")) == "farm" and int(node.get("building_id", -1)) == building_id:
			resource_nodes.erase(node)


func _damage_target(kind: String, id: int, damage: int) -> void:
	if kind == "unit":
		var unit := _unit_by_id(id)
		if not unit.is_empty():
			unit.hp = int(unit.hp) - damage
	if kind == "building":
		var building := _building_by_id(id)
		if not building.is_empty():
			building.hp = int(building.hp) - damage


func _spend(owner: String, cost: Dictionary) -> bool:
	for resource in cost.keys():
		if int(resources[owner].get(resource, 0)) < int(cost[resource]):
			return false
	for resource in cost.keys():
		resources[owner][resource] = int(resources[owner][resource]) - int(cost[resource])
	return true


func _refund(owner: String, cost: Dictionary, ratio: float) -> void:
	for resource in cost.keys():
		resources[owner][resource] = int(resources[owner].get(resource, 0)) + int(round(float(cost[resource]) * ratio))


func _population_used(owner: String) -> int:
	var pop := 0
	for unit in units:
		if unit.owner == owner:
			pop += int(unit_defs[unit.type].get("population", 1))
	for item in train_queue:
		if item.owner == owner:
			pop += int(unit_defs[item.type].get("population", 1))
	return pop


func _training_queue_for_building(building_id: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for item in train_queue:
		if int(item.building_id) == building_id:
			found.append(item)
	return found


func _population_cap(owner: String) -> int:
	var cap := 0
	for building in buildings:
		if building.owner == owner and bool(building.get("complete", true)):
			cap += int(building_defs[building.type].get("population_cap", 0))
	return maxi(cap, 1)


func _building_count(owner: String, kind: String) -> int:
	var count := 0
	for building in buildings:
		if building.owner == owner and building.type == kind and bool(building.get("complete", true)):
			count += 1
	return count


func _building_count_any(owner: String, kind: String) -> int:
	var count := 0
	for building in buildings:
		if building.owner == owner and building.type == kind:
			count += 1
	return count


func _military_count(owner: String) -> int:
	var count := 0
	for unit in units:
		if unit.owner == owner and unit.type != "villager":
			count += 1
	return count


func _idle_villager_count(owner: String) -> int:
	var count := 0
	for unit in units:
		if unit.owner == owner and unit.type == "villager" and unit.task == "idle":
			count += 1
	return count


func _selected_has_villager() -> bool:
	for id in selected_units:
		var unit := _unit_by_id(id)
		if not unit.is_empty() and unit.type == "villager":
			return true
	return false


func _active_gatherers(owner: String, resource_type: String) -> int:
	var count := 0
	for unit in units:
		if unit.owner == owner and unit.type == "villager" and unit.task == "gather":
			var node := _resource_by_id(int(unit.resource_id))
			if not node.is_empty() and node.type == resource_type:
				count += 1
	return count


func _long_carry_villagers(owner: String) -> int:
	var count := 0
	for unit in units:
		if unit.owner != owner or unit.type != "villager" or unit.task != "gather":
			continue
		var node := _resource_by_id(int(unit.resource_id))
		if node.is_empty():
			continue
		var dropoff := _nearest_dropoff(owner, node.type, node.pos)
		if not dropoff.is_empty() and node.pos.distance_to(dropoff.pos) > 260.0:
			count += 1
	return count


func _nearest_player_building(kind: String, pos: Vector2) -> Dictionary:
	var best := {}
	var best_dist := INF
	for building in buildings:
		if building.owner != PLAYER or building.type != kind:
			continue
		var dist: float = pos.distance_to(building.pos)
		if dist < best_dist:
			best_dist = dist
			best = building
	return best


func _nearest_player_unit(kind: String, pos: Vector2) -> Dictionary:
	var best := {}
	var best_dist := INF
	for unit in units:
		if unit.owner != PLAYER or unit.type != kind:
			continue
		var dist: float = pos.distance_to(unit.pos)
		if dist < best_dist:
			best_dist = dist
			best = unit
	return best


func _nearest_enemy_target(owner: String, pos: Vector2, radius: float) -> Dictionary:
	var enemy := ENEMY if owner == PLAYER else PLAYER
	var best := {}
	var best_dist := radius
	for unit in units:
		if unit.owner != enemy:
			continue
		if owner == PLAYER and not _is_visible_pos(unit.pos):
			continue
		var dist: float = pos.distance_to(unit.pos)
		if dist < best_dist:
			best_dist = dist
			best = {"kind": "unit", "id": int(unit.id)}
	for building in buildings:
		if building.owner != enemy:
			continue
		if owner == PLAYER and not _is_visible_pos(building.pos):
			continue
		var dist: float = pos.distance_to(building.pos)
		if dist < best_dist:
			best_dist = dist
			best = {"kind": "building", "id": int(building.id)}
	return best


func _build_match_recap(victory: bool) -> String:
	var style := "Builder"
	if _military_count(PLAYER) >= 6:
		style = "Commander"
	elif int(stats.farms_built) >= 3:
		style = "Steward"
	elif int(stats.population_block_events) >= 2:
		style = "Blocked Builder"
	var result := "Victory" if victory else "Defeat"
	var barracks_line := "no barracks timing recorded"
	if float(stats.first_barracks_time) >= 0:
		barracks_line = "first barracks at %.0fs" % float(stats.first_barracks_time)
	var returned: Dictionary = stats.resources_returned
	var strongest_resource := "wood"
	var strongest_amount := 0
	for resource in RESOURCE_TYPES:
		if int(returned.get(resource, 0)) > strongest_amount:
			strongest_resource = resource
			strongest_amount = int(returned.get(resource, 0))
	return "%s. This match played like a %s opening: %s, %d villager(s) trained, %d spearman/men trained, strongest return was %s +%d. Steward lesson: %s" % [
		result,
		style,
		barracks_line,
		int(stats.villagers_trained),
		int(stats.spearmen_trained),
		strongest_resource,
		strongest_amount,
		_steward_hint()
	]


func _can_place_building(kind: String, pos: Vector2) -> bool:
	var def: Dictionary = building_defs.get(kind, {})
	var size := _dict_size(def.get("size", {"x": 50, "y": 40}))
	var rect := Rect2(pos - size * 0.5, size)
	if pos.x < 40 or pos.y < 100 or pos.x > MAP_SIZE.x - 40 or pos.y > MAP_SIZE.y - 40:
		return false
	for building in buildings:
		var other_def: Dictionary = building_defs.get(building.type, {})
		var other_size := _dict_size(other_def.get("size", {"x": 50, "y": 40}))
		var other_rect := Rect2(building.pos - other_size * 0.5, other_size).grow(12)
		if rect.intersects(other_rect):
			return false
	for node in resource_nodes:
		if int(node.amount) > 0 and str(node.get("source", "")) != "farm" and rect.grow(8).has_point(node.pos):
			return false
	return true


func _train_time(unit_type: String) -> float:
	match unit_type:
		"villager":
			return 2.5
		"spearman":
			return 3.0
		"archer":
			return 3.4
		"horseman":
			return 4.4
	return 3.0


func _can_build_in_current_age(kind: String) -> bool:
	var required := str(building_defs.get(kind, {}).get("required_age", "camp"))
	return _age_rank(current_age) >= _age_rank(required)


func _age_rank(age: String) -> int:
	match age:
		"village":
			return 1
	return 0


func _draw_selection_panel() -> void:
	var x: float = get_viewport_rect().size.x - 315
	var rect := Rect2(x, 86, 296, 132)
	draw_rect(rect, Color(0.09, 0.07, 0.045, 0.86), true)
	draw_rect(rect, Color(0.82, 0.64, 0.34, 0.75), false, 1.5)
	var title := "No selection"
	var lines: Array[String] = []
	if selected_building != -1:
		var building := _building_by_id(selected_building)
		if not building.is_empty():
			title = _display_building(building.type)
			var def: Dictionary = building_defs.get(building.type, {})
			lines.append("HP %d/%d" % [int(building.hp), int(building.max_hp)])
			if not bool(building.get("complete", true)):
				var build_time := maxf(1.0, float(building.get("build_time", 8.0)))
				var percent := int(round(100.0 * clampf(float(building.get("build_progress", 0.0)) / build_time, 0.0, 1.0)))
				lines.append("Construction %d%%" % percent)
				lines.append("Right-click with villagers to build")
			elif int(building.hp) < int(building.max_hp):
				lines.append("Right-click with villagers to repair")
			var trains: Array = def.get("trains", [])
			if bool(building.get("complete", true)) and trains.has("villager"):
				lines.append("V: train Villager")
			if bool(building.get("complete", true)) and not trains.is_empty() and not trains.has("villager"):
				lines.append("T: train %s" % _display_unit(str(trains[0])))
			if building.type == "town_center" and current_age == "camp":
				lines.append("G: advance Village")
			var queue := _training_queue_for_building(int(building.id))
			if not queue.is_empty():
				var active: Dictionary = queue[0]
				var total := maxf(0.1, float(active.get("total_time", active.get("time", 1.0))))
				var progress := int(round(100.0 * (1.0 - clampf(float(active.time) / total, 0.0, 1.0))))
				lines.append("Queue %d: %s %d%%" % [queue.size(), _display_unit(str(active.type)), progress])
	elif not selected_units.is_empty():
		title = "%d unit(s)" % selected_units.size()
		var workers := 0
		var soldiers := 0
		for id in selected_units:
			var unit := _unit_by_id(id)
			if unit.is_empty():
				continue
			if unit.type == "villager":
				workers += 1
			else:
				soldiers += 1
		lines.append("Villagers %d   Military %d" % [workers, soldiers])
		if workers > 0:
			lines.append("Build: H B L M F R")
			lines.append("Right-click resources to gather")
	draw_string(font, Vector2(x + 12, 112), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.94, 0.82))
	var y: float = 139
	for line in lines.slice(0, 5):
		draw_string(font, Vector2(x + 12, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		y += 20


func _draw_resource_chip(pos: Vector2, label: String, amount: int, color: Color, suffix := "") -> void:
	var rect := Rect2(pos, Vector2(106, 38))
	draw_rect(rect, Color(0.14, 0.105, 0.065, 0.88), true)
	draw_rect(rect, Color(0.62, 0.49, 0.28, 0.65), false, 1)
	draw_circle(pos + Vector2(18, 19), 9, color)
	draw_string(font, pos + Vector2(34, 15), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.78, 0.70, 0.55))
	draw_string(font, pos + Vector2(34, 32), "%d%s" % [amount, suffix], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.94, 0.78))


func _draw_command_bar() -> void:
	var height := 132.0
	var y := get_viewport_rect().size.y - height
	draw_rect(Rect2(0, y, get_viewport_rect().size.x, height), Color(0.07, 0.055, 0.035, 0.94), true)
	draw_rect(Rect2(0, y, get_viewport_rect().size.x, 2), Color(0.78, 0.62, 0.32, 0.75), true)
	draw_string(font, Vector2(18, y + 25), notice, HORIZONTAL_ALIGNMENT_LEFT, 640, 17, Color(1.0, 0.94, 0.78))
	draw_string(font, Vector2(18, y + 47), _hover_summary(), HORIZONTAL_ALIGNMENT_LEFT, 640, 13, Color(0.74, 0.88, 0.98))
	var commands: Array[String] = []
	if selected_building != -1:
		var building := _building_by_id(selected_building)
		if not building.is_empty():
			commands.append("Right-click: Rally")
			if not bool(building.get("complete", true)):
				commands.append("Del Cancel")
			var def: Dictionary = building_defs.get(building.type, {})
			var trains: Array = def.get("trains", [])
			if trains.has("villager"):
				commands.append("V Villager")
			if not trains.is_empty() and not trains.has("villager"):
				commands.append("T %s" % _display_unit(str(trains[0])))
			if building.type == "town_center" and current_age == "camp":
				commands.append("G Village Age")
			if not _training_queue_for_building(int(building.id)).is_empty():
				commands.append("X Cancel Queue")
	elif not selected_units.is_empty():
		commands.append("Right-click Move/Gather/Attack")
		commands.append("E Attack-Move")
		commands.append("I Idle Villager")
		if _selected_has_villager():
			commands.append("H House")
			commands.append("B Barracks")
			commands.append("L Lumber")
			commands.append("M Mining")
			commands.append("F Mill")
			commands.append("R Farm")
			if current_age == "village":
				commands.append("C Archery")
				commands.append("Y Stable")
	else:
		commands = ["Select villagers", "Gather food", "Build houses", "Scout map", "Click minimap"]
	var x := 18.0
	var row_y := y + 68.0
	for command in commands.slice(0, 10):
		var button := Rect2(Vector2(x, row_y), Vector2(104, 34))
		draw_rect(button, Color(0.18, 0.135, 0.075, 0.92), true)
		draw_rect(button, Color(0.72, 0.56, 0.30, 0.70), false, 1)
		draw_string(font, button.position + Vector2(9, 22), command, HORIZONTAL_ALIGNMENT_LEFT, button.size.x - 14, 12, Color(0.96, 0.90, 0.74))
		x += 112.0


func _draw_minimap() -> void:
	var rect := _minimap_rect()
	draw_rect(rect, Color(0.055, 0.07, 0.045, 0.92), true)
	draw_rect(rect, Color(0.78, 0.68, 0.42, 0.65), false, 1)
	for key in explored_cells.keys():
		var parts := str(key).split(":")
		if parts.size() != 2:
			continue
		var cell := Rect2(
			_minimap_point(Vector2(float(parts[0].to_int()) * FOG_CELL, float(parts[1].to_int()) * FOG_CELL)),
			Vector2(maxf(1.0, rect.size.x * FOG_CELL / MAP_SIZE.x), maxf(1.0, rect.size.y * FOG_CELL / MAP_SIZE.y))
		)
		var color := Color(0.29, 0.44, 0.25, 0.85) if visible_cells.has(key) else Color(0.16, 0.22, 0.15, 0.75)
		draw_rect(cell, color, true)
	for node in resource_nodes:
		if int(node.amount) > 0 and _is_explored_pos(node.pos):
			draw_circle(_minimap_point(node.pos), 1.5, _resource_color(node.type))
	for building in buildings:
		if building.owner == PLAYER or _is_explored_pos(building.pos):
			var color := Color(0.30, 0.58, 0.94) if building.owner == PLAYER else Color(0.83, 0.28, 0.22)
			draw_rect(Rect2(_minimap_point(building.pos) - Vector2(2, 2), Vector2(4, 4)), color, true)
	for unit in units:
		if unit.owner == PLAYER or _is_visible_pos(unit.pos):
			var color := Color(0.38, 0.78, 1.0) if unit.owner == PLAYER else Color(1.0, 0.28, 0.22)
			draw_circle(_minimap_point(unit.pos), 2.0, color)
	var view_size := get_viewport_rect().size / zoom
	var view_rect := Rect2(camera_pos - view_size * 0.5, view_size)
	var mm_pos := _minimap_point(view_rect.position)
	var mm_end := _minimap_point(view_rect.end)
	draw_rect(Rect2(mm_pos, mm_end - mm_pos), Color(1.0, 0.94, 0.55, 0.22), false, 1)


func _minimap_rect() -> Rect2:
	var viewport := get_viewport_rect().size
	return Rect2(Vector2(viewport.x - MINIMAP_SIZE.x - 18, viewport.y - MINIMAP_SIZE.y - 14), MINIMAP_SIZE)


func _minimap_point(world: Vector2) -> Vector2:
	var rect := _minimap_rect()
	return rect.position + Vector2(world.x / MAP_SIZE.x * rect.size.x, world.y / MAP_SIZE.y * rect.size.y)


func _minimap_to_world(point: Vector2) -> Vector2:
	var rect := _minimap_rect()
	var local := (point - rect.position) / rect.size
	return Vector2(clampf(local.x, 0.0, 1.0) * MAP_SIZE.x, clampf(local.y, 0.0, 1.0) * MAP_SIZE.y)


func _nearest_dropoff(owner: String, resource_type: String, pos: Vector2) -> Dictionary:
	var best := {}
	var best_dist := INF
	for building in buildings:
		var def: Dictionary = building_defs.get(building.type, {})
		var dropoff: Array = def.get("dropoff", [])
		if building.owner == owner and bool(building.get("complete", true)) and dropoff.has(resource_type):
			var dist: float = pos.distance_to(building.pos)
			if dist < best_dist:
				best_dist = dist
				best = building
	return best


func _nearest_resource(pos: Vector2, resource_type: String, radius: float) -> Dictionary:
	var best := {}
	var best_dist := radius
	for node in resource_nodes:
		if int(node.amount) <= 0 or node.type != resource_type:
			continue
		var dist: float = pos.distance_to(node.pos)
		if dist < best_dist:
			best_dist = dist
			best = node
	return best


func _hover_summary() -> String:
	var player_unit := _unit_at(hovered_world, PLAYER)
	if player_unit != -1:
		var unit := _unit_by_id(player_unit)
		return "Hover: %s  HP %d/%d  Task %s" % [_display_unit(unit.type), int(unit.hp), int(unit.max_hp), str(unit.task).capitalize()]
	var enemy_unit := _unit_at(hovered_world, ENEMY)
	if enemy_unit != -1:
		var unit := _unit_by_id(enemy_unit)
		return "Hover: Enemy %s  HP %d/%d" % [_display_unit(unit.type), int(unit.hp), int(unit.max_hp)]
	var player_building := _building_at(hovered_world, PLAYER)
	if player_building != -1:
		var building := _building_by_id(player_building)
		var state := "Complete" if bool(building.get("complete", true)) else "Building %.0f%%" % _building_progress_percent(building)
		return "Hover: %s  HP %d/%d  %s" % [_display_building(building.type), int(building.hp), int(building.max_hp), state]
	var enemy_building := _building_at(hovered_world, ENEMY)
	if enemy_building != -1:
		var building := _building_by_id(enemy_building)
		return "Hover: Enemy %s  HP %d/%d" % [_display_building(building.type), int(building.hp), int(building.max_hp)]
	var resource_id := _resource_at(hovered_world)
	if resource_id != -1:
		var node := _resource_by_id(resource_id)
		return "Hover: %s  %d remaining" % [_resource_display(node), int(node.amount)]
	return "Hover: terrain"


func _building_progress_percent(building: Dictionary) -> int:
	var build_time := maxf(1.0, float(building.get("build_time", 8.0)))
	return int(round(100.0 * clampf(float(building.get("build_progress", 0.0)) / build_time, 0.0, 1.0)))


func _resource_display(node: Dictionary) -> String:
	var source := str(node.get("source", ""))
	if source == "sheep":
		return "Sheep"
	if source == "berries":
		return "Berry Bush"
	if source == "farm":
		return "Farm"
	return str(node.type).capitalize()


func _unit_at(pos: Vector2, owner: String) -> int:
	for unit in units:
		if owner == ENEMY and not _is_visible_pos(unit.pos):
			continue
		if unit.owner == owner and unit.pos.distance_to(pos) < 20:
			return int(unit.id)
	return -1


func _building_at(pos: Vector2, owner: String) -> int:
	for building in buildings:
		if building.owner != owner:
			continue
		if owner == ENEMY and not _is_visible_pos(building.pos):
			continue
		var def: Dictionary = building_defs.get(building.type, {})
		var size := _dict_size(def.get("size", {"x": 50, "y": 40}))
		if Rect2(building.pos - size * 0.5, size).has_point(pos):
			return int(building.id)
	return -1


func _resource_at(pos: Vector2) -> int:
	for node in resource_nodes:
		if not _is_explored_pos(node.pos):
			continue
		if int(node.amount) > 0 and node.pos.distance_to(pos) < float(node.radius) + 8:
			return int(node.id)
	return -1


func _unit_by_id(id: int) -> Dictionary:
	for unit in units:
		if int(unit.id) == id:
			return unit
	return {}


func _building_by_id(id: int) -> Dictionary:
	for building in buildings:
		if int(building.id) == id:
			return building
	return {}


func _resource_by_id(id: int) -> Dictionary:
	for node in resource_nodes:
		if int(node.id) == id:
			return node
	return {}


func _units_for(owner: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for unit in units:
		if unit.owner == owner:
			found.append(unit)
	return found


func _first_building(owner: String, kind: String) -> Dictionary:
	for building in buildings:
		if building.owner == owner and building.type == kind:
			return building
	return {}


func _target_position(kind: String, id: int) -> Vector2:
	if kind == "unit":
		var unit := _unit_by_id(id)
		return unit.pos if not unit.is_empty() else Vector2.INF
	if kind == "building":
		var building := _building_by_id(id)
		return building.pos if not building.is_empty() else Vector2.INF
	return Vector2.INF


func _world_to_screen(world: Vector2) -> Vector2:
	return (world - camera_pos) * zoom + get_viewport_rect().size * 0.5


func _screen_to_world(screen: Vector2) -> Vector2:
	return (screen - get_viewport_rect().size * 0.5) / zoom + camera_pos


func _world_rect(rect: Rect2) -> Rect2:
	return Rect2(_world_to_screen(rect.position), rect.size * zoom)


func _resource_color(kind: String) -> Color:
	match kind:
		"wood":
			return Color(0.18, 0.40, 0.18)
		"food":
			return Color(0.72, 0.22, 0.18)
		"stone":
			return Color(0.56, 0.56, 0.55)
		"gold":
			return Color(0.95, 0.72, 0.18)
	return Color.WHITE


func _dict_size(value) -> Vector2:
	if typeof(value) == TYPE_DICTIONARY:
		return Vector2(float(value.get("x", 50)), float(value.get("y", 40)))
	return Vector2(50, 40)


func _display_unit(unit_type: String) -> String:
	return unit_defs.get(unit_type, {}).get("display_name", unit_type.capitalize())


func _display_building(building_type: String) -> String:
	return building_defs.get(building_type, {}).get("display_name", building_type.capitalize())


func _short_building(building_type: String) -> String:
	match building_type:
		"town_center":
			return "TC"
		"barracks":
			return "BAR"
		"house":
			return "HSE"
		"lumber_camp":
			return "LUM"
		"mining_camp":
			return "MIN"
		"mill":
			return "MILL"
		"archery_range":
			return "ARCH"
		"stable":
			return "STBL"
		"market":
			return "MKT"
	return building_type.left(3).to_upper()


func _next_id() -> int:
	var id := next_id
	next_id += 1
	return id
