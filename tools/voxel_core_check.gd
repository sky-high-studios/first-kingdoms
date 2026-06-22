extends SceneTree

const VoxelCoreWorldScript := preload("res://scripts/voxel/VoxelCoreWorld.gd")
const VoxelRegistryScript := preload("res://scripts/voxel/VoxelRegistry.gd")


func _init() -> void:
	var world := VoxelCoreWorldScript.new()
	root.add_child(world)
	await process_frame

	world.stream_around(Vector3.ZERO)
	if world.loaded_chunk_count() <= 0:
		push_error("VoxelCore check failed: no chunks loaded.")
		quit(1)
		return

	var pos := Vector3i(0, 2, 0)
	world.set_block(pos, 4)
	if world.get_block(pos) != 4:
		push_error("VoxelCore check failed: set/get block mismatch.")
		quit(1)
		return

	world.remove_block(pos)
	if world.get_block(pos) != VoxelRegistryScript.AIR:
		push_error("VoxelCore check failed: remove block mismatch.")
		quit(1)
		return

	print("voxel core ok")
	quit(0)
