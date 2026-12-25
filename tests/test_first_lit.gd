extends SceneTree

## What must be true with nothing holding the focus (first_lit.gd): the
## first d-pad, arrow or stick press lights the first press of the place on
## top and walks no further, the next walking on from it; with a pop-up
## raised it lights one of the pop-up's, never one under it, though the
## pop-up was raised before what it holds was built; a press the reader is
## on is walked from as ever; Tab, Enter and a pad's A light nothing here;
## and an app hidden, or a place with nothing to light, leaves the press.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_first_lit.gd

const ChimeApp := preload("res://addons/gd_chime/chime_app.gd")
const Verdict := preload("res://tests/verdict.gd")
const Actions := preload("res://addons/gd_chime/actions.gd")
const Desc := preload("res://addons/gd_chime/components/primitives/desc.gd")
const Bound := preload("res://addons/gd_chime/components/primitives/bound.gd")
const Driver := preload("res://addons/gd_chime/driver.gd")
const Chimes := preload("res://addons/gd_chime/chimes.gd")
const Sheet := preload("res://addons/gd_chime/components/recipes/sheet.gd")

const GOES := &"goes"
const PLAIN := &"plain 1"


## Home, three presses down it and a pop-up of two; and bare, which has nothing to press.
class Three extends ChimeApp:
	func declare(register: Actions) -> void:
		register.declare_all({GOES: ["go"]})

	func describe() -> Desc:
		var plain := ui.pop_up(&"plain", func(_which: Bound) -> Desc: return Sheet.over(ui, [ui.button(GOES, {goes_to = &"bare"}).named(&"in_it"), Sheet.close(ui)], &"Confirm"))
		var presses: Array = [&"one", &"two", &"three"].map(func(named: StringName) -> Desc: return ui.button(GOES, {goes_to = &"bare"}).named(named))
		return ui.app(&"app", [ui.screen(&"home", [ui.column(presses), plain]), ui.screen(&"bare", [ui.text("Nothing here")])])


## A node of the host's, counting the ways pressed that reach it untaken.
class Host extends Node:
	var ways: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_down"):
			ways += 1


var _verdict := Verdict.new()


func _init() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	await process_frame
	await _verdict.states(_each_way_of_pressing_lights_the_first_press_and_the_next_walks_on)
	await _verdict.states(_with_a_pop_up_raised_one_of_its_own_is_lit)
	await _verdict.states(_nothing_else_lights_it_and_a_press_held_is_walked_from)
	await _verdict.states(_an_app_hidden_or_with_nothing_to_light_leaves_the_press)
	quit(_verdict.deliver(get_script()))


func _settled() -> void:
	# a few frames, since a settling is done in the driver's step of the next one
	for frame: int in 3:
		await process_frame


## The app standing with nothing lit, as when what was lit has let go of the focus.
func _standing() -> Three:
	var app := Three.new()
	app.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.reads_dpi = func() -> int: return 72
	root.add_child(app)
	await _settled()
	await _unlit(app)
	return app


func _unlit(app: Three) -> void:
	if _on(app) != null:
		_on(app).release_focus()
	await _settled()


func _on(app: Three) -> Control:
	return app.viewport.gui_get_focus_owner()


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	return event


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	return event


## The event down and then up, as a machine sends it.
func _press(event: InputEvent) -> void:
	# down, then up
	for down: bool in [true, false]:
		var sent: InputEvent = event.duplicate()
		if sent is InputEventJoypadMotion:
			sent.axis_value = sent.axis_value if down else 0.0
		else:
			sent.pressed = down
		Input.parse_input_event(sent)
		await _settled()


func _each_way_of_pressing_lights_the_first_press_and_the_next_walks_on() -> void:
	var app := await _standing()
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_Y
	stick.axis_value = 1.0
	# the d-pad, the arrows and the stick, each from nothing lit
	for way: InputEvent in [_pad(JOY_BUTTON_DPAD_DOWN), _pad(JOY_BUTTON_DPAD_UP), _key(KEY_DOWN), _key(KEY_LEFT), stick]:
		await _unlit(app)
		_verdict.check(_on(app) == null, "nothing is lit")
		await _press(way)
		_verdict.check(_on(app) == app.ui.node_named(&"one"), "%s lights the first press: %s" % [way.as_text(), _on(app)])
	await _press(_pad(JOY_BUTTON_DPAD_DOWN))
	_verdict.check(_on(app) == app.ui.node_named(&"two"), "and the next press walks on: %s" % [_on(app)])
	app.free()


func _with_a_pop_up_raised_one_of_its_own_is_lit() -> void:
	var app := await _standing()
	app.commands.dispatch(Chimes.GLOBAL, Driver.GO, {"place": PLAIN})
	await _settled()
	var pop_up: Node = app.driver.index.place_named(PLAIN)
	_verdict.check(app.driver.get_top() == [PLAIN], "the pop-up is up: %s" % [app.driver.get_top()])
	await _press(_pad(JOY_BUTTON_DPAD_DOWN))
	_verdict.check(_on(app) != null and pop_up.is_ancestor_of(_on(app)), "raised, the d-pad is on a press of its own: %s" % [_on(app)])
	await _unlit(app)
	await _press(_pad(JOY_BUTTON_DPAD_DOWN))
	_verdict.check(_on(app) != null and pop_up.is_ancestor_of(_on(app)), "and from nothing lit, never on one under it: %s" % [_on(app)])
	app.free()


func _nothing_else_lights_it_and_a_press_held_is_walked_from() -> void:
	var app := await _standing()
	# what presses, and does not walk
	for other: InputEvent in [_pad(JOY_BUTTON_A), _key(KEY_ENTER), _key(KEY_K)]:
		await _press(other)
		_verdict.check(_on(app) == null, "%s lights nothing: %s" % [other.as_text(), _on(app)])
	(app.ui.node_named(&"two") as Control).grab_focus()
	await _press(_pad(JOY_BUTTON_DPAD_DOWN))
	_verdict.check(_on(app) == app.ui.node_named(&"three"), "from a press held, the way goes on from it: %s" % [_on(app)])
	app.free()


func _an_app_hidden_or_with_nothing_to_light_leaves_the_press() -> void:
	var app := await _standing()
	var host := Host.new()
	root.add_child(host)
	app.visible = false
	await _press(_pad(JOY_BUTTON_DPAD_DOWN))
	_verdict.check(_on(app) == null and host.ways == 1, "hidden, it lights nothing and the host hears the press: %s %d" % [_on(app), host.ways])
	app.visible = true
	app.commands.dispatch(Chimes.GLOBAL, Driver.GO, {"place": &"bare"})
	await _settled()
	await _press(_pad(JOY_BUTTON_DPAD_DOWN))
	_verdict.check(_on(app) == null and host.ways == 2, "with nothing to light the press goes on untaken: %s %d" % [_on(app), host.ways])
	host.free()
	app.free()
