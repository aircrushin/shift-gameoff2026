class_name ShiftStage
extends Control

signal object_pressed(id: String)
signal notify(text: String)

const LENS_TINT := {"night":Color(0.72,0.80,0.90,1.0),"day":Color(1.0,0.96,0.86,1.0)}
const INK := Color("55545b")

var background: TextureRect
var actor: TextureRect
var props_layer: Control
var node_id := ""
var current_lens := "night"
var buttons: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	background = TextureRect.new()
	background.position = Vector2.ZERO
	background.size = Vector2(1920, 780)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	actor = TextureRect.new()
	actor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	actor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	actor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(actor)
	props_layer = Control.new()
	props_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	props_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(props_layer)

func clear_layer() -> void:
	for child in props_layer.get_children():
		props_layer.remove_child(child)
		child.queue_free()
	buttons.clear()

func setup(scene_data: Dictionary, lens: String, seen: Array, unlocked: Array) -> void:
	clear_layer()
	node_id = scene_data.get("id", "")
	current_lens = lens
	var bg_name := str(scene_data.get("background", "station"))
	background.texture = load("res://assets/backgrounds/%s.svg" % bg_name)
	background.modulate = LENS_TINT.get(lens, Color.WHITE)
	var person := "lin" if lens == "night" else "xu"
	var pose := "_sit_tired" if lens == "night" else "_stand_neutral"
	if scene_data.get("id","") == "S2":
		pose = "_sit_neutral" if lens == "night" else "_listen_neutral"
	if scene_data.get("id","") == "S3":
		pose = "_stand_neutral" if lens == "night" else "_listen_tired"
	var path := "res://assets/characters/%s%s.svg" % [person, pose]
	if not ResourceLoader.exists(path):
		path = "res://assets/characters/%s_sit_neutral.svg" % person
	actor.texture = load(path)
	actor.position = Vector2(300 if lens == "night" else 1420, 300)
	actor.size = Vector2(285, 448)
	if lens == "day":
		actor.scale = Vector2(-1, 1)
		actor.position.x += 285
	for object_data in scene_data.get("objects", []):
		if object_data.get("lens", "") != lens:
			continue
		var is_seen: bool = object_data.id in seen
		var is_open: bool = object_data.id in unlocked
		var item := TextureButton.new()
		item.texture_normal = load("res://assets/props/%s.svg" % object_data.art)
		item.position = Vector2(object_data.pos[0], object_data.pos[1])
		item.size = Vector2(object_data.size[0], object_data.size[1])
		item.ignore_texture_size = true
		item.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		item.modulate = Color(0.68,0.68,0.68,0.72) if is_seen and not is_open else (Color.WHITE if is_open else Color(0.88,0.86,0.82,0.9))
		item.tooltip_text = str(object_data.get("label", "物件")) + ("  ·  已查看" if is_seen else "")
		item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var caption := Label.new()
		caption.text = str(object_data.get("label", ""))
		caption.position = Vector2(item.position.x - 40, item.position.y + item.size.y + 2)
		caption.size = Vector2(maxf(220, item.size.x + 80), 34)
		caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size", 19)
		caption.add_theme_color_override("font_color", INK)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		props_layer.add_child(caption)
		props_layer.add_child(item)
		item.focus_entered.connect(func(): notify.emit(str(object_data.get("label",""))))
		item.pressed.connect(func(): object_pressed.emit(object_data.id))
		buttons.append(item)
