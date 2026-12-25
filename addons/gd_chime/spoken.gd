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
## It must never say more than the screen does: a name is no place for a
## result the reader has not been shown.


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
		DisplayServer.accessibility_update_add_action(element, DisplayServer.ACTION_CLICK, func(_given: Variant) -> void: press.call())


## What a control is called: the words it shows, after what it does where they hold no letter, or where it is told what that is `about`.
static func name_of(on: Node, does: String, about: String) -> String:
	# a word made to break between its letters has breaks no reader is to hear
	var shown := ", ".join(words(on)).replace("\u200b", "")
	var lettered := shown.to_upper() != shown.to_lower()
	if about == "" and (does == "" or lettered):
		return shown
	if does == "":
		return about + (", " + shown if lettered else "")
	return does + (": " if about + shown != "" else "") + about + (", " if about != "" and shown != "" else "") + shown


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
