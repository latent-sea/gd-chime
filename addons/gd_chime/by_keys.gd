extends RefCounted

## Whether the reader is walking the focus with keys or a pad, or pointing:
## what decides that the focus is drawn, and that a page scrolls to it.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## A RING IS FOR WHOEVER WALKS TO IT. The engine shows the focus wherever
## code gives it - a place arrived at, a control given it back - whatever
## the reader's hand is on, so someone pressing with a mouse or a finger met
## a ring they never asked for on every screen they opened. So the easel
## tells this every event on its way to the canvas (hears): a press of Tab,
## an arrow, the d-pad or the stick is walking, a button of the mouse or a
## finger landing is pointing, and anything else - typing, Enter, Escape, a
## phone's Back - leaves it as it was. Until the first of either, pointing;
## and in a window with no easel, where nothing is heard, the focus is drawn
## wherever the engine shows it.
## interaction.gd asks it before a control draws its focus, and the control
## holding the focus is drawn again as the answer moves.
##
## A PAGE FOLLOWS THE FOCUS WALKED TO (follow), and the focus a key walked
## leaves where it was, once the key is taken: each planned piece
## (planned.gd) holding it is scrolled as little as brings it whole into the
## room, clear of what is held over that room's top, left and foot, the innermost
## first and each outer one once the last has been laid. The engine's own
## scrolls follow the focus by themselves (scroll.gd). A page can ask to be
## left where it is, by its place's name (left_still).
##
## It must never move a page for a reader who is pointing: the page would
## slide from under the finger that pressed. But for one thing, asked for by
## name (shows): the answer to a press, come where it cannot be seen.

## The engine's actions that walk the focus.
const WALKS: Array[StringName] = [&"ui_focus_next", &"ui_focus_prev", &"ui_up", &"ui_down", &"ui_left", &"ui_right"]
## The group every planned piece is in (planned.gd).
const PLANNED := &"gd_chime_planned"

## The group of controls the focus walks about inside, each with ready_to_walk: told of a walk before the engine takes its step, so
## one with nothing in it to stop on can be passed by.
const WALKED_INSIDE := &"gd_chime_walked_inside"

static var _walking := false
## Whether an easel tells this what it hears: with none, the engine's own word on the focus stands alone.
static var told := false
## The places whose pages stay where they are as the focus walks out of sight, by name.
static var left_still: Dictionary[StringName, bool] = {}


## An event on its way to `viewport`: heard, and the control holding the focus there drawn again where the answer moved.
static func hears(event: InputEvent, viewport: Viewport) -> void:
	var was := _walking
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		_walking = false
	elif event.is_pressed() and WALKS.any(func(action: StringName) -> bool: return event.is_action(action)):
		_walking = true
		viewport.get_tree().call_group(WALKED_INSIDE, &"ready_to_walk")
	var on := viewport.gui_get_focus_owner()
	if was != _walking and on != null:
		on.queue_redraw()
	# a key walked that leaves the focus where it was, Tab finding nothing else to walk to, brings it into sight once the
	# key is taken: else it stands where the page left it (a notice's one press, its phone turned on its side)
	if _walking and on != null and event.is_pressed() and WALKS.any(func(action: StringName) -> bool: return event.is_action(action)) and not on.is_in_group(WALKED_INSIDE):
		# by id: a typed argument freed before the call is refused by the engine before the function can look
		_followed_if_kept.call_deferred(on.get_instance_id(), viewport)


## The control `id` names, which held the focus as a key was walked, brought into sight where it is still there and
## still holds it once the key is taken.
static func _followed_if_kept(id: int, viewport: Viewport) -> void:
	var on := instance_from_id(id) as Control
	if on != null and viewport.gui_get_focus_owner() == on:
		follow(on, Rect2(Vector2.ZERO, on.size))


static func is_walking() -> bool:
	return _walking or not told


## `part` of `on`, in its own base pixels, and its ring, brought into the room of every planned piece holding it, while the reader is walking.
static func follow(on: Control, part: Rect2) -> void:
	var holder := on.get_parent()
	if not _walking or is_left_still(on):
		return
	# with its ring, where the look draws that outside it
	var ring := on.get_theme_stylebox(&"focus") as StyleBoxFlat
	if ring != null:
		part = part.grow_individual(ring.expand_margin_left, ring.expand_margin_top, ring.expand_margin_right, ring.expand_margin_bottom)
	# outward through what holds it, each planned piece in turn
	while holder != null:
		if holder.is_in_group(PLANNED) and _brought(holder, on, part):
			await on.get_tree().process_frame
			# gone, or walked away from, while the last was laid
			if not is_instance_valid(on) or not on.has_focus():
				return
		holder = holder.get_parent()


## `on` brought whole into the room of every planned piece holding it, whatever the reader's hand is on: for words that come in
## answer to a press, which nothing walks to. Outward as follow goes, each once the last has been laid.
static func shows(on: Control) -> void:
	var holder := on.get_parent()
	# each planned piece in turn
	while holder != null:
		if holder.is_in_group(PLANNED) and _brought(holder, on, Rect2(Vector2.ZERO, on.size)):
			await on.get_tree().process_frame
			# gone, or its page taken off and kept, while the last was laid
			if not is_instance_valid(on) or not on.is_inside_tree() or not is_instance_valid(holder):
				return
		holder = holder.get_parent()


## Whether `on` stands in a place whose page is left where it is.
static func is_left_still(on: Node) -> bool:
	return on != null and (left_still.has(on.name) or is_left_still(on.get_parent()))


## `holder` scrolled as little as shows `part` of `on` whole, its start kept in where it is longer than the room: whether it moved.
static func _brought(holder: Control, on: Control, part: Rect2) -> bool:
	var bars: Array[ScrollBar] = holder.bars()
	var to_holder := holder.get_global_transform().affine_inverse() * on.get_global_transform()
	var seen: Rect2 = to_holder * part
	var clear := _covered(holder, on)
	var foot := foot_of(holder)
	var moved := false
	# down, then across: where it begins and ends against the room left clear on that axis
	for axis: int in [Vector2.AXIS_Y, Vector2.AXIS_X]:
		var bar: ScrollBar = bars[0] if axis == Vector2.AXIS_Y else bars[1]
		if not bar.visible or clear[axis] < 0.0:
			continue
		var by := minf(seen.position[axis] - clear[axis], maxf(0.0, seen.end[axis] - bar.page + (foot if axis == Vector2.AXIS_Y else 0.0)))
		if absf(by) > 0.5:
			bar.value += by
			moved = true
	return moved


## How much of the foot of `holder`'s room is covered by the pieces its plan holds there as the page moves down: from the highest
## of those that end where the room does, but one that begins at its top too.
static func foot_of(holder: Control) -> float:
	var held: Array = holder.laid().get("held", [])
	var room: float = holder.bars()[0].page
	var foot := 0.0
	# each piece held as the page moves down, and shown
	for at: int in held.size():
		var stands: Rect2 = holder.pieces()[at].get_rect()
		if held[at].y > 0.0 and holder.pieces()[at].visible and stands.position.y > 0.5 and absf(stands.end.y - room) < 1.0:
			foot = maxf(foot, room - stands.position.y)
	return foot


## How far down and across `holder`'s room is covered by the pieces its plan holds still, and less than nothing on an axis that
## the piece `on` stands in is held along, which no scroll moves.
static func _covered(holder: Control, on: Control) -> Vector2:
	var held: Array = holder.laid().get("held", [])
	var covered := Vector2.ZERO
	var own := Vector2.ZERO
	# each held piece that shows: the room it takes from the top, or from the left
	for at: int in held.size():
		var piece: Control = holder.pieces()[at]
		if piece == on or piece.is_ancestor_of(on):
			own = held[at]
		elif piece.visible:
			covered = covered.max(Vector2(piece.get_rect().end.x if held[at] == Vector2.RIGHT else 0.0, piece.get_rect().end.y if held[at] == Vector2.DOWN else 0.0))
	return Vector2(-1.0 if own.x > 0.0 else covered.x, -1.0 if own.y > 0.0 else covered.y)
