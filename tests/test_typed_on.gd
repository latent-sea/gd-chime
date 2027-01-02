extends SceneTree

## What must be true of a letter typed with no line being typed into
## (typed_on.gd): where the place on top shows one line, the line takes the
## focus and every letter typed, the first among them, in order and after what
## it already holds; its page is told as of any other typing; a space is
## still the press of the button that has the focus until a letter has been
## typed; a shortcut's letter is the shortcut's; a letter with Ctrl held goes
## nowhere; with a pop-up up it is the pop-up's line and never one under it;
## with two lines, or none, or with the app hidden, nothing takes it; a line
## that holds all it may takes nothing and the letter goes no further; over a
## number, the digits take its place; and a page arrived at does not itself put
## the focus in its line.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_typed_on.gd

const ChimeApp := preload("res://addons/gd_chime/chime_app.gd")
const Verdict := preload("res://tests/verdict.gd")
const Actions := preload("res://addons/gd_chime/actions.gd")
const Desc := preload("res://addons/gd_chime/components/primitives/desc.gd")
const Bound := preload("res://addons/gd_chime/components/primitives/bound.gd")
const Driver := preload("res://addons/gd_chime/driver.gd")
const Chimes := preload("res://addons/gd_chime/chimes.gd")
const Controller := preload("res://addons/gd_chime/controller.gd")
const Phrase := preload("res://addons/gd_chime/phrase.gd")
const Sheet := preload("res://addons/gd_chime/components/recipes/sheet.gd")

const PRESSES := &"presses"
const TYPES := &"types"
const SHORT := &"short"
const ASKS := &"asks 1"


## What the page was told: each press, each line as it was typed, and each shortcut.
class Told extends Controller:
	var pressed := 0
	var lines: Array = []
	var short := 0

	func answers() -> Array[StringName]:
		return [PRESSES, TYPES, SHORT]

	func told(action: StringName, payload: Dictionary) -> Phrase:
		if action == PRESSES:
			pressed += 1
		elif action == SHORT:
			short += 1
		else:
			lines.append(payload["line"])
		return null


## One: a button, a line, a shortcut on K, and a pop-up with a line of its own. Two: two lines. Bare: none.
class Lines extends ChimeApp:
	var heard: Told

	func declare(register: Actions) -> void:
		register.declare_all({PRESSES: ["press"], TYPES: ["type"], SHORT: ["short", Actions.keys(KEY_K)]})

	func describe() -> Desc:
		heard = model(Told.new(chimes))
		var asks := ui.pop_up(&"asks", func(_which: Bound) -> Desc: return Sheet.over(ui, [_line(&"over"), Sheet.close(ui)], &"Confirm"))
		return ui.app(&"app", [ui.screen(&"one", [ui.column([ui.button(PRESSES).named(&"press"), ui.button(SHORT), _line(&"line")]), asks]),
			ui.screen(&"two", [ui.column([ui.button(PRESSES).named(&"other"), _line(&"first"), _line(&"second")])]), ui.screen(&"bare", [ui.column([ui.button(PRESSES).named(&"alone")])])])

	func _line(named: StringName) -> Desc:
		return ui.field(TYPES, &"", {"changes": TYPES}).named(named)


var _verdict := Verdict.new()


func _init() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	await process_frame
	await _verdict.states(_letters_typed_at_a_page_go_to_its_line)
	await _verdict.states(_a_space_a_shortcut_and_ctrl_are_left_alone)
	await _verdict.states(_a_pop_ups_line_is_the_one_typed_into)
	await _verdict.states(_a_full_line_ends_it_and_a_number_is_typed_anew)
	await _verdict.states(_two_lines_none_and_an_app_hidden_take_nothing)
	quit(_verdict.deliver(get_script()))


func _settled() -> void:
	# a few frames, since a settling is done in the driver's step of the next one
	for frame: int in 3:
		await process_frame


func _standing(at: StringName, on: StringName) -> Lines:
	var app := Lines.new()
	app.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.reads_dpi = func() -> int: return 72
	root.add_child(app)
	await _settled()
	if at != &"one":
		app.commands.dispatch(Chimes.GLOBAL, Driver.GO, {"place": at})
		await _settled()
	(app.ui.node_named(on) as Control).grab_focus()
	await _settled()
	return app


func _line_of(app: Lines, named: StringName) -> LineEdit:
	return app.ui.node_named(named).find_children("*", "LineEdit", true, false)[0]


## One letter as a keyboard sends it, down and then up.
func _letter(letter: String, ctrl := false) -> void:
	# down, then up
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_SPACE if letter == " " else OS.find_keycode_from_string(letter.to_upper())
		event.physical_keycode = event.keycode
		event.unicode = letter.unicode_at(0) if down else 0
		event.ctrl_pressed = ctrl
		event.pressed = down
		Input.parse_input_event(event)


func _typed(words: String) -> void:
	# every letter within the one frame, as a slow machine hears quick hands
	for letter: String in words:
		_letter(letter)
	await _settled()


func _letters_typed_at_a_page_go_to_its_line() -> void:
	var app := await _standing(&"one", &"press")
	var line := _line_of(app, &"line")
	_verdict.check(not line.has_focus(), "the page arrived at leaves the focus off its line")
	await _typed("Walk Buyer")
	_verdict.check(line.text == "Walk Buyer" and line.has_focus(), "every letter is the line's, the first too, in order: '%s'" % line.text)
	_verdict.check(app.heard.pressed == 0 and app.heard.lines.back() == "Walk Buyer", "the page is told what the line holds, and nothing is pressed: %s, %d" % [app.heard.lines, app.heard.pressed])
	(app.ui.node_named(&"press") as Control).grab_focus()
	await _typed("s")
	_verdict.check(line.text == "Walk Buyers", "typed at again, it goes on from where the line ends: '%s'" % line.text)
	app.free()


func _a_space_a_shortcut_and_ctrl_are_left_alone() -> void:
	var app := await _standing(&"one", &"press")
	var line := _line_of(app, &"line")
	await _typed(" ")
	_verdict.check(app.heard.pressed == 1 and line.text == "", "a space presses the button that has the focus: %d, '%s'" % [app.heard.pressed, line.text])
	await _typed("k")
	_verdict.check(app.heard.short == 1 and line.text == "", "a shortcut's letter is the shortcut's: %d, '%s'" % [app.heard.short, line.text])
	_letter("a", true)
	await _settled()
	_verdict.check(line.text == "" and not line.has_focus(), "with Ctrl held it goes nowhere: '%s'" % line.text)
	app.free()


func _a_pop_ups_line_is_the_one_typed_into() -> void:
	var app := await _standing(&"one", &"press")
	app.commands.dispatch(Chimes.GLOBAL, Driver.GO, {"place": ASKS})
	await _settled()
	_verdict.check(app.driver.get_top() == [ASKS], "the pop-up is up: %s" % [app.driver.get_top()])
	if app.viewport.gui_get_focus_owner() != null:
		app.viewport.gui_get_focus_owner().release_focus()
	await _typed("12")
	var over: LineEdit = app.driver.index.place_named(ASKS).find_children("*", "LineEdit", true, false)[0]
	_verdict.check(over.text == "12" and _line_of(app, &"line").text == "", "the pop-up's line takes it, never the one under it: '%s', '%s'" % [over.text, _line_of(app, &"line").text])
	app.free()


## Hears every letter nothing took, after everything in the app has had it.
class Last extends Node:
	var heard: Array = []

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed:
			heard.append(event.unicode)


func _a_full_line_ends_it_and_a_number_is_typed_anew() -> void:
	var app := await _standing(&"one", &"press")
	var line := _line_of(app, &"line")
	var last := Last.new()
	# first among its sisters, so heard last: unhandled input goes from the last node to the first
	app.viewport.add_child(last)
	app.viewport.move_child(last, 0)
	line.text = "12345"
	line.max_length = 5
	await _typed("a")
	_verdict.check(line.text == "12345" and last.heard.is_empty(), "a full line takes nothing, and nothing else hears the letter: '%s', %s" % [line.text, last.heard])
	line.release_focus()
	line.editable = false
	await _typed("b")
	_verdict.check(last.heard == ["b".unicode_at(0)], "one the page has no line for is left for whatever else would hear it: %s" % [last.heard])
	line.editable = true
	line.max_length = 0
	line.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	(app.ui.node_named(&"press") as Control).grab_focus()
	await _typed("70")
	_verdict.check(line.text == "70", "over a number, what is typed takes its place: '%s'" % line.text)
	app.free()


func _two_lines_none_and_an_app_hidden_take_nothing() -> void:
	var two := await _standing(&"two", &"other")
	await _typed("a")
	_verdict.check(_line_of(two, &"first").text == "" and _line_of(two, &"second").text == "", "with two lines, neither takes it")
	two.free()
	var bare := await _standing(&"bare", &"alone")
	await _typed("a")
	_verdict.check((bare.ui.node_named(&"alone") as Control).has_focus() and bare.heard.lines.is_empty(), "with none, the focus stays where it was")
	bare.free()
	var hidden := await _standing(&"one", &"press")
	hidden.visible = false
	await _typed("a")
	_verdict.check(_line_of(hidden, &"line").text == "", "an app hidden hears nothing")
	hidden.free()
