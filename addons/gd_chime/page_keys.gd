extends RefCounted

const ByKeys := preload("by_keys.gd")

## Page up, Page down, Home and End, and a pad's right stick, on whatever page
## the reader is on: what a wheel does, for a reader with a keyboard or a pad.
## And ACROSS a page wider than its room: Shift with Page down and Page up, to
## the right and back, and the stick pushed sideways. Where nothing off the side
## takes the focus, no arrow brings a table's last columns into view.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## ASKED LAST. The shortcuts (shortcuts.gd) hand this a key nothing else took
## and no action is on, so a list walking its own rows and an app's own
## Page down keep theirs, and a line being typed into its Home and End.
##
## WHICH PAGE: of those with more down than they show in the layer that takes input -
## never one behind a pop-up - the innermost holding the focus, or else the
## one with the most room. A planned piece (planned.gd) and an engine scroll
## (scroll.gd) are both pages; one squeezed to no height, showing nothing, is none.
## Across, a planned piece alone is one, while its bar that way shows: a strip
## (strip.gd) rests on whole things and is walked.
##
## AT A PAGE'S END THE NEXT IS MOVED, so every list on the screen is reached:
## the pages in the tree's order, round from that first one. Down goes on from
## the page last moved to the next with further to go, and up goes back from it
## the same way; the focus moved, or that page gone, it is the first again.
##
## HOW FAR: a room of it, less what its plan holds over the top and the foot and one
## arrow's step, so the last line read is still there to read on from; Home
## and End to its ends. Across, less the columns held at its left. A key held repeats. The stick, held over, moves it all
## the while, faster the further it is pushed, whichever way it is over the
## further, so a push a little askew goes one way alone. The focus stays where it was, and
## walking it on brings the page back to it.
##
## It must never move a page asked to be left where it is (by_keys.gd,
## left_still).

const PLANNED := &"gd_chime_planned"
## The look whose step a scroll's arrow goes by (scroll_indicator.gd), the engine's bar in it having none.
const SCROLL_LOOK := &"ScrollIndicator"
## Each of the engine's actions for these keys, as how many rooms down it goes, an end being further than any page.
const ROOMS: Dictionary[StringName, float] = {&"ui_page_up": -1.0, &"ui_page_down": 1.0, &"ui_home": -INF, &"ui_end": INF}
## The ways a page goes, across and down, as a vector's axes are numbered; and the keys that go across with Shift.
const ACROSS := 0
const DOWN := 1
const SHIFTED: Array[StringName] = [&"ui_page_up", &"ui_page_down"]
## The pad's stick that moves a page, by its axes across and down, how far it is over before it counts, and how many rooms a second it goes pushed right over.
const STICK: Array[JoyAxis] = [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]
const STICK_FROM := 0.2
const STICK_ROOMS := 1.5

static var _last: Array[WeakRef] = [weakref(null), weakref(null)]  # the page last moved, across and down
static var _lit: Array[WeakRef] = [weakref(null), weakref(null)]  # the control holding the focus as it was
static var _owed := Vector2.ZERO  # how far the stick has gone and no page has moved yet, less than a pixel of one


## A page in `layer`, the place the reader's layer is built from, scrolled as this key says: whether one was there to scroll.
static func scrolled(event: InputEvent, layer: Node) -> bool:
	if not event is InputEventKey or not event.is_pressed():
		return false
	# with Shift alone, the same key without it, and across
	var key := event as InputEventKey
	var axis := DOWN
	if key.shift_pressed and not (key.ctrl_pressed or key.alt_pressed or key.meta_pressed):
		key = key.duplicate()
		key.shift_pressed = false
		axis = ACROSS
	# each action, for the one this key is
	for action: StringName in ROOMS if axis == DOWN else SHIFTED:
		if key.is_action(action, true):
			return _moved(layer, axis, signf(ROOMS[action]), func(page: Control, bar: ScrollBar) -> float:
				var step: float = page.get_theme_constant(&"step", SCROLL_LOOK) if page is ScrollContainer else maxf(bar.custom_step, 0.0)
				return ROOMS[action] * maxf(bar.page - _held(page, axis) - step, 1.0))
	return false


## A page in `layer` scrolled by the stick `pushed` so far, down or up, right or left, for `seconds`: the way it is over the further.
static func pushed_by(pushed: Vector2, seconds: float, layer: Node) -> void:
	var axis := ACROSS if absf(pushed.x) > absf(pushed.y) else DOWN
	_owed[axis] += signf(pushed[axis]) * (absf(pushed[axis]) - STICK_FROM) / (1.0 - STICK_FROM) * STICK_ROOMS * seconds
	_moved(layer, axis, signf(_owed[axis]), func(_page: Control, bar: ScrollBar) -> float:
		# an engine's scroll stands on whole pixels, so less than one is owed to the next frame
		var by := float(int(_owed[axis] * bar.page))
		_owed[axis] -= by / bar.page
		return by)
	# with every page at its end nothing is owed for long, so pushed back it moves at once
	_owed[axis] = clampf(_owed[axis], -0.1, 0.1)


## Where the right stick of the pad `pad` stands.
static func stick_of(pad: int) -> Vector2:
	return Vector2(Input.get_joy_axis(pad, STICK[ACROSS]), Input.get_joy_axis(pad, STICK[DOWN]))


## Whether the stick stands far enough over, either way, to move a page.
static func is_over(pushed: Vector2) -> bool:
	return maxf(absf(pushed.x), absf(pushed.y)) > STICK_FROM


## The page the reader is on, or the next that way with further to go, moved as far as `far` says of it: whether there is one.
static func _moved(layer: Node, axis: int, way: float, far: Callable) -> bool:
	var pages := _pages_in(layer, axis)
	if pages.is_empty():
		return false
	var on := layer.get_viewport().gui_get_focus_owner()
	var from := maxi(0, pages.find(_last[axis].get_ref())) if _lit[axis].get_ref() == on else 0
	# from the page last moved on to the last of them, or back to the first, then the rest
	var ahead := pages.slice(from) + pages.slice(0, from)
	if way < 0.0:
		ahead = pages.slice(0, from + 1)
		ahead.reverse()
		var rest := pages.slice(from + 1)
		rest.reverse()
		ahead += rest
	# each in turn, for the first with further to go
	for page: Control in ahead:
		var bar := _bar_of(page, axis)
		var foot := bar.max_value - bar.page
		if (bar.value > 0.5 if way < 0.0 else bar.value < foot - 0.5):
			# a scroll shows the focus in it whole as it is placed, unless told it is moved by hand
			if page.has_method(&"taken_by_hand"):
				page.taken_by_hand()
			bar.value = clampf(bar.value + far.call(page, bar), 0.0, foot)
			_last[axis] = weakref(page)
			_lit[axis] = weakref(on)
			break
	return true


## Every page showing a bar that way, in the tree's order round from the one the reader is on: the innermost holding the focus, or the one with the most room.
static func _pages_in(layer: Node, axis: int) -> Array:
	var on := layer.get_viewport().gui_get_focus_owner()
	var pages: Array = layer.find_children("*", "Container", true, false).filter(_scrolls.bind(axis))
	var best: Control = null
	# outermost first, so the last holding the focus is the innermost
	for page: Control in pages:
		var holds := on != null and page.is_ancestor_of(on)
		var best_holds := best != null and on != null and best.is_ancestor_of(on)
		if best == null or holds or not best_holds and page.size.x * page.size.y > best.size.x * best.size.y:
			best = page
	var first := maxi(0, pages.find(best))
	return pages.slice(first) + pages.slice(0, first)


static func _scrolls(part: Control, axis: int) -> bool:
	return (part is ScrollContainer or part.is_in_group(PLANNED)) and part.is_visible_in_tree() and _goes(part, axis) and _bar_of(part, axis).page > 0.0 and not ByKeys.is_left_still(part)


## Whether `page` holds more that way than it shows: a planned piece's bar shows then; a scroll hides the engine's and draws its own mark, down.
static func _goes(page: Control, axis: int) -> bool:
	var bar := _bar_of(page, axis)
	return axis == DOWN and page.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and bar.max_value > bar.page if page is ScrollContainer else bar.visible


static func _bar_of(page: Control, axis: int) -> ScrollBar:
	if page is ScrollContainer:
		return page.get_v_scroll_bar() if axis == DOWN else page.get_h_scroll_bar()
	return page.bars()[1 - axis]


## How much of a page's room is covered by the pieces its plan holds as it moves that way: down, over its top and at its
## foot; across, by its columns, held that way alone: a heading, or presses over the table, held both ways, cover none.
static func _held(page: Control, axis: int) -> float:
	if page is ScrollContainer:
		return 0.0
	var held: Array = page.laid().get("held", [])
	var room := _bar_of(page, axis).page
	var foot := ByKeys.foot_of(page) if axis == DOWN else 0.0
	var covered := 0.0
	# each piece held as the page moves that way, and shown: across, where the plan stands it; down, but those of the foot
	for at: int in held.size():
		var piece: Control = page.pieces()[at]
		if held[at][axis] <= 0.0 or not piece.visible:
			continue
		if axis == ACROSS:
			var stands: Rect2 = page.laid()["rects"][at]
			covered = maxf(covered, stands.end.x if held[at].y <= 0.0 and stands.end.x < room - 0.5 else 0.0)
		elif foot == 0.0 or piece.position.y < room - foot - 0.5:
			covered = maxf(covered, piece.get_rect().end.y)
	return covered + foot
