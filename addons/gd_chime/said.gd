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
## THEY WAIT FOR THE FOCUS TO SETTLE. A page that opens says what it is and
## puts the keys on its first press, and a reader stops speaking as the focus
## moves: words told a moment before it did were lost to it (measured, 29 Dec:
## a pop-up's first line 0 to 16 ms before its press took the focus). So the
## first of them is told once the focus has stood where it is for SETTLES, or
## has moved about for MOST; the others follow it.
##
## IT IS A PART OF THE WINDOW THAT NOBODY SEES: it draws nothing, takes no press
## and no room, and is made the first time there is something to say. It holds
## the words only until the reader has been told them, so a list of the page
## has nothing of it.
##
## What it says must be on the screen too, or be a plain word for what the
## screen shows; and it is said as a thing changes, never again on a timer.

const Easel := preload("easel.gd")

const HELD := &"gd_chime_said"  # what the window holds it by
## How long the focus stands before words are told, in ms, and over how many frames at the least: a page lays itself out before it
## gives the focus, in frames that may be slow. And the longest a focus kept moving holds them.
const SETTLES := 100
const FRAMES := 6
const MOST := 1000

var _waiting: PackedStringArray = []
var _saying := ""
var _on := 0  # the control the focus was last seen on, by id; 0 for none
var _came := 0  # when the words waiting came, in ms
var _still := [0, 0]  # since when the focus has stood there, in ms, and for how many frames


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
	# a game paused still says so
	process_mode = Node.PROCESS_MODE_ALWAYS


## The engine runs whatever has a _process from here on: this only while words wait.
func _ready() -> void:
	set_process(not _waiting.is_empty())


func _waits(words: String) -> void:
	# the first of them waits for the focus; one come while others are being said, or wait, comes after them
	if _waiting.is_empty() and _saying == "":
		_came = Time.get_ticks_msec()
		_still = [_came, 0]
		_on = _focused()
		set_process(true)
	_waiting.append(words)


## Run only while words wait: the focus looked at, and the words told once it has settled.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var on := _focused()
	_still = [_still[0], _still[1] + 1] if on == _on else [now, 0]
	_on = on
	if _still[1] >= FRAMES and now - _still[0] >= SETTLES or now - _came >= MOST:
		set_process(false)
		queue_accessibility_update()


## The control the keys are on in this window, by id: an app's own, or the window's.
func _focused() -> int:
	var on := Easel.focus_in(get_window()) if is_inside_tree() else null
	on = get_viewport().gui_get_focus_owner() if on == null and is_inside_tree() else on
	return on.get_instance_id() if on != null else 0


func _notification(what: int) -> void:
	if what != NOTIFICATION_ACCESSIBILITY_UPDATE:
		return
	# the words said last are taken back, unsaid, before the next, so the same words are said again when they come again
	if _saying != "" or _waiting.is_empty() or is_processing():
		_saying = ""
	else:
		_saying = _waiting[0]
		_waiting.remove_at(0)
	var part := get_accessibility_element()
	DisplayServer.accessibility_update_set_role(part, DisplayServer.ROLE_STATIC_TEXT)
	DisplayServer.accessibility_update_set_value(part, _saying)
	DisplayServer.accessibility_update_set_live(part, DisplayServer.LIVE_POLITE if _saying != "" else DisplayServer.LIVE_OFF)
	if _saying != "" or not _waiting.is_empty() and not is_processing():
		queue_accessibility_update.call_deferred()
