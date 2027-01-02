extends RefCounted

## The rooms a planned asks its plan in, and the bars it sets aside (planned.gd): the plan asked in the room, a bar's
## room set aside on an axis it overflows and the plan asked again in what is left, at most once for each axis.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## WHILE IT IS LAID OUT AGAIN AND AGAIN IN ONE ROOM (asked again within two frames, in the same room: planned.gd), IT
## BEGINS FROM THE BARS THE LAST PLAN SET ASIDE, so a plan that needs them still is asked only in the room left beside
## them; asked afresh, it begins from none, so one page in one room has one answer however it was come to. Asked first in the whole room each time, a plan that tells what fits its room (Browse's search hint,
## fitted to its field) told one thing in the whole room and another beside the bar, each laying it out again, for
## ever: the engine's queue ran out at 200% on a phone held upright (UW-28). Where what it answered beside a bar would
## fit the whole room along that bar's axis, it is asked again from none, as it always was, and the bar gives its room
## back.
##
## A BAR'S ROOM IS GIVEN BACK ONCE ON ITS AXIS IN ONE SUCH RUN, AND NEEDED AGAIN IS KEPT: a plan whose own told value
## makes it too tall as laid in the whole room and fit as laid beside the bar (Battle's bar, folded by the room it was
## told, 1460 wide at 125%: T-1210) took the bar's room, gave it back, took it again, each answer laying it out again, for
## ever. Which bars it gave back rides with those it set aside, so from then on it only takes a bar's room on that axis,
## and settles: always the bar's room, never the whole. The bar itself is drawn only where the page overflows
## (planned_bars.gd); where the page fits beside it, the room stays as an empty strip a bar thick until the page is
## asked afresh. A plan that settled before nearly always stands as it did (of 150,000 random ones, security-fixes found
## 203 that gave a bar back twice before settling, and now keep that strip).
##
## A RUN GOES ON THROUGH ROOMS IT HAS ALREADY BEEN ASKED IN: a page whose own size moves with what it tells (a bar over
## it that folds) is asked in one room and then another, turn by turn; were each another room asked afresh, what it had
## given back would be forgotten at every turn, and it would go round for ever again. Only a room not yet asked in the
## run starts afresh, so a window dragged through new sizes has one answer at each.

## What a page begins from, asked afresh: no bar's room set aside, none given back, no room asked in yet.
const AFRESH := [Vector2.ZERO, Vector2.ZERO, []]


## What a page laid out again begins from: `was` if it is in the same run (asked again within two frames, `since`
## frames since it was last asked) and in a room the run has been asked in, `room` (its size and scale: planned.gd);
## afresh, the run's rooms kept, in a room new to the run; wholly afresh once the run is over.
static func begun(was: Array, since: int, room: Array) -> Array:
	if since > 2:
		return [Vector2.ZERO, Vector2.ZERO, [room]]
	return was if was[2].has(room) else [Vector2.ZERO, Vector2.ZERO, was[2] + [room]]


## The plan asked in `size`, beginning from `was` ([the bars set aside last time, those given back since it was asked
## afresh, each 1 on its axis; the rooms its run was asked in]: begun's), a bar `thickness` thick, by `ask` (the room to
## the plan's answer): [its answer, the room it was asked in, what it begins from next time].
static func planned(size: Vector2, thickness: float, was: Array, ask: Callable) -> Array:
	var aside: Vector2 = was[0]
	var passed: Array = passes(size, thickness, aside, ask)
	var whole := Vector2(1.0 if passed[0]["size"].x > size.x + 0.5 else 0.0, 1.0 if passed[0]["size"].y > size.y + 0.5 else 0.0)
	# the bars that could go, fitting the whole room along their axis: given back on an axis none was given back on before
	var back := Vector2(aside.x - minf(whole.x, aside.x), aside.y - minf(whole.y, aside.y))
	var given: Vector2 = was[1]
	if back.x > given.x or back.y > given.y:
		given = given.max(back)
		passed = passes(size, thickness, Vector2.ZERO, ask)
	return [passed[0], passed[1], [passed[2], given, was[2]]]


## The plan asked from `set_aside`, more set aside on an axis it overflows: [its answer, the room it was asked in, what
## was set aside].
static func passes(size: Vector2, thickness: float, set_aside: Vector2, ask: Callable) -> Array:
	var asked := {}
	var room := size
	# at most a pass for each axis: each sets aside room on one not yet set aside
	for _pass: int in 3:
		room = size - Vector2(set_aside.y, set_aside.x) * thickness
		asked = ask.call(room)
		var over := Vector2(1.0 if asked["size"].x > room.x + 0.5 else 0.0, 1.0 if asked["size"].y > room.y + 0.5 else 0.0)
		if over.x <= set_aside.x and over.y <= set_aside.y:
			break
		set_aside = Vector2(maxf(set_aside.x, over.x), maxf(set_aside.y, over.y))
	return [asked, room, set_aside]
