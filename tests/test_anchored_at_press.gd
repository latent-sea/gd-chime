extends SceneTree

## What must be true of a press on a piece set down beside a rect
## (anchored_at.gd): one between two of its lines, or on its own padding, is
## the piece's and leaves it up; one past it sends it away; and a finger put
## down between two lines of a list that scrolls, and drawn, scrolls it and
## leaves it up.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_anchored_at_press.gd

const Fixture := preload("res://tests/fixture.gd")
const Themes := preload("res://addons/gd_chime/theme.gd")
const Bound := preload("res://addons/gd_chime/components/primitives/bound.gd")
const Desc := preload("res://addons/gd_chime/components/primitives/desc.gd")
const AnchoredAt := preload("res://addons/gd_chime/components/primitives/anchored_at.gd")
const Verdict := preload("res://tests/verdict.gd")

## The rect the piece is set beside.
const RECT := Rect2(100.0, 0.0, 40.0, 40.0)
## How far a finger is drawn up the list, in this many steps of a frame.
const DRAWN := 90.0
const STEPS := 9

var _verdict := Verdict.new()


func _init() -> void:
	root.theme = Themes.new(Themes.NEUTRAL)
	await process_frame
	root.size = Vector2i(600, 400)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await _verdict.states(_a_press_between_two_lines_leaves_it_up)
	await _verdict.states(_a_press_on_its_padding_leaves_it_up)
	await _verdict.states(_a_press_past_it_sends_it_away)
	await _verdict.states(_a_finger_drawn_from_between_two_lines_scrolls_it)
	quit(_verdict.deliver(get_script()))


func _a_frame_passes() -> void:
	await process_frame
	await process_frame


## A list of sixty lines, scrolled down, beside RECT in a pop-up, raised.
func _stood_list() -> Dictionary:
	var made := Fixture.new(root, {&"opens": "open"})
	made.answer([&"opens"])
	var ui := made.ui
	var lines: Array = range(1, 61).map(func(at: int) -> Desc: return ui.text("line %d" % at))
	var list: Desc = ui.pop_up(&"list", func(_which: Bound) -> Desc:
		return ui.anchored_at(Bound.constant(RECT), ui.CLOSES, [ui.surface(Themes.SURFACE, [ui.scroll(ui.column(lines), null, &"down")])]))
	ui.start(ui.app(&"app", [ui.pressable(&"opens", {}, [ui.text("open")]).opens(list)]))
	await _a_frame_passes()
	made.driver.move(list.get_place())
	await _a_frame_passes()
	_verdict.check(made.driver.is_raised(), "the list is up")
	var anchored: Control = root.find_children("*", "Container", true, false).filter(func(part: Node) -> bool: return part.get_script() == AnchoredAt)[0]
	var piece: Control = anchored.get_child(0)
	return {"made": made, "piece": piece, "scroll": piece.find_children("*", "ScrollContainer", true, false)[0]}


## The middle of the gap between the second line and the third.
func _between(scroll: ScrollContainer) -> Vector2:
	var column: Control = scroll.get_child(0)
	var above := (column.get_child(1) as Control).get_global_rect()
	var below := (column.get_child(2) as Control).get_global_rect()
	_verdict.check(below.position.y - above.end.y >= 1.0, "there is a gap between two lines (%s, then %s)" % [above, below])
	return Vector2(above.get_center().x, (above.end.y + below.position.y) / 2.0)


## The pointer's button pressed and let go at `at`.
func _pressed(at: Vector2) -> void:
	# down, then up
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		click.global_position = at
		root.push_input(click, true)
	await _a_frame_passes()


func _a_press_between_two_lines_leaves_it_up() -> void:
	var stood: Dictionary = await _stood_list()
	await _pressed(_between(stood["scroll"]))
	_verdict.check((stood["made"] as Fixture).driver.is_raised(), "a press between two lines leaves it up")
	(stood["made"] as Fixture).done()


func _a_press_on_its_padding_leaves_it_up() -> void:
	var stood: Dictionary = await _stood_list()
	var piece := (stood["piece"] as Control).get_global_rect()
	await _pressed(piece.position + Vector2.ONE)
	_verdict.check((stood["made"] as Fixture).driver.is_raised(), "a press just inside its corner, on its padding, leaves it up")
	(stood["made"] as Fixture).done()


func _a_press_past_it_sends_it_away() -> void:
	var stood: Dictionary = await _stood_list()
	var piece := (stood["piece"] as Control).get_global_rect()
	await _pressed(Vector2(piece.end.x + 1.0, piece.get_center().y))
	_verdict.check(not (stood["made"] as Fixture).driver.is_raised(), "a press just past its edge sends it away")
	(stood["made"] as Fixture).done()


func _a_finger_drawn_from_between_two_lines_scrolls_it() -> void:
	var stood: Dictionary = await _stood_list()
	var scroll: ScrollContainer = stood["scroll"]
	var from := _between(scroll)
	var window := root.get_final_transform()
	# the finger down, drawn, then lifted: in through the engine's own input, as a touchscreen's comes
	for down: bool in [true, false]:
		var touched := InputEventScreenTouch.new()
		touched.position = window * (from if down else from - Vector2(0.0, DRAWN))
		touched.pressed = down
		Input.parse_input_event(touched)
		await process_frame
		# each step, a frame each
		for step: int in STEPS if down else 0:
			var drag := InputEventScreenDrag.new()
			drag.position = window * (from - Vector2(0.0, DRAWN * (step + 1) / STEPS))
			drag.relative = window.basis_xform(Vector2(0.0, -DRAWN / STEPS))
			Input.parse_input_event(drag)
			await process_frame
	await _a_frame_passes()
	_verdict.check(scroll.scroll_vertical > 0, "a finger drawn from between two lines scrolls the list (at %d)" % scroll.scroll_vertical)
	_verdict.check((stood["made"] as Fixture).driver.is_raised(), "and leaves it up")
	(stood["made"] as Fixture).done()
