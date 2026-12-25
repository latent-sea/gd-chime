extends Node

const Driver := preload("driver.gd")
const KeptFocus := preload("kept_focus.gd")

## Somewhere to walk from: with nothing holding the focus, the first arrow,
## d-pad or stick press lights the first press of the place taking input.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## THE ENGINE'S DIRECTIONS WALK FROM THE CONTROL THAT HOLDS THE FOCUS; with
## none they nearly always do nothing, where Tab finds the first (measured on
## 4.6.2). Where the engine does find one it is taken, and this hears nothing.
## The focus is given as a place is arrived at (kept_focus.gd), and can
## still be nowhere: a pop-up is raised before what it holds is built, and
## what held the focus lets go of it as it leaves (going.gd). A pad has no
## Tab, so a reader with one was held in a pop-up for good (T-878).
##
## WHAT IS LIT is the floor's one default (KeptFocus.default_focus) of the
## place on top, so never a press under a pop-up. The press that lights it
## walks no further: it is taken. A place with nothing to light leaves it
## untaken.
##
## It is heard as Back is (go_back.gd), after everything on the screen and
## only while a key would go on to this app; an app hidden hears nothing.

## The engine's actions that walk the focus one way.
const WAYS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]

var _app: Control
var _driver: Driver


func _init(app: Control, moves: Driver) -> void:
	_app = app
	_driver = moves


func _unhandled_input(event: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() != null or not _app.is_visible_in_tree() or not WAYS.any(func(way: StringName) -> bool: return event.is_action_pressed(way)):
		return
	var first := KeptFocus.default_focus(_driver.index.place_named(_driver.get_top().back()))
	if first != null:
		first.grab_focus()
		get_viewport().set_input_as_handled()
