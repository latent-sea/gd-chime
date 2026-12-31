extends RefCounted

## Whether a hand could press a control now, for a press that comes from a screen reader's list.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## A PRESS FROM THE LIST GOES STRAIGHT TO THE CONTROL: the engine hands it over whatever lies on top, where a hand's press and
## a key's are stopped on the way. So a page under a pop-up, whose every press the applier switches off (applier.gd), and one
## in a game paused beneath a notice could still be pressed by ear. Whoever takes a reader's press asks this as it lands, and
## does nothing where it says so. A control that takes no pointer itself (MOUSE_FILTER_IGNORE) reads the same switched off or
## not, so it must not be asked of one: none that a reader presses is. It is asked then and never kept: nothing is told again as a pop-up comes and goes.


## Whether `on` is past a hand's reach: paused, or in a place switched off under what is raised over it.
static func is_so(on: Control) -> bool:
	return not on.can_process() or on.mouse_filter != on.get_mouse_filter_with_override()


## `press` made one that does nothing while `on` is out of reach.
static func guarded(on: Control, press: Callable) -> Callable:
	return func() -> void:
		if not is_so(on):
			press.call()
