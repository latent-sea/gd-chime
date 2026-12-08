extends SceneTree

## What must be true of a piece set down beside a rect (anchored_at.gd) as
## the room runs short: a piece holding a scroll down that is taller than
## the room under the rect is laid as tall as that room, its top at the
## rect's foot, and scrolls to its last line; one that fits is laid whole,
## with nothing to scroll; and a piece holding no scroll is laid at its
## least, to the pixel, where it fits under the rect and where it does not.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_anchored_at_room.gd

const Fixture := preload("res://tests/fixture.gd")
const Themes := preload("res://addons/gd_chime/theme.gd")
const Bound := preload("res://addons/gd_chime/components/primitives/bound.gd")
const Desc := preload("res://addons/gd_chime/components/primitives/desc.gd")
const AnchoredAt := preload("res://addons/gd_chime/components/primitives/anchored_at.gd")
const Verdict := preload("res://tests/verdict.gd")

## The rect the piece is set beside: a bar's square at the window's top right.
const RECT := Rect2(500.0, 0.0, 40.0, 40.0)

var _verdict := Verdict.new()


func _init() -> void:
	root.theme = Themes.new(Themes.NEUTRAL)
	await process_frame
	root.size = Vector2i(600, 400)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await _verdict.states(_a_list_holding_no_scroll_is_laid_at_its_least_as_ever)
	await _verdict.states(_a_scrolling_list_taller_than_the_room_is_laid_to_the_foot_and_reaches_its_last_line)
	await _verdict.states(_a_scrolling_list_that_fits_is_laid_whole_with_nothing_to_scroll)
	quit(_verdict.deliver(get_script()))


func _a_frame_passes() -> void:
	await process_frame
	await process_frame


## `count` lines of words in a column, scrolled down where `scrolls`.
func _list(ui: Object, count: int, scrolls: bool) -> Desc:
	var lines: Array = range(1, count + 1).map(func(at: int) -> Desc: return ui.text("line %d" % at))
	var column: Desc = ui.column(lines)
	return ui.surface(Themes.SURFACE, [ui.scroll(column, null, &"down") if scrolls else column])


## The window holding a list of `count` lines beside RECT, scrolled down where `scrolls`.
func _stood_list(count: int, scrolls: bool) -> Dictionary:
	var made := Fixture.new(root, {&"away": "away"})
	made.answer([&"away"])
	var ui := made.ui
	ui.start(ui.app(&"app", [ui.anchored_at(Bound.constant(RECT), &"away", [_list(ui, count, scrolls)])]))
	await _a_frame_passes()
	var anchored: Control = root.find_children("*", "Container", true, false).filter(func(part: Node) -> bool: return part.get_script() == AnchoredAt)[0]
	return {"made": made, "anchored": anchored, "piece": anchored.get_child(0)}


func _a_list_holding_no_scroll_is_laid_at_its_least_as_ever() -> void:
	# a short list, and one far taller than the window, each with no scroll
	for count: int in [3, 60]:
		var stood: Dictionary = await _stood_list(count, false)
		var piece: Control = stood["piece"]
		var least := piece.get_combined_minimum_size()
		var under := RECT.end.y
		# the old rule: under the rect where it fits, else over it, held inside the window
		var y := under if under + least.y <= 400.0 else clampf(RECT.position.y - least.y, 0.0, maxf(0.0, 400.0 - least.y))
		_verdict.check(piece.size == least, "%d lines with no scroll are laid at their least %s (laid %s)" % [count, least, piece.size])
		_verdict.check(is_equal_approx(piece.position.y, y), "%d lines with no scroll stand at %.1f down (stand at %.1f)" % [count, y, piece.position.y])
		(stood["made"] as Fixture).done()


func _a_scrolling_list_taller_than_the_room_is_laid_to_the_foot_and_reaches_its_last_line() -> void:
	var stood: Dictionary = await _stood_list(60, true)
	var piece: Control = stood["piece"]
	var room: float = (stood["anchored"] as Control).size.y - RECT.end.y
	_verdict.check(is_equal_approx(piece.position.y, RECT.end.y), "the list stands at the rect's foot, %.1f down (stands at %.1f)" % [RECT.end.y, piece.position.y])
	_verdict.check(is_equal_approx(piece.size.y, room), "the list is as tall as the room under the rect, %.1f (laid %.1f)" % [room, piece.size.y])
	var scroll: ScrollContainer = piece.find_children("*", "ScrollContainer", true, false)[0]
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await _a_frame_passes()
	var column: Control = scroll.get_child(0)
	var last: Control = column.get_child(column.get_child_count() - 1)
	var showing := scroll.get_global_rect()
	_verdict.check(scroll.scroll_vertical > 0 and showing.encloses(last.get_global_rect()), "scrolled to its end, its last line shows whole in the list (shows %s, the line at %s)" % [showing, last.get_global_rect()])
	(stood["made"] as Fixture).done()


func _a_scrolling_list_that_fits_is_laid_whole_with_nothing_to_scroll() -> void:
	var stood: Dictionary = await _stood_list(3, true)
	var piece: Control = stood["piece"]
	var scroll: ScrollContainer = piece.find_children("*", "ScrollContainer", true, false)[0]
	var whole: float = (scroll.get_child(0) as Control).get_combined_minimum_size().y
	_verdict.check(is_equal_approx(piece.position.y, RECT.end.y), "the short list stands at the rect's foot (stands at %.1f)" % piece.position.y)
	_verdict.check(scroll.size.y >= whole and piece.size.y < (stood["anchored"] as Control).size.y - RECT.end.y, "the short list shows all %.1f of its lines, short of the foot (shows %.1f)" % [whole, scroll.size.y])
	_verdict.check(scroll.get_v_scroll_bar().max_value <= scroll.size.y, "the short list has nothing to scroll")
	(stood["made"] as Fixture).done()
