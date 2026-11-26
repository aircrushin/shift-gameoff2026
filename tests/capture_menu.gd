extends SceneTree

func _init() -> void:
	await process_frame
	await process_frame
	var root := Node2D.new()
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	get_root().add_child(root)
	await process_frame
	for i in range(30):
		await process_frame
	var viewport := get_root().get_viewport()
	var image: Image = viewport.get_texture().get_image()
	image.save_png("res://artifacts/shots/menu.png")
	print("CAPTURED menu.png ", image.get_width(), "x", image.get_height())
	quit(0)
