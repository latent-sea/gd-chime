extends Node

const Touch := preload("touch.gd")

## A hidden planned's layout put off when its room moves, and made up a little at a time over the frames after
## (planned.gd holds one). A window turned or resized moves the room of every page an app keeps, shown or not, and all of
## them laid out in that one frame held a phone's screen still for more than a second (T-1113: 181 of Dynasty's 183 planneds
## were hidden). The page shown is laid at once, as ever; those hidden follow, each frame laying them until
## FRAME_USEC is spent, the outer before those inside it.
##
## IT IS NEVER SEEN: one shown before its turn is laid as it is shown (`shown`), before whoever opened it reads where its
## pieces stand - the focus chosen among them - and those inside it after it. Each ends as it would have been laid at once. Only a room moved is put off: a hidden planned never yet laid out, or
## one whose plan's own reading moved in the same room, is laid at once as before. SO IS ONE WHOSE PLAN SETS HOW HIGH IT ASKS TO
## BE (a form history's axis, by its custom_minimum_size): a place makes room for what it hides (place.gd), and the engine
## tells no holder of a hidden piece's least, so the last room's held the whole app past the window's edge.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.

## How long a frame's catching up may take before the rest wait for the next, in microseconds: a quarter of a frame at 60
## a second. One plan is never split, so the last one begun may run past it.
const FRAME_USEC := 4000
## How many times each is laid: the first draws its words at the plan's sizes, which can move the room its pieces ask for,
## and the second plans for that; once alone, the page was planned again as it was opened. Nothing moved, no plan is asked.
const TIMES := 2

static var _on_frame := -1  # the frame the time was last spent on, by all of them together
static var _spent := 0  # how much of it, in microseconds

var _planned: Container
var _left := 0  # how many times it is still to be laid
var _catching := false  # whether it is being laid now, its turn come


func _init(planned: Container) -> void:
	_planned = planned
	set_process(false)
	# never empty, for it stands before the pieces: an empty node and then a hidden piece cut a reader's list short (spoken.gd)
	add_child(Node.new())


## The room a planned stands in: its size, its scale on the screen, and how big a base pixel is drawn on the glass (easel.gd).
static func room_of(planned: Container) -> Array:
	return [planned.size, planned.get_global_transform_with_canvas().get_scale(), planned.get_viewport().get_meta(Touch.PIXEL_UM, 0.0)]


## Whether its room is another than that of its last plan, `asked_in` as planned.gd keeps it, empty before there is one.
func _moved(asked_in: Array) -> bool:
	return not asked_in.is_empty() and room_of(_planned) != asked_in.slice(0, 3)


## Whether the layout asked for now is put off: the planned is hidden, its room moved, its turn is not now, and its plan
## sets no least of its own.
func puts_off(asked_in: Array) -> bool:
	var off := not _catching and not _planned.is_visible_in_tree() and _planned.custom_minimum_size == Vector2.ZERO and _moved(asked_in)
	if off:
		_left = TIMES
		set_process(true)
	return off


## Shown, or a page it stands in: laid now, where its room has moved since its last plan.
func shown(asked_in: Array) -> void:
	if _planned.is_visible_in_tree() and _moved(asked_in):
		_left = 0
		_lay()


## Its turn, where this frame has time left.
func _process(_delta: float) -> void:
	if _on_frame != Engine.get_process_frames():
		_on_frame = Engine.get_process_frames()
		_spent = 0
	if _spent >= FRAME_USEC:
		return
	var began := Time.get_ticks_usec()
	_left -= 1
	_lay()
	_spent += Time.get_ticks_usec() - began


func _lay() -> void:
	set_process(_left > 0)
	_catching = true
	_planned.notification(Container.NOTIFICATION_SORT_CHILDREN)
	_catching = false
