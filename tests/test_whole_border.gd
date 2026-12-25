extends SceneTree

## What must be true of a square border thinner than a pixel of the screen (whole_border.gd).
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_whole_border.gd
##
## Each side a box has is a whole pixel of the screen thick or more, however small a base pixel is there; a side it has
## not is not given one. A border already a pixel thick, a box with round corners and a box that is not the engine's
## flat one are drawn as the look has them, the same box and no copy. Drawn while a pop-up arrives, smaller than it will
## be, a border is as thick as at rest, since the drawing is kept as it grows. The look's own box is never changed, so what
## reads its border or its padding reads what the look set.

const WholeBorder := preload("res://addons/gd_chime/whole_border.gd")
const Verdict := preload("res://tests/verdict.gd")

## A base pixel's size on the screen: desks of 96, 120, 144 and 192 dots to the inch, a tablet, a phone, where one is a 254th of an inch.
const SCALES := [96.0 / 254.0, 120.0 / 254.0, 144.0 / 254.0, 192.0 / 254.0, 224.0 / 254.0, 1.0, 411.0 / 254.0]
const SIDES := [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]

var _verdict := Verdict.new()
var _screen := SubViewport.new()
var _on := Control.new()


func _init() -> void:
	_screen.size_2d_override_stretch = true
	_screen.size_2d_override = Vector2i(1000, 1000)
	root.add_child(_screen)
	_screen.add_child(_on)
	await process_frame
	await _verdict.states(_every_side_a_box_has_covers_a_pixel_and_no_side_is_made)
	await _verdict.states(_a_border_that_needs_nothing_is_the_look_s_own_box)
	await _verdict.states(_a_border_is_as_thick_drawn_as_it_arrives_as_at_rest)
	quit(_verdict.deliver(get_script()))


## The screen drawn at `scale` of its pixels to a base pixel.
func _stands_at(scale: float) -> void:
	_screen.size = Vector2i.ONE * roundi(1000.0 * scale)


func _bordered(thick: int, sides: Array) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	# each side asked for
	for side: Side in sides:
		box.set_border_width(side, thick)
	box.set_content_margin_all(8.0)
	return box


func _every_side_a_box_has_covers_a_pixel_and_no_side_is_made() -> void:
	var wrong := ""
	var thickened := 0
	# each size of base pixel
	for scale: float in SCALES:
		_stands_at(scale)
		# each thin border
		for thick: int in [1, 2]:
			# all round, and at the foot alone
			for sides: Array in [SIDES, [SIDE_BOTTOM]]:
				var box := _bordered(thick, sides)
				var drawn: StyleBoxFlat = WholeBorder.of(box, _on)
				thickened += int(drawn != box)
				# each side, had or not
				for side: Side in SIDES:
					var on_screen: float = drawn.get_border_width(side) * scale
					if (side in sides and on_screen < 1.0) or (side not in sides and on_screen > 0.0) or (side in sides and thick * scale >= 1.0 and drawn != box):
						wrong += "\n    %d thick at %.2f, side %d: %.2f pixels" % [thick, scale, side, on_screen]
				if box.get_border_width(SIDE_BOTTOM) != thick or drawn.content_margin_left != 8.0:
					wrong += "\n    %d thick at %.2f: the look's own box, or its padding, was changed" % [thick, scale]
	_verdict.check(wrong == "" and thickened > 0, "every side a box has is a pixel of the screen thick or more, none is made, and the look's own box stands%s" % wrong)


func _a_border_that_needs_nothing_is_the_look_s_own_box() -> void:
	_stands_at(0.378)
	var round_cornered := _bordered(2, SIDES)
	round_cornered.set_corner_radius_all(8)
	var one_round := _bordered(2, SIDES)
	one_round.corner_radius_bottom_right = 4
	var same := [round_cornered, one_round, _bordered(3, SIDES), _bordered(0, SIDES), StyleBoxEmpty.new(), StyleBoxLine.new()].filter(func(box: StyleBox) -> bool: return WholeBorder.of(box, _on) != box)
	_verdict.check(same.is_empty(), "a round-cornered box, one thick enough, one with no border and one that is not flat are drawn as they are: %s" % [same])


func _a_border_is_as_thick_drawn_as_it_arrives_as_at_rest() -> void:
	var wrong := ""
	# each size of base pixel
	for scale: float in SCALES:
		_stands_at(scale)
		# each thin border
		for thick: int in [1, 2]:
			var rests: StyleBoxFlat = WholeBorder.of(_bordered(thick, SIDES), _on)
			# a pop-up as it starts to arrive, and a row
			for size: Vector2 in [Vector2(0.85, 0.85), Vector2(1.0, 0.0)]:
				_on.scale = size
				var arrives: StyleBoxFlat = WholeBorder.of(_bordered(thick, SIDES), _on)
				_on.scale = Vector2.ONE
				if arrives.border_width_left != rests.border_width_left:
					wrong += "\n    %d thick at %.2f, drawn at %s: %d, and %d at rest" % [thick, scale, size, arrives.border_width_left, rests.border_width_left]
	_verdict.check(wrong == "", "a border drawn as its box arrives is as thick as at rest%s" % wrong)
