extends SceneTree

func _init() -> void:
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	root.size = Vector2i(1280, 720)
	for i in range(6):
		await process_frame
	var image := root.get_texture().get_image()
	image.save_png("res://captures/first-kingdoms-slice.png")
	print("captured res://captures/first-kingdoms-slice.png")
	quit()
