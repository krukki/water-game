class_name Menu
extends Control
## One panel with a title and rows. Every menu in the game is this.
## A row: {text, note, price, off, picked, colour, look, do}, with turn(by) as well if left and right change it, say() and hint() instead of words that change, or {text, slider: [low, high, value, step], do}.
## A slider shows its number as a part of a hundred, or as it is where the numbers are large.

signal closed

const EDGE := Color(0.2, 0.95, 1)

static var font: Font
var column: VBoxContainer
var heading: Label
var can_close := true
## The row that was in focus before the menu was made again.
var kept := -1
## Buttons whose words change while the menu is open.
var talkers := []

static func open(parent: Node, title: String, about: String, rows: Array, close_text := "Close") -> Menu:
	var menu := Menu.new()
	menu.can_close = close_text != ""
	parent.add_child(menu)
	menu._fill(title, about, rows, close_text)
	return menu

static func the_font() -> Font:
	if font == null:
		font = load("res://art/pixel.ttf") if ResourceLoader.exists("res://art/pixel.ttf") else ThemeDB.fallback_font
	return font

func _fill(title: String, about: String, rows: Array, close_text: String) -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.0, 0.04, 0.55)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shade)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(middle)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 0)
	panel.add_theme_stylebox_override("panel", _art("ui_panel", 20, 32))
	middle.add_child(panel)
	var whole := VBoxContainer.new()
	whole.add_theme_constant_override("separation", 10)
	panel.add_child(whole)
	heading = _label(title, 32, Color(1, 0.3, 0.65))
	whole.add_child(heading)
	if about:
		whole.add_child(_label(about, 16, Color(0.72, 0.82, 0.85)))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	whole.add_child(scroll)
	column = VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	scroll.add_child(column)
	var first: Control = null
	for row in rows:
		var made := _row(row)
		column.add_child(made)
		if first == null and made is Button and not made.disabled:
			first = made
	if close_text:
		var button := _button({text = close_text})
		button.pressed.connect(close)
		whole.add_child(button)
		if first == null:
			first = button
	# Long rows wrap, so their height is only known once they have their width.
	var fit := func(): scroll.custom_minimum_size.y = minf(column.get_combined_minimum_size().y, 470)
	column.minimum_size_changed.connect(fit)
	column.resized.connect(fit)
	fit.call()
	if first:
		first.grab_focus.call_deferred()

func _row(row: Dictionary) -> Control:
	if row.has("slider"):
		var line := HBoxContainer.new()
		var name_label := _label(row.text, 18, Color.WHITE)
		name_label.custom_minimum_size.x = 260
		name_label.size_flags_horizontal = SIZE_FILL
		line.add_child(name_label)
		var slider := HSlider.new()
		slider.min_value = row.slider[0]
		slider.max_value = row.slider[1]
		slider.step = row.slider[3] if row.slider.size() > 3 else 0.05
		slider.value = row.slider[2]
		slider.size_flags_horizontal = SIZE_EXPAND_FILL
		slider.custom_minimum_size.y = 30
		slider.value_changed.connect(row.do)
		line.add_child(slider)
		var number := _label("", 16, Color(0.6, 0.85, 0.9))
		number.autowrap_mode = TextServer.AUTOWRAP_OFF
		number.size_flags_horizontal = SIZE_FILL
		number.custom_minimum_size.x = 56
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.size_flags_vertical = SIZE_FILL
		var tell := func(value: float): number.text = str(roundi(value)) if slider.max_value > 10 else "%d%%" % roundi(value * 100)
		tell.call(slider.value)
		slider.value_changed.connect(tell)
		line.add_child(number)
		return line
	if not row.has("do"):
		return _label(row.text, 18, row.get("colour", Color(0.85, 0.9, 0.92)))
	return _button(row)

func _button(row: Dictionary) -> Button:
	var button: Button = Turner.new() if row.has("turn") else Button.new()
	var text := Lang.t(row.text)
	if row.get("picked", false):
		text = "> " + text
	if row.has("price"):
		text += "   [%d]" % row.price
	if row.get("note", ""):
		text += "\n" + Lang.t(row.note)
	button.text = text
	if row.has("say"):
		talkers.append([button, row])
		_talk(button, row)
	if row.has("turn"):
		button.turned = row.turn
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(620, 40)
	button.disabled = row.get("off", false)
	button.add_theme_font_override("font", the_font())
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", EDGE if row.get("picked", false) else (row.get("colour", Color.TRANSPARENT) if row.get("colour", Color.TRANSPARENT).a > 0 else Color(0.92, 0.96, 0.97)))
	button.add_theme_color_override("font_disabled_color", Color(0.45, 0.52, 0.55))
	button.add_theme_color_override("font_hover_color", Color(0.6, 1, 1))
	button.add_theme_color_override("font_focus_color", Color(0.6, 1, 1) if not row.get("picked", false) else EDGE)
	for state in ["normal", "hover", "focus", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, _art({normal = "ui_button", disabled = "ui_button_off"}.get(state, "ui_button_hot"), 8, 11))
	if row.has("look"):
		button.focus_entered.connect(row.look)
		button.mouse_entered.connect(row.look)
	if row.has("do"):
		button.pressed.connect(func():
			Sfx.play("ui")
			row.do.call())
	return button

func _talk(button: Button, row: Dictionary) -> void:
	button.text = row.say.call() + ("\n" + row.hint.call() if row.hint.is_valid() else "")

## Something has changed that the rows talk about.
func refresh() -> void:
	for each in talkers:
		_talk(each[0], each[1])

## One of the panel pictures, stretched without stretching its edges.
static func _art(name: String, edge: int, space: int) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = Paint.picture(name)
	style.set_texture_margin_all(edge)
	style.set_content_margin_all(space)
	return style

static func _label(text: String, size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = Lang.t(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_font_override("font", the_font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	return label

## Words that must stay readable on top of the world.
static func outlined(label: Label) -> Label:
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.1))
	return label

## Which row the keyboard is on, or -1.
func row_in_focus() -> int:
	for row in column.get_children():
		if row.has_focus():
			return row.get_index()
	return -1

func keep(row: int) -> void:
	if row >= 0 and row < column.get_child_count() and column.get_child(row) is Button and not column.get_child(row).disabled:
		kept = row
		column.get_child(row).grab_focus.call_deferred()

## Makes room for what is behind the menu.
func to_the_left(wide := 590.0) -> void:
	get_child(0).color.a = 0
	get_child(1).anchor_right = 0.5
	get_child(1).get_child(0).custom_minimum_size.x = wide
	var whole := column.get_parent().get_parent()
	for each in column.get_children() + whole.get_children():
		each.custom_minimum_size.x = wide - 64

func close() -> void:
	Sfx.play("ui")
	queue_free()
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if can_close and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

## A row that left and right go through, one step at a time.
class Turner extends Button:
	var turned: Callable

	func _gui_input(event: InputEvent) -> void:
		for way in [["ui_left", -1], ["ui_right", 1]]:
			if event.is_action_pressed(way[0], true):
				accept_event()
				turned.call(way[1])
				return
