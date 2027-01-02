extends Node

const Driver := preload("driver.gd")

## A letter typed with no line being typed into goes to the page's line, where
## the place on top shows just one: the line takes the focus, and the letter.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## A LINE THAT LOOKS READY MUST BE. A place lands its focus on its first
## control (kept_focus.gd), which is seldom its line, so a reader at a keyboard
## who saw a box and typed was typing at a button: nothing came of it, and a
## space pressed that button. Giving the line the focus as the place is arrived
## at would not do: it raises a phone's keyboard over the page unasked, and
## takes the arrows from who walks by them. A letter says the reader means to
## type, and only then is the line given the focus; what is typed goes where
## the line already ends, but over a number, which is typed anew.
##
## ONLY A LETTER NOTHING ELSE TAKES: it is heard after the shortcuts and Back,
## so a key that is a place's own shortcut stays one, and never with Ctrl, Alt
## or Meta held. A space is not taken, being the press of the button that has
## the focus. NOT WHERE THERE ARE TWO LINES OR NONE, since which was meant is
## then a guess; not while any line or area is typed into; not while the focus
## is on something over the place, as a message is; and an app hidden hears
## nothing.

var _app: Control
var _driver: Driver


func _init(app: Control, moves: Driver) -> void:
	_app = app
	_driver = moves


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	# a letter, a digit or a sign: what has a mark of its own, and no key that only does something
	if key == null or not key.pressed or key.unicode <= KEY_SPACE or key.ctrl_pressed or key.alt_pressed or key.meta_pressed or not _app.is_visible_in_tree():
		return
	var on := get_viewport().gui_get_focus_owner()
	if on is LineEdit or on is TextEdit or _driver.get_top().is_empty():
		return
	var place: Node = _driver.index.place_named(_driver.get_top().back())
	var line := _one_line(place)
	# the focus on something else over the place, as a message is: the line under it is not what is typed at
	if line == null or on != null and not place.is_ancestor_of(on):
		return
	get_viewport().set_input_as_handled()
	line.grab_focus()
	# what hears the focus come may have taken it, or the line, away
	if not line.has_focus():
		return
	line.edit()
	line.caret_column = line.text.length()
	# a number is typed anew, as where its line is pressed in most forms: the digits take the place of what it holds
	if line.virtual_keyboard_type in [LineEdit.KEYBOARD_TYPE_NUMBER, LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL]:
		line.select_all()
	# the letter itself, by the engine's own way in, so the line tells of it as of any other. Shortcuts hears it twice by
	# this (its _input counts what is pressed), which is harmless: the letter is no shortcut's, or it had not come here
	get_viewport().push_input(key, true)
	# and no further, whatever the line did with it: sending it on left what is said of the one now heard to the line
	get_viewport().set_input_as_handled()


## The one line under this place that is shown and can be typed into; null for
## none, and for more than one.
func _one_line(place: Node) -> LineEdit:
	var lines: Array = place.find_children("*", "LineEdit", true, false).filter(func(line: LineEdit) -> bool:
		return line.editable and line.is_visible_in_tree() and line.get_focus_mode_with_override() != Control.FOCUS_NONE)
	return lines[0] if lines.size() == 1 else null
