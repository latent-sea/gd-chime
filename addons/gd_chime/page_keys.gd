extends RefCounted

const ByKeys := preload("by_keys.gd")

## Page up, Page down, Home and End on whatever page the reader is on: what
## a wheel does, for a reader with a keyboard.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## ASKED LAST. The shortcuts (shortcuts.gd) hand this a key nothing else took
## and no action is on, so a list walking its own rows and an app's own
## Page down keep theirs, and a line being typed into its Home and End.
##
## WHICH PAGE: of those showing a bar down in the layer that takes input -
## never one behind a pop-up - the innermost holding the focus, or else the
## one with the most room. A planned piece (planned.gd) and an engine scroll
## (scroll.gd) are both pages.
##
## HOW FAR: a room of it, less what its plan holds over the top and one
## arrow's step, so the last line read is still there to read on from; Home
## and End to its ends. A key held repeats. The focus stays where it was, and
## walking it on brings the page back to it.
##
## It must never move a page asked to be left where it is (by_keys.gd,
## left_still).

const PLANNED := &"gd_chime_planned"
## Each of the engine's actions for these keys, as how many rooms down it goes, an end being further than any page.
const ROOMS: Dictionary[StringName, float] = {&"ui_page_up": -1.0, &"ui_page_down": 1.0, &"ui_home": -INF, &"ui_end": INF}


## The page in `layer`, the place the reader's layer is built from, scrolled as this key says: whether one was there to scroll.
static func scrolled(event: InputEvent, layer: Node) -> bool:
	var page := _page_in(layer) if event is InputEventKey and event.is_pressed() else null
	if page == null:
		return false
	# each action, for the one this key is
	for action: StringName in ROOMS:
		if event.is_action(action, true):
			var bar := _down_of(page)
			bar.value = clampf(bar.value + ROOMS[action] * maxf(bar.page - _held_over(page) - maxf(bar.custom_step, 0.0), 1.0), 0.0, bar.max_value - bar.page)
			return true
	return false


static func _page_in(layer: Node) -> Control:
	var on := layer.get_viewport().gui_get_focus_owner()
	var best: Control = null
	# every page showing a bar down, outermost first, so the last holding the focus is the innermost
	for page: Control in layer.find_children("*", "Container", true, false).filter(_scrolls):
		var holds := on != null and page.is_ancestor_of(on)
		var best_holds := best != null and on != null and best.is_ancestor_of(on)
		if best == null or holds or not best_holds and page.size.x * page.size.y > best.size.x * best.size.y:
			best = page
	return best


static func _scrolls(part: Control) -> bool:
	return (part is ScrollContainer or part.is_in_group(PLANNED)) and part.is_visible_in_tree() and _down_of(part).visible and not ByKeys.is_left_still(part)


static func _down_of(page: Control) -> ScrollBar:
	return page.get_v_scroll_bar() if page is ScrollContainer else page.bars()[0]


## How far down a page's room is covered by the pieces its plan holds at the top.
static func _held_over(page: Control) -> float:
	var held: Array = [] if page is ScrollContainer else page.laid().get("held", [])
	var covered := 0.0
	# each piece held as the page moves down, and shown
	for at: int in held.size():
		var piece: Control = page.pieces()[at]
		if held[at].y > 0.0 and piece.visible:
			covered = maxf(covered, piece.get_rect().end.y)
	return covered
