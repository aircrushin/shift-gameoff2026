extends SceneTree

func _init() -> void:
	await process_frame
	var scene = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(scene)
	await process_frame
	scene.start_new.call()
	for i in range(50):
		await process_frame
	var viewport := get_root().get_viewport()
	var image: Image = viewport.get_texture().get_image()
	image.save_png("res://artifacts/shots/story.png")
	print("CAPTURED story.png ", image.get_width(), "x", image.get_height())
	quit(0)
