class_name AccessibleMenuExample
extends Control
## Accessible menu — educational example.
##
## Three rules for screen reader support in Godot:
##   1. focus_mode = FOCUS_ALL → keyboard can reach the control.
##   2. TTS.speak() on focus_entered → announces the control.
##   3. TTS.speak() on scene enter → orients the user.
##
## Navigation: Up/Down = move, Enter = select, Escape = quit.
## Ctrl+Shift+F12 = toggle low-processor mode (prevents NVDA freezes).


var _buttons: Array[Button] = []
var _focus_index: int = 0


func _ready() -> void:
	# Low-processor mode: Godot only redraws on input.
	# Without this, NVDA rescans the accessibility tree every
	# frame and freezes for 2-3 seconds.
	OS.low_processor_usage_mode = true
	set_anchors_preset(PRESET_FULL_RECT)
	_build_ui()
	_setup_focus_neighbors()


# ── UI construction ──────────────────────────────────────────────────────────

func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	center.add_child(vbox)

	var title := Label.new()
	title.text = "Kingdom Conquest"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	# text = what the user sees. tooltip_text = what TTS announces.
	_add_button(vbox, "New Game",
			"Starts a new game.", _on_new_game)
	_add_button(vbox, "Load Game",
			"Loads a saved game.", _on_load_game)
	_add_button(vbox, "Options",
			"Adjusts game settings.", _on_options)
	_add_button(vbox, "Quit",
			"Closes the game.", _on_quit)


func _add_button(
		parent: Control,
		label: String,
		description: String,
		callback: Callable) -> void:

	var button := Button.new()
	button.text = label
	button.tooltip_text = description
	button.custom_minimum_size = Vector2(300, 50)

	# RULE 1 — Without this, keyboard cannot reach the button.
	button.focus_mode = Control.FOCUS_ALL

	# RULE 2 — Announce via TTS when the button gets focus.
	# interrupt=true cancels any ongoing speech.
	var idx: int = _buttons.size()
	button.focus_entered.connect(func() -> void:
		_focus_index = idx
		TTS.speak(button.tooltip_text, true)
	)

	button.pressed.connect(callback)
	parent.add_child(button)
	_buttons.append(button)


# ── Keyboard navigation ─────────────────────────────────────────────────────

## Links Up/Down focus in a circular loop across buttons.
func _setup_focus_neighbors() -> void:
	for i: int in _buttons.size():
		var prev_i: int = (i - 1) % _buttons.size()
		var next_i: int = (i + 1) % _buttons.size()
		_buttons[i].focus_neighbor_top = \
				_buttons[prev_i].get_path()
		_buttons[i].focus_neighbor_bottom = \
				_buttons[next_i].get_path()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return

	match event.keycode:
		KEY_UP:
			_move_focus(-1)
			get_viewport().set_input_as_handled()
		KEY_DOWN:
			_move_focus(1)
			get_viewport().set_input_as_handled()
		KEY_ENTER:
			_select_current()
			get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			_close_menu()
			get_viewport().set_input_as_handled()
		KEY_F12 when event.ctrl_pressed and event.shift_pressed:
			_toggle_low_processor_mode()
			get_viewport().set_input_as_handled()


## Ctrl+Shift+F12: toggles low-processor mode on/off.
## Useful when animations need continuous redrawing.
func _toggle_low_processor_mode() -> void:
	OS.low_processor_usage_mode = not OS.low_processor_usage_mode
	var state := "enabled" if OS.low_processor_usage_mode \
			else "disabled"
	TTS.speak("Accessibility mode " + state + ".", true)


## Moves focus. grab_focus() triggers focus_entered → TTS.
func _move_focus(direction: int) -> void:
	if _buttons.is_empty():
		return
	_focus_index = (_focus_index + direction) % _buttons.size()
	_buttons[_focus_index].grab_focus()


## Announces the selection and fires the button's action.
func _select_current() -> void:
	if _buttons.is_empty():
		return
	var btn: Button = _buttons[_focus_index]
	TTS.speak("Selected: " + btn.text, true)
	btn.pressed.emit()


## Announces "Exiting" and quits. The delay lets TTS finish
## speaking before the process ends.
func _close_menu() -> void:
	TTS.speak("Exiting.", true)
	await get_tree().create_timer(0.8).timeout
	get_tree().quit()


# ── Scene enter ──────────────────────────────────────────────────────────────

func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED:
		return
	if not is_visible():
		return

	# RULE 3 — On enter, announce where we are
	# and focus the first button.
	var first_button := _find_first_focusable(self)
	if first_button:
		first_button.grab_focus()

	TTS.speak("Main menu. Kingdom Conquest.", true)


func _find_first_focusable(node: Node) -> Control:
	for child in node.get_children():
		if child is Control \
				and child.focus_mode == Control.FOCUS_ALL:
			return child
		var found := _find_first_focusable(child)
		if found:
			return found
	return null


# ── Callbacks ────────────────────────────────────────────────────────────────

func _on_new_game() -> void:
	TTS.speak("Starting new game.", true)


func _on_load_game() -> void:
	TTS.speak("Loading game.", true)


func _on_options() -> void:
	TTS.speak("Opening options.", true)


func _on_quit() -> void:
	get_tree().quit()
