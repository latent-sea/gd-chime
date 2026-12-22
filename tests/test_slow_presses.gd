extends SceneTree

## What must be true of a hand's press that takes a while (slow_presses.gd):
## turned on, every press shows its face down first and its work follows a
## frame later, and no press dims; a hand on bare ground - a click or a tap on
## anything but a press - draws nothing smaller, and a press's face comes up
## whole again (note 69: the front door shrunk for good by a click beside its
## presses); with the player's dim turned on too, every
## press dims the screen at once, slow or quick, the first time as every time,
## its work follows under the dim, and the dim lifts on completion; and turned
## off, as it is until an application turns it on, a press is done at once.
## A dim nothing lifts is lifted after its longest, counted from when it was last
## shown; and the engine stopped with a dim up is left holding nothing (the suite
## is red on "leaked at exit"), so the last state here leaves one up.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_slow_presses.gd

const Fixture := preload("res://tests/fixture.gd")
const Verdict := preload("res://tests/verdict.gd")
const Themes := preload("res://addons/gd_chime/theme.gd")
const SlowPresses := preload("res://addons/gd_chime/slow_presses.gd")
const Phrase := preload("res://addons/gd_chime/phrase.gd")
const Face := preload("res://addons/gd_chime/face.gd")
const Touch := preload("res://addons/gd_chime/touch.gd")

const SLOWLY := &"takes_a_while"
const QUICKLY := &"is_quick"

var _verdict := Verdict.new()


## A model whose one action holds the frame up for a while.
class Waits extends Fixture.Model:
	## The press watched, and how far down its face stood each time its work was done.
	var watched: Control = null
	var faces: Array = []

	func told(action: StringName, payload: Dictionary) -> Phrase:
		if watched != null:
			faces.append(watched.scale.x)
		if action == SLOWLY:
			OS.delay_msec(300)
		return super(action, payload)


func _init() -> void:
	root.theme = Themes.new(Themes.NEUTRAL)
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(800, 600)
	await _verdict.states(_a_slow_press_dims_first_its_work_follows_and_the_dim_lifts)
	await _verdict.states(_a_press_freed_with_its_face_down_leaves_nothing_to_raise_it)
	await _verdict.states(_a_hand_on_bare_ground_draws_nothing_smaller_and_a_press_still_gives)
	await _verdict.states(_a_dim_nothing_lifts_is_lifted_after_its_longest)
	await _verdict.states(_the_engine_stops_with_a_dim_still_up)
	quit(_verdict.deliver(get_script()))


func _frames(count: int) -> void:
	# as many frames as asked
	for waited: int in count:
		await process_frame


## Frames pass until `seconds` have on the clock: a face stays down for a time, not for a count of frames.
func _seconds(seconds: float) -> void:
	var from := Time.get_ticks_usec()
	# each frame until the time has passed
	while (Time.get_ticks_usec() - from) / 1e6 < seconds:
		await process_frame


## A model whose one action frees the press that asked for it, as a screen made again does (crash-hunt CH-15).
class Frees extends Fixture.Model:
	var press: Control = null

	func told(action: StringName, payload: Dictionary) -> Phrase:
		press.queue_free()
		return super(action, payload)


## The left button down and up on `on`, or a finger's tap there (the engine's emulated mouse), as the engine hands
## them to the control under the hand.
func _clicked(on: Control, finger: bool) -> void:
	# down, then up
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = on.size / 2.0
		click.pressed = down
		click.device = InputEvent.DEVICE_ID_EMULATION if finger else 0
		on._gui_input(click)


## A hand's press of this control, landing and lifting, as interaction.gd hears it.
func _hand(on: Control) -> void:
	on._press(true)
	on._press(false)


func _a_slow_press_dims_first_its_work_follows_and_the_dim_lifts() -> void:
	var made := Fixture.new(root, {SLOWLY: "slow", QUICKLY: "quick"})
	var ui := made.ui
	var model := Waits.new(made.chimes)
	model.answering = [SLOWLY, QUICKLY]
	ui.start(ui.app(&"app", [ui.column([ui.pressable(SLOWLY, {}, [ui.text("slow", Themes.FACE)]).named(&"slow"), ui.pressable(QUICKLY, {}, [ui.text("quick", Themes.FACE)]).named(&"quick")])], model))
	await _frames(3)
	var slow: Control = ui.node_named(&"slow")
	var quick: Control = ui.node_named(&"quick")
	_hand(slow)
	await _frames(2)
	_verdict.check(model.told_actions.size() == 1 and SlowPresses._dim == null, "turned off, a slow press is done at once and dims nothing")
	# the look's press scale on the slow press: 90%, so its face going down can be seen
	var pressed_look := Theme.new()
	pressed_look.set_constant(&"press_scale", &"Motion", 900)
	slow.theme = pressed_look
	model.watched = slow
	SlowPresses.enabled = true
	# the dim off, as it is until the player turns it on: the face down at once, the work a frame later, no dim
	_hand(slow)
	_verdict.check(model.told_actions.size() == 1, "turned on, a press's work waits for its face to be drawn down")
	await _frames(1)
	_verdict.check(model.told_actions.size() == 2 and is_equal_approx(model.faces.back(), 0.9) and (SlowPresses._dim == null or not SlowPresses._dim.visible),
		"the work follows a frame later, the face drawn down while it runs, and nothing dims while the player's dim is off")
	await _seconds(SlowPresses.HELD + 0.1)
	SlowPresses.dims = true
	# a slow press: the dim and the face down at once, the work a frame later under both, the dim lifted on completion
	var pressed_at := Time.get_ticks_usec()
	_hand(slow)
	var dimmed_at_once := SlowPresses._dim != null and SlowPresses._dim.visible
	_verdict.check(dimmed_at_once and model.told_actions.size() == 2, "with the dim turned on, a press dims the screen at once, and its work waits for the dim to be drawn")
	var told_while_dimmed := false
	# each frame until the dim lifts, or two seconds: whether the work was done while it still showed
	while SlowPresses._dim.visible and Time.get_ticks_usec() - pressed_at < 2000000:
		told_while_dimmed = told_while_dimmed or model.told_actions.size() == 3
		await process_frame
	var dimmed_for := (Time.get_ticks_usec() - pressed_at) / 1e6
	_verdict.check(told_while_dimmed and model.told_actions.size() == 3 and not model.faces.is_empty() and is_equal_approx(model.faces.back(), 0.9),
		"the work follows under the dim, the face drawn down while it runs")
	_verdict.check(not SlowPresses._dim.visible and dimmed_for >= SlowPresses.SHOWN and dimmed_for < 1.0,
		"the dim lifts on completion, once what the work made is drawn: %.2f s" % dimmed_for)
	await _seconds(SlowPresses.HELD + 0.1)
	_verdict.check(is_equal_approx(slow.scale.x, 1.0), "the face comes up again once the press has been seen")
	# a quick press: dimmed too, every time, the first as the second (Ian, 2026-11-07: dim on press, off on completion)
	var quick_at := Time.get_ticks_usec()
	_hand(quick)
	var quick_dimmed := SlowPresses._dim.visible
	while SlowPresses._dim.visible and Time.get_ticks_usec() - quick_at < 2000000:
		await process_frame
	var quick_for := (Time.get_ticks_usec() - quick_at) / 1e6
	_verdict.check(quick_dimmed and model.told_actions.back() == QUICKLY and quick_for < 0.5,
		"a quick press dims too, the first time, and lifts as soon as it is done: %.2f s" % quick_for)
	SlowPresses.enabled = false
	SlowPresses.dims = false
	made.done()



## A press freed by its own work while its face is down: no tween is left to raise a face that is gone (crash-hunt
## CH-15: the delayed raise called on a freed press, "Lambda capture at index 0 was freed", on most moves).
func _a_press_freed_with_its_face_down_leaves_nothing_to_raise_it() -> void:
	var made := Fixture.new(root, {SLOWLY: "slow"})
	var ui := made.ui
	var model := Frees.new(made.chimes)
	model.answering = [SLOWLY]
	ui.start(ui.app(&"app", [ui.column([ui.pressable(SLOWLY, {}, [ui.text("slow", Themes.FACE)]).named(&"slow")])], model))
	await _frames(3)
	model.press = ui.node_named(&"slow")
	SlowPresses.enabled = true
	_hand(model.press)
	await _frames(3)
	var freed := not is_instance_valid(model.press)
	var waiting: int = get_processed_tweens().size()
	_verdict.check(freed and waiting == 0, "a press freed by its work leaves no tween waiting to raise its face: freed %s, %d waiting" % [freed, waiting])
	await _seconds(SlowPresses.HELD + 0.1)
	SlowPresses.enabled = false
	made.done()


## A click and a tap on bare ground - every control a hand can land on that is not a press: the app's place, its
## column, its words - with presses shown first as the game has them (beside.gd) and its look's press scale of 92%:
## nothing is left drawn smaller. A press beside them still goes down to 92% and comes up whole (note 69, Ian, 15 Dec:
## "clicking anywhere not on a button shrinks all the buttons").
func _a_hand_on_bare_ground_draws_nothing_smaller_and_a_press_still_gives() -> void:
	var made := Fixture.new(root, {QUICKLY: "quick"})
	var ui := made.ui
	var model := Waits.new(made.chimes)
	model.answering = [QUICKLY]
	ui.start(ui.app(&"app", [ui.column([ui.text("words beside the press", Themes.FACE).named(&"words"), ui.pressable(QUICKLY, {}, [ui.text("quick", Themes.FACE)]).named(&"quick")])], model))
	await _frames(3)
	var was: int = root.theme.get_constant(&"press_scale", &"Motion")
	root.theme.set_constant(&"press_scale", &"Motion", 920)
	SlowPresses.enabled = true
	var quick: Control = ui.node_named(&"quick")
	# every control a hand lands on that is not a press: the app's place, the column, the words
	var bare: Array = root.find_children("*", "Control", true, false).filter(func(one: Control) -> bool: return one.has_method(&"held_down") and not one is Face)
	# each, clicked and then tapped
	for ground: Control in bare:
		_clicked(ground, false)
		_clicked(ground, true)
	await _frames(2)
	await _seconds(SlowPresses.HELD + 0.2)
	# every control on the screen, for any left smaller
	var smaller: Array = root.find_children("*", "Control", true, false).filter(func(one: Control) -> bool: return one.scale != Vector2.ONE).map(func(one: Control) -> String: return "%s %s" % [one.name, one.scale])
	_verdict.check(bare.size() >= 3 and smaller.is_empty(), "a click and a tap on each of %d controls that are not presses leave nothing drawn smaller: %s" % [bare.size(), smaller])
	_clicked(quick, false)
	await _frames(1)
	var dipped := quick.scale
	await _seconds(SlowPresses.HELD + 0.4)
	_verdict.check(is_equal_approx(dipped.x, 0.92) and quick.scale == Vector2.ONE and model.told_actions.back() == QUICKLY,
		"a press clicked still goes down to the look's 92%%, is done, and comes up whole: down to %s, now %s" % [dipped, quick.scale])
	SlowPresses.enabled = false
	root.theme.set_constant(&"press_scale", &"Motion", was)
	made.done()


## A dim left up, its work never done: up for the whole of its longest, counted from when it was last shown, then lifted.
func _a_dim_nothing_lifts_is_lifted_after_its_longest() -> void:
	var ground := Control.new()
	root.add_child(ground)
	SlowPresses._show(ground, true)
	await _seconds(1.0)
	SlowPresses._show(ground, true)
	await _seconds(SlowPresses.LONGEST - 0.5)
	var stands: bool = SlowPresses._dim.visible
	await _seconds(1.0)
	_verdict.check(stands and not SlowPresses._dim.visible, "a dim nothing lifts stands its longest from when it was last shown, then is lifted: up %s, then %s" % [stands, SlowPresses._dim.visible])
	ground.free()


## A dim shown and left up as the engine stops: what waits to lift it goes with the tree.
func _the_engine_stops_with_a_dim_still_up() -> void:
	var ground := Control.new()
	root.add_child(ground)
	SlowPresses._show(ground, true)
	_verdict.check(SlowPresses._dim.visible, "a dim is up as the engine stops")
	ground.free()
