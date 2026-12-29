extends Node

## The arrows walking what a planned piece (planned.gd) holds: from the control holding the focus, to the nearest that
## way of every control the piece holds that takes the focus - one scrolled out of its room among them, and one laid
## over another, a magnifier over a picture. It stands inside the piece, unseen, an internal child.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## THE ENGINE ALONE WALKS BY WHAT IS NEAREST ON THE WINDOW, whoever holds it. In a room that shows one card and a sliver
## of the next, Down from the card came to a press under the page before the next card, and the next press from there
## came back into the same card: a list a phone held sideways shows could not be walked past its first card. Along a bar
## with a gap in it, Right came down to a press under the gap before the far side of the bar. A control laid over
## another it never came to at all.
##
## So an arrow pressed with the focus inside a planned piece is told where to go before the engine takes its step: the
## control holding the focus is given, for that side only, the nearest control that way inside the piece, and the
## engine's step goes there; the page then follows it (by_keys.gd follow, through the easel). The side given is let go
## again on the next frame. Where none is that way inside it, nothing is given, and the engine's step leaves the piece:
## Down past the last card comes to the press under it.
##
## NEAREST IS MEASURED AS THE ENGINE MEASURES IT, BY EDGES. A control is that way only where it stands wholly past the
## focus along the way (a press beside a card is not under it), or where one of the two is laid inside the other (a
## magnifier over a picture, measured then between middles). On is the gap from the focus's far edge to the other's near
## edge; aside is the gap between them across the way, none where they overlap (a line as wide as the page under a press
## is in line with it). A press laid inside the focus comes before every other (from a settings row, its own (i)
## before the column beside), and the press the focus lies over after every other (from a link on a table, the next
## link before the table); then one in line before any aside (a pager's › across its row before a table near under
## it), then the least on and twice aside, then the nearer middle. Each is measured by what its rooms show of it, or the whole
## of it where they hide it all: a card scrolled out of its room. WHILE THE PIECE SCROLLS, one may stand as far aside as
## it is on and the focus's own length more, where it is on by at least half the focus's length (from a table's part, at
## any way on); WHILE IT DOES NOT, no further aside than it is on, so a card's own presses never pull Down off the column
## of cards.
##
## WHOEVER TAKES THE ARROW FIRST KEEPS IT: a line typed into, a slider, a table walking its own parts (by_keys.gd
## WALKED_INSIDE) take it before the engine steps, and then nothing here is used. FROM A TABLE WALKING ITS OWN PARTS IT
## IS MEASURED FROM THE PART THE KEYS ARE ON (its walked(): the part's rect in its own pixels, as by_keys.gd follow is
## told it), never the whole table, whose middle is not where the keys are: a grid taller than the room, scrolled to its
## foot, had Down go aside to a rail beside it; and the presses laid over a table's rows - a link under a row's words - are reached
## from the row above them. A side a control was given by whoever built it is never overwritten. OF TWO PLANNED PIECES,
## ONE INSIDE THE OTHER, THE INNER ONE SAYS where it has somewhere to say: the outer one's walk hears the arrow first
## (the engine tells the last node first, and a walk is its piece's last child), so whichever walk hears it asks each
## piece holding the focus, innermost first, and the rest then hear the arrow told. An engine scroll container inside a
## piece is asked as a piece is: Down from the last row its room shows comes to the next, not a press under the list.
##
## A PRESS LAID OVER ANOTHER IS REACHED FROM THE PRESS IT LIES OVER, NEVER IN ITS PLACE: where the nearest that way is
## laid over another press that `from` is not on, the walk goes to the press under it - Down from a tab comes to the
## settings row, not the row's (i), whose middle stands nearer; from the row its (i) is then the nearest. What lies
## under is what is shown there: a table runs on under a foot bar, hidden by the room that clips it, and the bar's
## presses are not laid over it.
##
## Deliberately absent: anything for a pointer.

const ByKeys := preload("by_keys.gd")

## The engine's actions that walk the focus, each with the way it goes on the window and the side a control is told it by.
const WAYS := {&"ui_up": [Vector2.UP, &"focus_neighbor_top"], &"ui_down": [Vector2.DOWN, &"focus_neighbor_bottom"],
	&"ui_left": [Vector2.LEFT, &"focus_neighbor_left"], &"ui_right": [Vector2.RIGHT, &"focus_neighbor_right"]}

## The last arrow a walk told a control about, so the walks hearing it after the one that told it say nothing.
static var _told_for := 0

var _planned: Control


func _init(planned: Control) -> void:
	_planned = planned


## An arrow on its way to the window's controls: the control holding the focus inside the piece told where that way
## goes, by the innermost planned piece or scroll container holding it that has somewhere to say.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse or not event.is_pressed() or event.get_instance_id() == _told_for:
		return
	var from := _planned.get_viewport().gui_get_focus_owner()
	if from == null or not _planned.is_ancestor_of(from):
		return
	# each walking action, for the way and side of the one this event presses
	for action: StringName in WAYS:
		if not event.is_action(action) or not from.get(WAYS[action][1]).is_empty():
			continue
		var holder := from.get_parent()
		# each planned piece or scroll container holding `from`, innermost first, for the first with a control that way
		while holder != null:
			if holder.get_script() == _planned.get_script() or holder is ScrollContainer:
				var bars: Array = holder.bars() if holder is not ScrollContainer else [holder.get_v_scroll_bar(), holder.get_h_scroll_bar()]
				var to := nearest(from, WAYS[action][0], holder.find_children("*", "Control", true, false), bars.any(func(bar: ScrollBar) -> bool: return bar.visible))
				if to != null:
					_told_for = event.get_instance_id()
					from.set(WAYS[action][1], from.get_path_to(to))
					from.set.call_deferred(WAYS[action][1], NodePath())
					return
			holder = holder.get_parent()


## What of `part` is shown on the window: its rect, cut to each holder above it that clips what it holds.
static func shown(part: Control) -> Rect2:
	var seen := part.get_global_rect()
	var up := part.get_parent_control()
	# each holder above `part`, for those that clip it
	while up != null:
		if up.clip_contents:
			seen = seen.intersection(up.get_global_rect())
		up = up.get_parent_control()
	return seen


## What of `part` its rooms show, or all of it where they hide it whole: a card scrolled out is walked to as it stands.
static func seen_or_whole(part: Control) -> Rect2:
	return shown(part) if shown(part).has_area() else part.get_global_rect()


## Where `rect` stands along `way`: its nearest and furthest that way, as x and y.
static func span(rect: Rect2, way: Vector2) -> Vector2:
	return Vector2(minf(rect.position.dot(way), rect.end.dot(way)), maxf(rect.position.dot(way), rect.end.dot(way)))


## Of `among`, the control nearest `from` going `way` that takes the focus and is shown, as the header measures it:
## wholly past `from` that way or laid inside it or under it; one laid inside `from` first and the one it lies over
## last, one in line before any aside, then by edges, then by middles; `wide` (the piece scrolls) letting one stand
## further aside. Where that one is laid over another `from` is not on, the least such press under it.
static func nearest(from: Control, way: Vector2, among: Array, wide: bool) -> Control:
	var keys := from.get_global_rect()
	# how far a press must be on that way to be let as far aside: half its own length along the way
	var far_enough := absf(keys.size.dot(way)) / 2.0
	# a table walking its own parts: the part the keys are on, a press laid over it let aside at any way on
	if from.is_in_group(ByKeys.WALKED_INSIDE) and from.has_method(&"walked") and not from.walked().is_empty():
		keys = from.get_global_transform() * (from.walked()[0] as Rect2)
		far_enough = 0.0
	var middle := keys.get_center()
	var reach := maxf(keys.size.x, keys.size.y) if wide else 0.0
	var takes: Array = among.filter(func(one: Control) -> bool:
		return one != from and one.get_focus_mode_with_override() == Control.FOCUS_ALL and not one is ScrollBar and one.is_visible_in_tree())
	var best: Control = null
	var least := Vector4.INF
	# each control that could take the focus, for how far on it is that way and, twice over, how far aside
	for one: Control in takes:
		var laid := seen_or_whole(one)
		var to := laid.get_center() - middle
		var between := absf(to.dot(way.orthogonal()))
		var inside := laid.encloses(from.get_global_rect()) or from.get_global_rect().encloses(laid)
		# one standing level with `from` along the way is not that way of it, unless one is laid inside the other
		if span(laid, way).x < span(keys, way).y and span(keys, way).x < span(laid, way).y and not inside:
			continue
		# on: from `from`'s far edge to `one`'s near edge, or from middle to middle where one is laid inside the other
		var on := to.dot(way) if inside else span(laid, way).x - span(keys, way).y
		# aside: the gap between the two across the way, none where they stand side by side along it
		var aside := maxf(0.0, between - absf(keys.size.dot(way.orthogonal())) / 2.0 - absf(laid.size.dot(way.orthogonal())) / 2.0)
		# one laid inside `from` first, the one `from` lies over last
		var layer := 0.0 if from.get_global_rect().encloses(laid) else 2.0 if laid.encloses(from.get_global_rect()) else 1.0
		# then one in line before any aside, then by on and twice aside, then the nearer middle
		var rank := Vector4(layer, 0.0 if aside == 0.0 else 1.0, on + 2.0 * aside, between)
		if (on > 0.5 if inside else on >= 0.0) and (aside <= on or on >= far_enough and aside <= on + reach) and rank < least:
			least = rank
			best = one
	if best == null:
		return null
	var over := best
	# each control laid under the one found and not under `from`, for the least of them: the press it lies over
	for one: Control in takes:
		if one != best and seen_or_whole(one).encloses(seen_or_whole(best)) and not seen_or_whole(one).encloses(from.get_global_rect()) and (over == best or seen_or_whole(over).encloses(seen_or_whole(one))):
			over = one
	return over
