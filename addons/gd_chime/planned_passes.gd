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


## The plan asked in `size`, beginning from the bars set aside last time (`aside`, 1 on an axis whose bar's room was set
## aside), a bar `thickness` thick, by `ask` (the room to the plan's answer): [its answer, the room it was asked in, what
## is set aside now].
static func planned(size: Vector2, thickness: float, aside: Vector2, ask: Callable) -> Array:
	var passed: Array = passes(size, thickness, aside, ask)
	var whole := Vector2(1.0 if passed[0]["size"].x > size.x + 0.5 else 0.0, 1.0 if passed[0]["size"].y > size.y + 0.5 else 0.0)
	if aside != Vector2.ZERO and (whole.x < aside.x or whole.y < aside.y):
		passed = passes(size, thickness, Vector2.ZERO, ask)
	return passed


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
