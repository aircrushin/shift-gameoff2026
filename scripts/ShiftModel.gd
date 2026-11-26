class_name ShiftModel
extends RefCounted

const CONTENT_VERSION := "shift-1.0.0"

var story: Dictionary
var scenes: Dictionary = {}
var endings: Dictionary = {}
var flags: Dictionary = {}
var node_id := "S1"
var lens := "night"
var visited: Dictionary = {}
var decisions: Array = []
var seen_objects: Array = []
var read_lenses: Array = []
var completed := false

func _init() -> void:
	story = JSON.parse_string(FileAccess.get_file_as_string("res://content/story.json"))
	if story == null:
		push_error("Unable to parse story.json")
		story = {}
	for item in story.get("scenes", []):
		scenes[item.id] = item
	for item in story.get("endings", {}).values():
		endings[item.id] = item
	new_run()

func defaults() -> Dictionary:
	var result := {}
	for scene in story.get("scenes", []):
		for object_data in scene.get("objects", []):
			for key in object_data.get("effects", {}):
				result[key] = false
		for action in scene.get("resolutions", []):
			for key in action.get("effects", {}):
				result[key] = "" if key == "final_intent" else false
	return result

func new_run() -> void:
	flags = defaults()
	node_id = story.get("entry", "S1")
	lens = "night"
	visited = {}
	decisions = []
	seen_objects = []
	read_lenses = []
	completed = false

func current() -> Dictionary:
	if scenes.has(node_id):
		return scenes[node_id]
	if endings.has(node_id):
		return endings[node_id]
	return {}

func is_ending() -> bool:
	return endings.has(node_id)

func entry_lines() -> Array:
	var scene := current()
	var lines: Dictionary = scene.get("entry_lines", {})
	var result: Array = lines.get(lens, [])
	return result.duplicate(true)

func objects_for_lens() -> Array:
	var result: Array = []
	for object_data in current().get("objects", []):
		if object_data.get("lens", "") == lens:
			result.append(object_data)
	return result

func hints_for_lens() -> Array:
	var result: Array = []
	for object_data in objects_for_lens():
		if not object_data.id in seen_objects and matches(object_data.get("requires", {})):
			result.append(object_data.get("hint", ""))
	return result

func matches(requirements: Dictionary, against: Dictionary = flags) -> bool:
	for key in requirements:
		if against.get(key) != requirements[key]:
			return false
	return true

func missing(requirements: Dictionary) -> String:
	var labels := {
		"found_ticket":"一张旧车票", "found_recorder":"夜班的录音机",
		"read_letter_night":"没寄出的信", "read_log":"交班簿上的字",
		"found_receipt":"杯底的小票", "read_postcard":"海城的明信片",
		"heard_half":"录音的后半句", "saw_wait":"他在等什么",
		"saw_marks":"窗上的水痕", "found_second_cup":"第二只杯子",
		"saw_empty_line":"空着的那一行", "left_answer":"留在磁带里的回答",
		"held_pen":"那支笔", "heard_answer":"磁带最后一句"
	}
	var parts: Array = []
	for key in requirements:
		if flags.get(key) != requirements[key]:
			parts.append(labels.get(key, key))
	return "、".join(parts)

func commit_object(object_data: Dictionary) -> bool:
	if object_data.id in seen_objects:
		return false
	if not matches(object_data.get("requires", {})):
		return false
	for key in object_data.get("effects", {}):
		flags[key] = object_data.effects[key]
	seen_objects.append(object_data.id)
	decisions.append({"node":node_id,"id":object_data.id})
	return true

func can_resolve(action: Dictionary) -> bool:
	return matches(action.get("requires", {}))

func commit_resolution(action: Dictionary) -> bool:
	if not can_resolve(action):
		return false
	for key in action.get("effects", {}):
		flags[key] = action.effects[key]
	decisions.append({"node":node_id,"id":action.id})
	var target: String = str(action.get("next", ""))
	if endings.has(target):
		node_id = target
		completed = true
	else:
		node_id = target
		lens = "night"
	return true

func mark_lens_read() -> void:
	var key := node_id + "/" + lens
	if not key in read_lenses:
		read_lenses.append(key)

func was_lens_read() -> bool:
	return (node_id + "/" + lens) in read_lenses

func toggle_lens() -> void:
	lens = "day" if lens == "night" else "night"

func serialize() -> Dictionary:
	return {
		"schema_version":1,"content_version":CONTENT_VERSION,"node_id":node_id,
		"lens":lens,"flags":flags.duplicate(true),"decisions":decisions.duplicate(true),
		"seen_objects":seen_objects.duplicate(true),"read_lenses":read_lenses.duplicate(true),
		"completed":completed
	}

func validate_save(data: Variant) -> bool:
	if not data is Dictionary or data.get("schema_version") != 1 or data.get("content_version") != CONTENT_VERSION:
		return false
	if not scenes.has(data.get("node_id","")) and not endings.has(data.get("node_id","")):
		return false
	if data.get("lens","") not in ["night","day"]:
		return false
	if not data.get("flags") is Dictionary or not matches({}, data.flags):
		return false
	for key in defaults():
		if not data.flags.has(key):
			return false
	for field in ["decisions","seen_objects","read_lenses"]:
		if not data.get(field) is Array:
			return false
	return data.get("completed") is bool

func restore(data: Dictionary) -> void:
	node_id = data.node_id
	lens = data.lens
	flags = data.flags.duplicate(true)
	decisions = data.decisions.duplicate(true)
	seen_objects = data.seen_objects.duplicate(true)
	read_lenses = data.read_lenses.duplicate(true)
	completed = data.completed
