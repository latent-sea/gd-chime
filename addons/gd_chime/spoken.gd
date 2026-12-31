extends RefCounted

## What a screen reader is told of a control a person presses: that it is a
## button, what it is called, whether it can be used and is the one chosen,
## and how to press it.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## THE ENGINE TELLS A READER OF ITS OWN BUTTONS AND LABELS, AND OF NOTHING
## DRAWN BY A SCRIPT, so a control built here was a nameless box. Whatever is
## pressed calls told() on the engine's NOTIFICATION_ACCESSIBILITY_UPDATE,
## which comes only while a screen reader is running: nobody else pays, but
## for the reading of what a press is about as it draws, so that its moving
## draws the press again and its reader is told.
##
## ITS NAME IS THE WORDS IT SHOWS, all of them, as a sighted reader has them.
## One showing none, or only a mark or a figure (a cross, an arrow, a 5), is
## called what its action does, in the register's words (actions.gd), then
## whatever it shows. One told what its action is about (Desc.about) says both
## first, since a picture shows no name: "Open the book: Emma". One with no
## action, which only sets a local, is told what it is about in place of a
## mark: "Next: Emma", never "›".
##
## Measured on 4.6.2: the engine speaks to the readers of Windows, macOS and
## Linux, and to none on Android, iOS or the web.
##
## A HIDDEN PART WITH PARTS INSIDE IT CAN CUT A READER'S LIST SHORT. Measured
## on 4.6.2 through Linux's accessibility bus, in a project with nothing else in
## it: a shown part holding nothing that a reader skips - a plain node, a
## drawing - and then a hidden one holding parts, and whatever comes after is
## never listed. Where the shown one holds anything at all, all of it is. So
## whoever keeps pages or pieces hidden (easel_canvas.gd, planned.gd) has a
## plain node put in each shown one that would cut the list (list_whole). A
## reader is told nothing of it, and nothing is drawn or laid out for it.
##
## AND ONE HIDDEN AFTER IT WAS SHOWN STAYS IN THE LIST till it is told again,
## measured the same way: the engine's own button tells itself, a label or a
## container does not. So the kinds here queue their own telling on
## NOTIFICATION_VISIBILITY_CHANGED, which does nothing without a reader, and
## list_whole tells again whichever hidden part it meets. Only the part hidden
## is told: what is inside goes with it.
##
## WHAT IS BUILT WHILE IT IS HIDDEN IS NOT KNOWN TO A READER ONCE IT IS SHOWN, on
## Linux, and letting it go then ends the link as well: only what changes as an
## app's frame (easel.gd), a page or a piece of one is shown is looked at, and what
## stands in it need not (AccessKit's issue 657): a phone turned shows pieces its other shape hid, and
## leaving that page ended the game (T-917). So as one is shown each control in it is given a
## description of nothing to say, MARK, taken away again once it has been told
## (frame_told).
##
## WHAT IS SCROLLED OUT OF SIGHT IS LISTED TOO, as every row of a list is on any page. Told that a part cuts off what stands
## outside it, which the engine says of each that does, AccessKit leaves out of the list whatever is out of sight; and scrolled
## into sight it was unknown, as above, so that leaving a page scrolled down ended the game (T-917). So no part here says it.
##
## A PRESS'S WORDS ARE HEARD ONCE, as its name. The engine tells a reader of the label that draws them as well, so it is
## made one no reader comes to (once): the label alone and never what holds it, for a hidden part holding others can cut
## the list, as above, and a hidden label was measured not to, whatever stood beside it. Words the name does not say are
## still told by their label: whether it says them is asked each time the label or its press is told, since either may
## change (a clock's "Closed" that comes to say "0:41"), and they must stand whole in the name, no 5 found in a 15, and once
## more than in what the press is about. Measured on the same bus: a label silenced and then told again is back in the list.
##
## It must never say more than the screen does: a name is no place for a
## result the reader has not been shown.

## A description a reader says nothing for: spaces of no width, one more each time up to MARKS, so never the last one again. And
## between a word's letters one is where it may break: drawn as nothing, and told to no reader, who might spell the word out by it.
const MARK := "\u200b"
const MARKS := 4
## What a frame is marked with while what it holds wears MARK.
const MARKED := &"gd_chime_reader_marked"
const Spoken := preload("spoken.gd")  # this script, for the class in it to ask
const OutOfReach := preload("out_of_reach.gd")  # a press from the list stopped where a hand's would be

static var _marks := 0  # how many times a frame has been marked
static var _marked_last: Array = [-1, 0]  # the frame number one was last marked in, and which: what stands in it is marked with it


## A label told without its words' breaks and, in a press, only while the press's name does not say its words.
class Unsaid extends Label:
	func _notification(what: int) -> void:
		if what == NOTIFICATION_ACCESSIBILITY_UPDATE:
			DisplayServer.accessibility_update_set_value(get_accessibility_element(), text.replace(MARK, ""))
			DisplayServer.accessibility_update_set_flag(get_accessibility_element(), DisplayServer.FLAG_HIDDEN, Spoken.is_said(self) or not is_visible_in_tree())


## `on` told to the reader as a button of this name; `chosen` null for one that is never the one chosen.
static func told(on: Control, name: String, usable: bool, chosen: Variant, press: Callable) -> void:
	named(on, name, usable, press)
	if chosen != null:
		DisplayServer.accessibility_update_set_checked(on.get_accessibility_element(), chosen)


## `on` told to the reader as a button of this name.
static func named(on: Control, name: String, usable: bool, press: Callable) -> void:
	var element := on.get_accessibility_element()
	DisplayServer.accessibility_update_set_role(element, DisplayServer.ROLE_BUTTON)
	DisplayServer.accessibility_update_set_name(element, name)
	DisplayServer.accessibility_update_set_flag(element, DisplayServer.FLAG_DISABLED, not usable)
	if usable:
		DisplayServer.accessibility_update_add_action(element, DisplayServer.ACTION_CLICK, func(_given: Variant) -> void: OutOfReach.guarded(on, press).call())
	# each label its name may have come to say, or no longer says, told again after it
	for label: Label in on.find_children("*", "Label", true, false):
		if label is Unsaid:
			label.queue_accessibility_update.call_deferred()


## What a control is called: the words it shows, after what it does where they hold no letter, or where it is told what that is `about`.
static func name_of(on: Node, does: String, about: String) -> String:
	var shown := ", ".join(words(on)).replace(MARK, "")
	var lettered := shown.to_upper() != shown.to_lower()
	if about == "" and (does == "" or lettered):
		return shown
	if does == "":
		return about + (", " + shown if lettered else "")
	return does + (": " if about + shown != "" else "") + about + (", " if about != "" and shown != "" else "") + shown


## What a label says told without its breaks, and left to the press it stands in, if any, while the press's name says it (is_said);
## asked as whoever draws the label is told on NOTIFICATION_ACCESSIBILITY_UPDATE, so only while a reader runs. The press is
## told again with it: its words may have moved.
static func once(label: Label) -> void:
	var press := _press_of(label)
	# once the engine has told every part, since it is going through them now
	if press != null or label.text.contains(MARK) and label.get_script() == null:
		_unsaid.call_deferred(label.get_instance_id())
	if press != null:
		press.queue_accessibility_update.call_deferred()


static func _unsaid(id: int) -> void:
	var label := instance_from_id(id) as Label
	if label != null and label.get_script() == null:
		label.set_script(Unsaid)
	if label != null:
		label.queue_accessibility_update()


## The press a label stands in, the nearest one outward, or none.
static func _press_of(label: Label) -> Node:
	var press := label.get_parent()
	# outward to the press, if there is one
	while press != null and not press.has_method("get_spoken"):
		press = press.get_parent()
	return press


## Whether the press a label stands in says its words in its name now: more often than what it is about says them.
static func is_said(label: Label) -> bool:
	var press := _press_of(label)
	var says := label.text.strip_edges().replace(MARK, "")
	return press != null and says != "" and times(says, press.get_spoken()) > (times(says, press.get_about()) if press.has_method("get_about") else 0)


## How many times `says` stands whole in `name`: no letter or figure straight before or after it, nor a figure's sign, or its
## point, comma or colon with more of it beyond.
static func times(says: String, name: String) -> int:
	var whole := RegEx.create_from_string("(?<![\\p{L}\\p{N}+−-])(?<!\\p{N}[.,:/])\\Q" + says.replace("\\E", "\\E\\\\E\\Q") + "\\E(?![\\p{L}\\p{N}])(?![.,:/]\\p{N})")
	return whole.search_all(name).size()


## Every word showing in a control, in the order it is built.
static func words(on: Node) -> PackedStringArray:
	var all := PackedStringArray()
	# each part of it that shows, with what is inside it
	for part: Node in on.get_children():
		if part is CanvasItem and not part.visible:
			continue
		var says: String = part.text if part is Label else part.get_text() if part.has_method("get_text") else ""
		if says.strip_edges() != "":
			all.append(says.strip_edges())
		else:
			all.append_array(words(part))
	return all


## `on` told to the reader as these lines of words, one part each: `parts`, the ones it told before, are kept and said again, as
## the engine's own lists keep theirs; those it has now.
static func tell_lines(on: Control, parts: Array[RID], lines: Array) -> Array[RID]:
	var told := parts.filter(DisplayServer.accessibility_has_element)
	# one more for each line it has no part for
	while told.size() < lines.size():
		told.append(DisplayServer.accessibility_create_sub_element(on.get_accessibility_element(), DisplayServer.ROLE_STATIC_TEXT))
	# and those over let go, once this telling is done: the engine lets go of none during it, and a reader kept them (T-1028)
	var over: Array = told.slice(lines.size())
	if not over.is_empty():
		told.resize(lines.size())
		(func() -> void: over.filter(DisplayServer.accessibility_has_element).map(DisplayServer.accessibility_free_element)).call_deferred()
		on.queue_accessibility_update.call_deferred()
	# each line, its words the part's value, as the engine tells a label's
	for at: int in lines.size():
		DisplayServer.accessibility_update_set_role(told[at], DisplayServer.ROLE_STATIC_TEXT)
		DisplayServer.accessibility_update_set_value(told[at], lines[at].replace(MARK, ""))
		# MARK with the rest of the page as it is shown, or a line built while it was hidden is not known (frame_told)
		DisplayServer.accessibility_update_set_description(told[at], on.accessibility_description)
	return told


## `on`'s parts listed whole though some are hidden, told on each NOTIFICATION_ACCESSIBILITY_UPDATE of its own, so only while a
## reader runs: a part hidden or shown later tells it again.
static func list_whole(on: Node) -> void:
	var last: Node = null  # the last shown part, while it holds nothing and nothing after it does
	# each part in order, internal ones among them, as the engine lists them
	for part: Node in on.get_children(true):
		if not _hidden(part):
			last = part if part.get_child_count(true) == 0 else null
			continue
		part.queue_accessibility_update.call_deferred()
		if last != null and part.get_child_count(true) > 0:
			# once the engine has told every part, as above, since it is going through them now
			_holds_one.call_deferred(last.get_instance_id())
			last = null


## The part of this id given a plain node to hold, where it is still there and holds nothing: internal, so no walk of its pieces meets it.
static func _holds_one(id: int) -> void:
	var part := instance_from_id(id) as Node
	if part != null and part.get_child_count(true) == 0:
		part.add_child(Node.new(), false, Node.INTERNAL_MODE_BACK)


## An app's frame, a page or a piece holding others, as each of its notifications comes: a reader told it is hidden, or shown
## with all it holds. Nothing without one. Everything in what is shown hears that it is, after it, and is marked with it already.
static func frame_told(frame: Control, what: int) -> void:
	if what == Node.NOTIFICATION_ACCESSIBILITY_UPDATE and frame.clip_contents:
		DisplayServer.accessibility_update_set_flag(frame.get_accessibility_element(), DisplayServer.FLAG_CLIPS_CHILDREN, false)
	if what == Node.NOTIFICATION_ACCESSIBILITY_UPDATE and frame.has_meta(MARKED):
		frame.remove_meta(MARKED)
		_mark.call_deferred(frame.get_instance_id(), "")
	if what != CanvasItem.NOTIFICATION_VISIBILITY_CHANGED or not frame.is_inside_tree() or not frame.get_tree().is_accessibility_enabled():
		return
	frame.queue_accessibility_update()
	var around := instance_from_id(_marked_last[1]) as Node if _marked_last[0] == Engine.get_process_frames() else null
	if frame.is_visible_in_tree() and (around == null or not around.is_ancestor_of(frame)):
		_marked_last = [Engine.get_process_frames(), frame.get_instance_id()]
		frame.set_meta(MARKED, true)
		_marks += 1
		_mark(frame.get_instance_id(), MARK.repeat(_marks % MARKS + 1))


## Every control in the frame of this id described by `words`, where it still stands.
static func _mark(id: int, words: String) -> void:
	var frame := instance_from_id(id) as Control
	# each control in it, however deep
	for part: Control in frame.find_children("*", "Control", true, false) if frame != null else []:
		part.accessibility_description = words
		part.queue_accessibility_update()


static func _hidden(part: Node) -> bool:
	return part is CanvasItem and not (part as CanvasItem).visible
