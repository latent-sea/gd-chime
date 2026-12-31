extends SceneTree

## What must be true of a press that comes from a screen reader's list (out_of_reach.gd): it does what a hand's does where a
## hand could press; under a pop-up, and in an app paused beneath another, it does nothing; and the pop-up's own press, and one
## of the page once the pop-up is lowered or the game goes on, do again.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_out_of_reach.gd

const ChimeApp := preload("res://addons/gd_chime/chime_app.gd")
const Verdict := preload("res://tests/verdict.gd")
const Actions := preload("res://addons/gd_chime/actions.gd")
const Desc := preload("res://addons/gd_chime/components/primitives/desc.gd")
const Bound := preload("res://addons/gd_chime/components/primitives/bound.gd")
const Driver := preload("res://addons/gd_chime/driver.gd")
const Sheet := preload("res://addons/gd_chime/components/recipes/sheet.gd")
const OutOfReach := preload("res://addons/gd_chime/out_of_reach.gd")

const GOES := &"goes"


## A page with one press, and a pop-up with one of its own.
class Two extends ChimeApp:
	func declare(register: Actions) -> void:
		register.declare_all({GOES: ["go"]})

	func describe() -> Desc:
		var plain := ui.pop_up(&"plain", func(_which: Bound) -> Desc: return Sheet.over(ui, [ui.button(GOES, {goes_to = &"bare"}).named(&"in_it"), Sheet.close(ui)], &"Confirm"))
		return ui.app(&"app", [ui.screen(&"home", [ui.button(GOES, {goes_to = &"bare"}).named(&"one"), plain]), ui.screen(&"bare", [ui.text("Nothing here")])])


var _verdict := Verdict.new()
var _app: Two


func _init() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	_app = Two.new()
	_app.set_anchors_preset(Control.PRESET_FULL_RECT)
	_app.reads_dpi = func() -> int: return 72
	root.add_child(_app)
	await _settled()
	await _verdict.states(_under_a_pop_up_only_the_pop_up_is_pressed)
	await _verdict.states(_in_a_game_paused_nothing_is)
	quit(_verdict.deliver(get_script()))


func _settled() -> void:
	# a few frames, since a settling is done in the driver's step of the next one
	for frame: int in 5:
		await process_frame


## The control the app describes as `named`.
func _named(named: StringName) -> Control:
	return _app.ui.node_named(named)


## Whether a press of the reader's lands on `on` now.
func _lands(on: Control) -> bool:
	var landed: Array = []
	OutOfReach.guarded(on, func() -> void: landed.append(true)).call()
	return not landed.is_empty()


func _under_a_pop_up_only_the_pop_up_is_pressed() -> void:
	_verdict.check(_lands(_named(&"one")), "a press on the page lands")
	_app.driver.move(&"plain 1")
	await _settled()
	_verdict.check(_app.driver.is_raised() and not _lands(_named(&"one")), "a pop-up raised, one on the page under it does nothing")
	_verdict.check(_lands(_named(&"in_it")), "and the pop-up's own lands")
	_app.driver.move(Driver.BACK)
	await _settled()
	_verdict.check(not _app.driver.is_raised() and _lands(_named(&"one")), "the pop-up lowered, the page's lands again")


func _in_a_game_paused_nothing_is() -> void:
	paused = true
	_verdict.check(not _lands(_named(&"one")), "in a game paused beneath another app, a press does nothing")
	paused = false
	_verdict.check(_lands(_named(&"one")), "and the game going on, it lands again")
