extends Control

## Words said to a screen reader as something happens: a thing paused, a result
## come. A reader reads a page as its user moves about it, so what changes
## without them is told in no other way.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## say(on, words) says them once, by a reader, when it has finished what it is
## saying; with none running it does nothing at all. Words said in the same
## frame are each said, in the order they came.
##
## IT IS A PART OF THE WINDOW THAT NOBODY SEES: it draws nothing, takes no press
## and no room, and is made the first time there is something to say. It holds
## the words only until the reader has been told them, so a list of the page
## has nothing of it.
##
## What it says must be on the screen too, or be a plain word for what the
## screen shows; and it is said as a thing changes, never again on a timer.

const HELD := &"gd_chime_said"  # what the window holds it by

var _waiting: PackedStringArray = []
var _saying := ""


## `words` said to a screen reader where one runs, from the window `on` is in.
static func say(on: Node, words: String) -> void:
	if words.strip_edges() == "" or not on.is_inside_tree() or not on.get_tree().is_accessibility_enabled():
		return
	var window := on.get_tree().root
	var said: Variant = window.get_meta(HELD) if window.has_meta(HELD) else null
	# made anew where whoever empties the window has let it go
	if not is_instance_valid(said):
		said = new()
		window.set_meta(HELD, said)
		# after whatever stands: a window's first node is asked for the focus
		window.add_child.call_deferred(said)
	said._waits(words)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _waits(words: String) -> void:
	_waiting.append(words)
	queue_accessibility_update()


func _notification(what: int) -> void:
	if what != NOTIFICATION_ACCESSIBILITY_UPDATE:
		return
	# the words said last are taken back, unsaid, before the next, so the same words are said again when they come again
	if _saying != "" or _waiting.is_empty():
		_saying = ""
	else:
		_saying = _waiting[0]
		_waiting.remove_at(0)
	var part := get_accessibility_element()
	DisplayServer.accessibility_update_set_role(part, DisplayServer.ROLE_STATIC_TEXT)
	DisplayServer.accessibility_update_set_value(part, _saying)
	DisplayServer.accessibility_update_set_live(part, DisplayServer.LIVE_POLITE if _saying != "" else DisplayServer.LIVE_OFF)
	if _saying != "" or not _waiting.is_empty():
		queue_accessibility_update.call_deferred()
