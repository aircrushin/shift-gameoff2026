extends SceneTree

var failures := 0
var checks := 0

func ok(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("FAIL: ", message)

func object_by_id(model, id: String) -> Dictionary:
	for scene_data in model.story.scenes:
		for object_data in scene_data.get("objects", []):
			if object_data.id == id:
				return object_data
	for scene_data in model.story.scenes:
		for action in scene_data.get("resolutions", []):
			if action.id == id:
				return action
	return {}

func _init() -> void:
	var script = load("res://scripts/ShiftModel.gd")
	var model = script.new()
	ok(model.node_id == "S1", "entry is S1")
	ok(model.lens == "night", "starts in night lens")
	ok(model.matches({}), "empty requirements match")
	ok(not model.matches({"found_recorder":true}), "unmet requirement rejected")
	for scene_data in model.story.scenes:
		for object_data in scene_data.get("objects", []):
			ok(object_data.has("id") and object_data.has("lens"), "object shape "+str(object_data.get("id","?")))
			ok(object_data.lens in ["night","day"], "object lens valid "+str(object_data.id))
			var art_path := "res://assets/props/%s.svg" % object_data.art
			ok(ResourceLoader.exists(art_path), "art exists "+art_path)
		for action in scene_data.get("resolutions", []):
			ok(action.has("next"), "resolution next "+str(action.id))
	ok(model.objects_for_lens().size() > 0, "night objects exist")
	model.toggle_lens()
	ok(model.lens == "day", "shift to day")
	ok(model.objects_for_lens().size() > 0, "day objects exist")

	model.new_run()
	# Night: recorder, ticket, letter; day: log, receipt, postcard.
	for id in ["recorder","ticket"]:
		var object_data := object_by_id(model,id)
		ok(model.commit_object(object_data), "take "+id)
	ok(not model.commit_object(object_by_id(model,"letter_night")) == false, "letter available after ticket")
	model.toggle_lens()
	ok(model.commit_object(object_by_id(model,"log_day")), "read log")
	ok(model.commit_object(object_by_id(model,"cup_day")), "receipt available after log")
	ok(model.commit_object(object_by_id(model,"postcard_day")), "postcard after recorder+receipt")
	var first_choice := object_by_id(model,"write_clear")
	ok(model.can_resolve(first_choice), "S1 resolution unlocked")
	ok(model.commit_resolution(first_choice), "commit S1")
	ok(model.node_id == "S2" and model.lens == "night", "S2 entry resets lens")

	for id in ["rain_tape","stars"]:
		ok(model.commit_object(object_by_id(model,id)), "S1 night "+id)
	model.toggle_lens()
	for id in ["window_day","mug_day"]:
		ok(model.commit_object(object_by_id(model,id)), "S2 day "+id)
	var second_choice := object_by_id(model,"complete")
	ok(model.can_resolve(second_choice), "S2 resolution unlocked")
	ok(model.commit_resolution(second_choice), "commit S2")

	for id in ["empty_line","tape_final"]:
		ok(model.commit_object(object_by_id(model,id)), "S3 night "+id)
	model.toggle_lens()
	for id in ["pen_day","listen_final"]:
		ok(model.commit_object(object_by_id(model,id)), "S3 day "+id)
	var clear := object_by_id(model,"final_clear")
	ok(model.can_resolve(clear), "E1 unlocked")
	ok(model.commit_resolution(clear), "commit E1")
	ok(model.node_id == "E1" and model.is_ending() and model.completed, "reached E1")

	# Save / restore round trip.
	var save: Dictionary = model.serialize()
	ok(model.validate_save(save), "save validates")
	var other = script.new()
	ok(other.validate_save(save), "fresh model validates save")
	other.restore(save)
	ok(other.node_id == "E1" and other.flags == model.flags, "restore matches")
	save.flags = {}
	ok(not model.validate_save(save), "invalid save rejected")

	# Plain ending route.
	model.new_run()
	for id in ["recorder","ticket","letter_night"]:
		model.commit_object(object_by_id(model,id))
	model.toggle_lens()
	for id in ["log_day","cup_day","postcard_day"]:
		model.commit_object(object_by_id(model,id))
	model.commit_resolution(object_by_id(model,"write_clear"))
	for id in ["rain_tape","stars"]:
		model.commit_object(object_by_id(model,id))
	model.toggle_lens()
	for id in ["window_day","mug_day"]:
		model.commit_object(object_by_id(model,id))
	model.commit_resolution(object_by_id(model,"complete"))
	for id in ["empty_line"]:
		model.commit_object(object_by_id(model,id))
	model.toggle_lens()
	ok(model.commit_object(object_by_id(model,"pen_day")), "plain route pen")
	ok(model.commit_resolution(object_by_id(model,"final_plain")), "commit plain")
	ok(model.node_id == "E2", "reached E2")

	print("SHIFT TEST: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
