extends Control

const ModelScript = preload("res://scripts/ShiftModel.gd")
const StageScript = preload("res://scripts/ShiftStage.gd")

const INK := Color("55545b")
const PAPER := Color("f5f1e8")
const NIGHT := Color("8fa6bd")
const DAY := Color("c2a678")
const BAR_H := 76.0
const DIALOGUE_TOP := 828.0

var model: ShiftModel
var stage: ShiftStage
var ui: Control
var modal: Control
var modal_focus: Control
var dialogue: RichTextLabel
var speaker_label: Label
var advance_button: Button
var toast: Label
var font: Font
var serif: Font
var theme_res := Theme.new()
var font_scale := 1.0
var reduce_motion := false
var screen := "menu"
var phase := "lines"
var lines: Array = []
var line_index := 0
var chars_visible := 0.0
var pending_response: Array = []
var pending_next := ""
var choice_buttons: Array = []
var toast_time := 0.0
var settings := {"font_scale":1.0,"reduce_motion":false,"master":80.0}
var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

func _ready() -> void:
	DisplayServer.window_set_min_size(Vector2i(960,540))
	font = load("res://assets/fonts/NotoSansCJKsc-Regular.otf")
	serif = font
	build_theme()
	model = ModelScript.new()
	stage = StageScript.new()
	stage.position = Vector2(0, BAR_H)
	add_child(stage)
	stage.object_pressed.connect(on_object)
	stage.notify.connect(show_toast)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	toast = Label.new()
	toast.position = Vector2(460, 790)
	toast.size = Vector2(1000, 48)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_size_override("font_size", 22)
	toast.add_theme_color_override("font_color", INK)
	toast.add_theme_stylebox_override("normal", box(Color("fffcf5"), Color("c9c0af")))
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.hide()
	add_child(toast)
	music_player = AudioStreamPlayer.new()
	ambience_player = AudioStreamPlayer.new()
	sfx_player = AudioStreamPlayer.new()
	add_child(music_player)
	add_child(ambience_player)
	add_child(sfx_player)
	load_settings()
	apply_settings()
	show_menu()
	get_tree().auto_accept_quit = false

func build_theme() -> void:
	theme_res.default_font = font
	theme_res.default_font_size = 28
	theme_res.set_color("font_color","Label",INK)
	theme_res.set_color("default_color","RichTextLabel",INK)
	theme_res.set_color("font_shadow_color","Label",Color(1,1,1,0.6))
	theme_res.set_constant("shadow_offset_x","Label",0)
	theme_res.set_constant("shadow_offset_y","Label",1)
	for state_name in ["normal","hover","pressed","focus","disabled"]:
		var fill := PAPER
		var border := Color("a9aa9d")
		if state_name == "hover": fill = Color("e3e6da")
		elif state_name == "pressed": fill = Color("d5dccd")
		elif state_name == "focus": border = INK
		theme_res.set_stylebox(state_name,"Button",box(fill,border,3 if state_name=="focus" else 1))
		theme_res.set_color("font_"+state_name+"_color","Button",INK)
	theme_res.set_color("font_color","Button",INK)
	theme_res.set_stylebox("panel","Panel",box(PAPER,Color("bcb6a7")))
	theme = theme_res

func box(color: Color, border: Color = Color(0,0,0,0), thickness: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(6)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	return style

func wipe_ui() -> void:
	choice_buttons.clear()
	dialogue = null
	advance_button = null
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()

func label(text: String, pos: Vector2, size: Vector2, px: int = 28, parent: Node = null, title: bool = false) -> Label:
	var item := Label.new()
	item.text = text
	item.position = pos
	item.size = size
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", px)
	if title:
		item.add_theme_font_override("font", serif)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(ui if parent == null else parent).add_child(item)
	return item

func button(text: String, pos: Vector2, size: Vector2, fn: Callable, parent: Node = null, px: int = 24) -> Button:
	var item := Button.new()
	item.text = text
	item.position = pos
	item.size = size
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", px)
	item.pressed.connect(func(): play_sfx("click"); fn.call())
	(ui if parent == null else parent).add_child(item)
	return item

func rule(pos: Vector2, size: Vector2, color: Color = Color("cec7b8"), parent: Node = null) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = pos
	rect.size = size
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(ui if parent == null else parent).add_child(rect)
	return rect

func play_sfx(name: String) -> void:
	var path := "res://assets/audio/%s.wav" % name
	if ResourceLoader.exists(path):
		sfx_player.stream = load(path)
		sfx_player.volume_db = linear_to_db(clampf(settings.master/100.0,0,1)*0.55)
		sfx_player.play()

func play_audio(scene_id: String) -> void:
	var music := "first" if scene_id == "S1" else ("distance" if scene_id == "S2" else "sync")
	if model.is_ending(): music = "part"
	var amb := "rain" if scene_id in ["S1","S2"] else "river"
	var mpath := "res://assets/audio/%s.ogg" % music
	var apath := "res://assets/audio/%s.ogg" % amb
	if ResourceLoader.exists(mpath) and music_player.stream == null:
		music_player.stream = load(mpath)
		music_player.volume_db = linear_to_db(clampf(settings.master/100.0,0,1)*0.28)
		music_player.play()
	if ResourceLoader.exists(apath) and ambience_player.stream == null:
		ambience_player.stream = load(apath)
		ambience_player.volume_db = linear_to_db(clampf(settings.master/100.0,0,1)*0.22)
		ambience_player.play()

func show_menu() -> void:
	screen = "menu"
	close_modal()
	wipe_ui()
	stage.setup({"id":"MENU","background":"riverside"},"night",[],[])
	stage.position = Vector2(620, 120)
	stage.scale = Vector2(0.68,0.68)
	label("夜班",Vector2(150,190),Vector2(500,180),126,null,true)
	label("SHIFT  ·  一次换班，两种真相",Vector2(155,375),Vector2(690,50),25)
	rule(Vector2(158,446),Vector2(110,3),Color("c58f68"))
	label("GAME OFF 2026  ·  THEME: SHIFT",Vector2(158,470),Vector2(600,32),17)
	var start := button("开始故事",Vector2(155,530),Vector2(340,70),start_new)
	start.add_theme_stylebox_override("normal",box(Color("6f746b"),Color("6f746b")))
	start.add_theme_color_override("font_color",PAPER)
	if save_exists():
		button("继续故事",Vector2(155,617),Vector2(340,66),continue_game)
	button("玩法与制作",Vector2(155,710),Vector2(340,60),show_about,null,22)
	button("设置",Vector2(155,790),Vector2(340,60),show_settings,null,22)
	label("Shift 切换视角　·　鼠标或键盘都可以完成故事",Vector2(158,930),Vector2(800,38),19)
	start.grab_focus()

func start_new() -> void:
	model.new_run()
	screen = "story"
	phase = "lines"
	lines = model.story.get("prologues",[]).duplicate(true)
	line_index = 0
	auto_save()
	enter_prologue()

func continue_game() -> void:
	var data: Variant = read_save()
	if not model.validate_save(data):
		show_message("暂时无法读取存档。","存档可能来自旧版本或已损坏，请开始新故事。")
		return
	model.restore(data)
	screen = "story"
	if model.is_ending():
		show_ending()
		return
	phase = "explore"
	render_story()

func enter_prologue() -> void:
	screen = "story"
	model.mark_lens_read()
	render_story()

func enter_scene() -> void:
	model.mark_lens_read()
	play_audio(model.node_id)
	phase = "lines"
	lines = model.entry_lines()
	line_index = 0
	render_story()
	auto_save()

func render_story() -> void:
	wipe_ui()
	if screen != "story": return
	var scene_data := model.current()
	if model.is_ending():
		show_ending()
		return
	top_bar(scene_data)
	stage.position = Vector2.ZERO
	stage.scale = Vector2.ONE
	var unlocked: Array = []
	for object_data in model.objects_for_lens():
		if model.matches(object_data.get("requires",{})):
			unlocked.append(object_data.id)
	stage.setup(scene_data, model.lens, model.seen_objects, unlocked)
	if phase == "lines":
		render_lines()
	elif phase == "response":
		render_response()
	else:
		render_explore()

func top_bar(scene_data: Dictionary) -> void:
	var bar := Panel.new()
	bar.position = Vector2.ZERO
	bar.size = Vector2(1920, BAR_H)
	var style := box(PAPER, Color("d6d0c2"), 0)
	style.set_corner_radius_all(0)
	bar.add_theme_stylebox_override("panel", style)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(bar)
	label("夜班",Vector2(60,14),Vector2(150,50),30,bar,true)
	var chapter := str(scene_data.get("title",""))
	label(chapter,Vector2(210,21),Vector2(660,40),23,bar)
	var lens_name := "夜班 · 林" if model.lens == "night" else "早班 · 许"
	var lens_color := NIGHT if model.lens == "night" else DAY
	var chip := label("视角："+lens_name,Vector2(940,21),Vector2(310,40),22,bar)
	chip.add_theme_color_override("font_color", lens_color)
	button("Shift 切换视角",Vector2(1270,13),Vector2(230,50),shift_lens,bar,21)
	button("线索",Vector2(1515,13),Vector2(120,50),show_clues,bar,21)
	button("暂停  Esc",Vector2(1650,13),Vector2(210,50),show_pause,bar,21)

func render_lines() -> void:
	if line_index >= lines.size():
		phase = "response" if not pending_response.is_empty() else "explore"
		if phase == "response":
			lines = pending_response
			line_index = 0
			pending_response = []
			render_story()
			return
		render_story()
		return
	var current_line: Dictionary = lines[line_index]
	var frame := Panel.new()
	frame.position = Vector2(154,DIALOGUE_TOP)
	frame.size = Vector2(1612,190)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel",dialogue_box(Color("fffcf5"),Color("c9c0af")))
	ui.add_child(frame)
	speaker_label = label(str(current_line.get("speaker","旁白")),Vector2(180,DIALOGUE_TOP+14),Vector2(280,44),26,null,true)
	speaker_label.add_theme_color_override("font_color", NIGHT if model.lens=="night" else DAY)
	dialogue = RichTextLabel.new()
	dialogue.position = Vector2(470,DIALOGUE_TOP+18)
	dialogue.size = Vector2(1240,156)
	dialogue.add_theme_font_size_override("normal_font_size", int(33*font_scale))
	dialogue.add_theme_constant_override("line_separation", 10)
	dialogue.text = str(current_line.get("text",""))
	dialogue.scroll_active = true
	dialogue.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(dialogue)
	chars_visible = 0.0 if settings.reduce_motion == false and font_scale > 0 else dialogue.text.length()
	dialogue.visible_characters = int(chars_visible)
	advance_button = button("继续  →",Vector2(1500,1024),Vector2(250,48),advance)
	advance_button.tooltip_text = "Space / Enter"

func dialogue_box(color: Color, border: Color) -> StyleBoxFlat:
	var style := box(color,border,1)
	style.set_corner_radius_all(20)
	style.content_margin_left = 24
	style.content_margin_right = 24
	return style

func render_response() -> void:
	render_lines()

func render_explore() -> void:
	var frame := Panel.new()
	frame.position = Vector2(154,DIALOGUE_TOP)
	frame.size = Vector2(1612,190)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel",dialogue_box(Color("fffcf5"),Color("c9c0af")))
	ui.add_child(frame)
	var hint := model.hints_for_lens()
	label("观察画面",Vector2(178,DIALOGUE_TOP+14),Vector2(260,40),23,null,true)
	var clue := "同一张桌子，在两个人眼里并不一样。按 Shift 看看另一半。"
	if not hint.is_empty():
		clue = hint[0]
	label(clue,Vector2(178,DIALOGUE_TOP+62),Vector2(1220,84),int(24*font_scale))
	button("查看线索",Vector2(1520,1024),Vector2(220,48),show_clues,null,21)
	var actions: Array = model.current().get("resolutions",[])
	if not actions.is_empty():
		var start_x := 178.0
		var width := 1160.0/maxi(1,actions.size())
		for i in range(actions.size()):
			var action: Dictionary = actions[i]
			var open := model.can_resolve(action)
			var b := button(("%02d  " % (i+1))+str(action.label),Vector2(start_x+i*(width+12),DIALOGUE_TOP+134),Vector2(width,52),func(): choose(action),null,int(20*font_scale))
			if not open:
				b.disabled = true
				b.tooltip_text = "还需要：" + model.missing(action.get("requires",{}))
			choice_buttons.append(b)
			b.grab_focus()

func advance() -> void:
	if modal != null or screen != "story" or phase not in ["lines","response"]:
		return
	if dialogue != null and dialogue.visible_characters >= 0 and dialogue.visible_characters < dialogue.text.length():
		dialogue.visible_characters = dialogue.text.length()
		return
	if line_index < lines.size()-1:
		line_index += 1
		render_story()
		return
	if phase == "lines":
		if model.entry_lines().is_empty() and not model.is_ending():
			phase = "explore"
		else:
			phase = "explore"
		render_story()
	elif phase == "response":
		var next := pending_next
		pending_next = ""
		lines = []
		if not next.is_empty():
			model.node_id = next
			if model.is_ending():
				show_ending()
			else:
				enter_scene()
		else:
			phase = "explore"
			render_story()

func on_object(id: String) -> void:
	if screen != "story" or phase != "explore" or modal != null:
		return
	for object_data in model.objects_for_lens():
		if object_data.id != id: continue
		if not model.matches(object_data.get("requires",{})):
			show_message("还看不懂", "先看看别处。这里需要：" + model.missing(object_data.get("requires",{})))
			return
		var already := id in model.seen_objects
		if not already:
			model.commit_object(object_data)
			play_sfx("page")
			auto_save()
		pending_response = object_data.get("response",[]).duplicate(true)
		pending_next = ""
		lines = pending_response
		line_index = 0
		phase = "response"
		render_story()
		return

func choose(action: Dictionary) -> void:
	if screen != "story" or phase != "explore" or modal != null: return
	if not model.can_resolve(action):
		show_message("还写不下去", "需要：" + model.missing(action.get("requires",{})))
		return
	var target := str(action.get("next",""))
	model.commit_resolution(action)
	pending_response = action.get("response",[]).duplicate(true)
	pending_next = target
	lines = pending_response
	line_index = 0
	phase = "response"
	play_sfx("confirm")
	auto_save()
	render_story()

func shift_lens() -> void:
	if screen != "story" or modal != null: return
	if phase == "lines" or phase == "response":
		show_toast("先把这句话读完，再换视角。")
		return
	model.toggle_lens()
	play_sfx("chime")
	var was_read := model.was_lens_read()
	if not was_read:
		enter_scene()
	else:
		phase = "explore"
		render_story()
		auto_save()

func show_ending() -> void:
	screen = "ending"
	close_modal()
	wipe_ui()
	var ending := model.current()
	stage.position = Vector2(620, 140)
	stage.scale = Vector2(0.68,0.68)
	stage.setup({"id":ending.get("id","E1"),"background":ending.get("background","riverside")},model.lens,[],[])
	label(ending.get("name","故事结束"),Vector2(150,190),Vector2(900,110),66,null,true)
	var y := 340.0
	for line in ending.get("lines",[]):
		label(str(line.get("text","")),Vector2(155,y),Vector2(1000,72),int(26*font_scale))
		y += 96
	button("回到主菜单",Vector2(155,760),Vector2(300,64),show_menu)
	button("从头再玩",Vector2(480,760),Vector2(300,64),start_new)
	label("GAME OFF 2026 · SHIFT",Vector2(155,930),Vector2(600,36),18)

func open_modal(title: String) -> VBoxContainer:
	close_modal()
	modal_focus = get_viewport().gui_get_focus_owner()
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(modal)
	var veil := ColorRect.new()
	veil.color = Color(0.28,0.28,0.28,0.55)
	veil.size = Vector2(1920,1080)
	modal.add_child(veil)
	var panel := Panel.new()
	panel.position = Vector2(340,130)
	panel.size = Vector2(1240,800)
	modal.add_child(panel)
	label(title,Vector2(50,30),Vector2(1000,80),42,panel,true)
	var close := button("关闭  Esc",Vector2(1000,34),Vector2(190,58),close_modal,panel,22)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(50,140)
	scroll.size = Vector2(1140,620)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var contents := VBoxContainer.new()
	contents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contents.add_theme_constant_override("separation", 20)
	scroll.add_child(contents)
	close.grab_focus()
	return contents

func paragraph(text: String, parent: Node, px: int = 25) -> Label:
	var item := label(text,Vector2.ZERO,Vector2(1050,60),int(px*font_scale),parent)
	item.custom_minimum_size.y = 50
	return item

func list_button(text: String, parent: Node, fn: Callable) -> Button:
	var item := button(text,Vector2.ZERO,Vector2(1080,72),fn,parent,int(24*font_scale))
	item.custom_minimum_size.y = 72
	return item

func close_modal() -> void:
	if modal != null:
		remove_child(modal)
		modal.queue_free()
		modal = null
	if is_instance_valid(modal_focus) and modal_focus.is_inside_tree():
		modal_focus.grab_focus()

func show_message(title: String, message: String) -> void:
	var contents := open_modal(title)
	paragraph(message,contents)
	list_button("知道了",contents,close_modal)

func show_pause() -> void:
	var contents := open_modal("暂停")
	list_button("继续故事",contents,close_modal)
	list_button("线索",contents,func(): close_modal(); show_clues())
	list_button("设置",contents,func(): close_modal(); show_settings())
	list_button("回到主菜单",contents,func(): close_modal(); show_menu())

func show_clues() -> void:
	var contents := open_modal("线索 · 两个视角")
	paragraph("夜班与早班看到的物件不同。下面记录了已经读懂的东西。",contents,23)
	for object_data in model.story.get("scenes",[]):
		for o in object_data.get("objects",[]):
			var found: bool = o.id in model.seen_objects
			paragraph(("✓ " if found else "○ ")+str(o.get("label",""))+"　（"+("夜" if o.lens=="night" else "早")+"）",contents,23)
	list_button("返回",contents,close_modal)

func show_settings() -> void:
	var contents := open_modal("设置")
	paragraph("字号",contents)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",20)
	contents.add_child(row)
	for value in [1.0,1.25,1.5]:
		var b := list_button("%d%%" % int(value*100),row,func(): font_scale = value; apply_settings(); close_modal(); show_settings())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_button("逐字显示：" + ("开" if not settings.reduce_motion else "关"),contents,func(): settings.reduce_motion = not settings.reduce_motion; apply_settings(); close_modal(); show_settings())
	paragraph("总音量  %d%%" % int(settings.master),contents,23)
	var slider := HSlider.new()
	slider.min_value = 0; slider.max_value = 100; slider.step = 5
	slider.value = settings.master
	slider.custom_minimum_size.y = 54
	slider.value_changed.connect(func(v): settings.master = v; apply_settings(); save_settings())
	contents.add_child(slider)
	list_button("返回",contents,close_modal)

func show_about() -> void:
	var contents := open_modal("玩法与制作")
	paragraph("《夜班》 SHIFT —— GitHub Game Off 2026 参赛作品",contents,30)
	paragraph("操作：Shift 在夜班与早班之间切换视角；鼠标点击物件观察，Space / Enter 继续；数字键 1–2 做决定；Esc 暂停。",contents,23)
	paragraph("同一张桌子，夜班与早班看到的东西不同。有些线索只有在另一半视角里才看得懂。",contents,23)
	paragraph("程序、剧本为本作原创；插画、音乐与音效复用自《已读》项目的自有素材，字体为 Noto Sans CJK SC（SIL OFL）。",contents,23)
	paragraph("离线运行，无账户、无广告、无数据收集、无运行时 AI。",contents,23)
	list_button("返回",contents,close_modal)

func show_toast(text: String) -> void:
	toast.text = text
	toast.show()
	toast.move_to_front()
	toast_time = 3.6

func _process(delta: float) -> void:
	if toast_time > 0:
		toast_time -= delta
		if toast_time <= 0: toast.hide()
	if screen != "story" or modal != null or phase not in ["lines","response"]: return
	if dialogue != null and is_instance_valid(dialogue) and dialogue.visible_characters >= 0 and chars_visible < dialogue.text.length():
		chars_visible += delta * 46.0
		dialogue.visible_characters = int(chars_visible)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo(): return
	if event.keycode == KEY_SHIFT:
		shift_lens()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE:
		if modal != null: close_modal()
		elif screen == "story": show_pause()
		get_viewport().set_input_as_handled()
		return
	if modal != null: return
	if screen == "story":
		if event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			advance()
			get_viewport().set_input_as_handled()
		elif phase == "explore" and event.keycode >= KEY_1 and event.keycode <= KEY_9:
			var index: int = event.keycode - KEY_1
			if index < choice_buttons.size():
				choice_buttons[index].pressed.emit()
			get_viewport().set_input_as_handled()

func apply_settings() -> void:
	font_scale = clampf(font_scale,1.0,1.5)
	reduce_motion = bool(settings.reduce_motion)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(clampf(settings.master/100.0,0,1)))
	if screen == "story":
		render_story()

func save_path() -> String:
	return "user://shift_save.json"

func save_exists() -> bool:
	return FileAccess.file_exists(save_path())

func read_save() -> Variant:
	if not save_exists(): return {}
	var text := FileAccess.get_file_as_string(save_path())
	return JSON.parse_string(text)

func auto_save() -> void:
	var file := FileAccess.open(save_path(), FileAccess.WRITE)
	if file == null: return
	file.store_string(JSON.stringify(model.serialize()))
	file.close()

func load_settings() -> void:
	var path := "user://shift_settings.json"
	if not FileAccess.file_exists(path): return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		for key in settings:
			if data.has(key) and typeof(data[key]) == typeof(settings[key]):
				settings[key] = data[key]
	font_scale = float(settings.font_scale)

func save_settings() -> void:
	settings.font_scale = font_scale
	settings.reduce_motion = reduce_motion
	var file := FileAccess.open("user://shift_settings.json", FileAccess.WRITE)
	if file == null: return
	file.store_string(JSON.stringify(settings))
	file.close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if screen == "story": auto_save()
		save_settings()
		get_tree().quit()
