extends SceneTree

## What must be true of the focus as a reader walks or points, and of what a screen reader is told of a press.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_by_keys.gd
##
## With no easel the engine's word stands: a control given the focus draws
## it. Once an easel hears the window, a control given the focus draws
## nothing until a key walks it, draws it then, and stops as a button of the
## mouse or a finger goes down; typing and Enter change nothing (by_keys.gd).
## A press is called the words it shows; one showing none, or a mark alone,
## is called what its action does; one told what its action is about says
## both, then what it shows, and is told again as that moves; one that sets a local, having no action, is told
## what it is about in a mark's place, and told again as that moves; and breaks put between a word's letters are not
## told (spoken.gd). A focus freed as the key that left it where it was is taken raises nothing (by_keys.gd). A field
## is called what its line does. Page down moves a page by its room less
## what is held over its top and at its foot and an arrow's step, and again while held, End to
## its foot, Page up and Home back; Home in a line typed into is the line's; and
## a page asked to be left still stays; a page at its end, Page down moves the
## next on the screen and Page up comes back the same way, the focus on either's
## press starts there; and a pad's right stick moves them the same while it is
## held over, and stops as it is let go; and a page showing none of itself is no page to
## either, nor stops the stick moving the others (page_keys.gd; T-952). A scroll
## down, which hides the engine's bar and draws its own mark, is a page to both;
## one showing all it holds, or going across alone, is none; moved so with the
## focus on a row in it, it stays where it was moved, until the focus walks on,
## and at its end the next page is gone on to (T-954). A page wider than its room goes across, by its room less
## the column held at its left and a step, by Shift with Page down and Page up, and by the stick pushed sideways, whichever
## way it is over the further moving it alone; neither moves it down, nor do the others move it across (T-1114).

const Fixture := preload("res://tests/fixture.gd")
const Themes := preload("res://addons/gd_chime/theme.gd")
const Desc := preload("res://addons/gd_chime/components/primitives/desc.gd")
const ByKeys := preload("res://addons/gd_chime/by_keys.gd")
const Verdict := preload("res://tests/verdict.gd")

const BREAK := "\u200b"

var _verdict := Verdict.new()


func _init() -> void:
	root.theme = Themes.new(Themes.NEUTRAL)
	await process_frame
	root.size = Vector2i(400, 400)
	await _verdict.states(_the_focus_is_drawn_for_a_reader_walking_it_and_never_for_one_pointing)
	await _verdict.states(_a_focus_freed_as_its_key_is_taken_raises_nothing)
	await _verdict.states(_a_press_is_called_what_it_shows_or_what_it_does_and_what_that_is_about)
	await _verdict.states(_a_press_setting_a_local_is_called_its_words_or_for_a_mark_what_it_is_about)
	await _verdict.states(_page_keys_move_a_page_by_what_it_shows_and_leave_a_line_and_a_page_left_still_alone)
	await _verdict.states(_what_is_held_at_the_foot_is_no_room_to_read_by)
	await _verdict.states(_at_a_page_s_end_the_next_is_moved_by_keys_and_by_a_pad_s_stick)
	await _verdict.states(_a_page_of_no_height_is_passed_over)
	await _verdict.states(_a_scroll_down_is_a_page)
	await _verdict.states(_a_scroll_with_the_focus_in_it_stays_where_it_is_moved)
	await _verdict.states(_a_page_wider_than_its_room_goes_across_by_shift_and_by_the_stick)
	quit(_verdict.deliver(get_script()))


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event


func _the_focus_is_drawn_for_a_reader_walking_it_and_never_for_one_pointing() -> void:
	var made := Fixture.new(root, {&"adds": "add one"})
	made.answer([&"adds"])
	made.ui.start(made.ui.app(&"app", [made.ui.pressable(&"adds", {}, [made.ui.text("Add")]).named(&"it")]))
	var press: Control = made.ui.node_named(&"it")
	press.grab_focus()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var landing := InputEventScreenTouch.new()
	landing.pressed = true
	var typed := _key(KEY_K)
	var seen: Array = []
	# each thing heard in turn, and how many boxes the press then draws: its own, and the focus over it
	for heard: Variant in [null, "an easel", typed, _key(KEY_TAB), typed, _key(KEY_ENTER), click, typed, _key(KEY_DOWN), landing]:
		if heard is String:
			ByKeys.told = true
			press.queue_redraw()
		elif heard != null:
			ByKeys.hears(heard, root)
		await process_frame
		await process_frame
		seen.append(press.get_drawn().size())
	_verdict.check(seen == [2, 1, 1, 2, 2, 2, 1, 1, 2, 1], "drawn with no easel, then only from a key that walks to a press of the mouse or a finger: %s" % [seen])
	ByKeys.told = false
	made.done()


## Every error the engine raises, counted while it is caught.
class ErrorsCounted extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		count += 1


func _a_focus_freed_as_its_key_is_taken_raises_nothing() -> void:
	var made := Fixture.new(root, {&"adds": "add one"})
	made.answer([&"adds"])
	made.ui.start(made.ui.app(&"app", [made.ui.pressable(&"adds", {}, [made.ui.text("Add")]).named(&"it")]))
	var press: Control = made.ui.node_named(&"it")
	press.grab_focus()
	ByKeys.told = true
	var errors := ErrorsCounted.new()
	OS.add_logger(errors)
	ByKeys.hears(_key(KEY_TAB), root)
	press.free()
	await process_frame
	await process_frame
	OS.remove_logger(errors)
	_verdict.check(errors.count == 0, "the focus a Tab left where it was, freed before the frame ends, raises no error: %d" % errors.count)
	ByKeys.told = false
	made.done()


func _a_press_is_called_what_it_shows_or_what_it_does_and_what_that_is_about() -> void:
	var made := Fixture.new(root, {&"adds": "add one", &"types": "name it"})
	made.answer([&"adds", &"types"])
	var ui := made.ui
	var named := ui.local("Emma")
	var who := ui.bound(func() -> String: return named.read())
	var parts: Array = [ui.pressable(&"adds", {}, [ui.text("Go"), ui.text("on")]), ui.pressable(&"adds"), ui.pressable(&"adds", {}, [ui.text("+")]), ui.pressable(&"adds").about("Persuasion"),
		ui.pressable(&"adds", {}, [ui.text("Bid")]).about(who), ui.pressable(&"adds", {}, [ui.text(BREAK.join(["E", "m", "m", "a"]))])]
	# each named by its place among them
	for at: int in parts.size():
		parts[at].named(StringName("p%d" % at))
	ui.start(ui.app(&"app", [ui.column(parts + [ui.field(&"types").named(&"line")])]))
	await process_frame
	var called: Array = range(parts.size()).map(func(at: int) -> String: return ui.node_named(StringName("p%d" % at)).get_spoken())
	_verdict.check(called == ["Go, on", "add one", "add one: +", "add one: Persuasion", "add one: Emma, Bid", "Emma"], "each press called so: %s" % [called])
	# what one is about moved, and nothing else of it: drawn again, which is when its reader is told
	var drawn: int = ui.node_named(&"p4").refresh_count
	var others: int = ui.node_named(&"p3").refresh_count
	named.set_value("Persuasion")
	await process_frame
	await process_frame
	_verdict.check(ui.node_named(&"p4").refresh_count > drawn and ui.node_named(&"p3").refresh_count == others and ui.node_named(&"p4").get_spoken() == "add one: Persuasion, Bid", "its reader is told again as what it is about moves, and no other press's: drawn %d times, then %d" % [drawn, ui.node_named(&"p4").refresh_count])
	var line: Control = ui.node_named(&"line").find_children("*", "LineEdit", true, false)[0]
	_verdict.check(line.accessibility_name == "name it", "and a line typed into, what it does: %s" % line.accessibility_name)
	made.done()


## A press that sets a local has no action to be called by: it is called its words, or for a mark alone what it is about.
func _a_press_setting_a_local_is_called_its_words_or_for_a_mark_what_it_is_about() -> void:
	var made := Fixture.new(root, {})
	var ui := made.ui
	var local := ui.local(1)
	var who := ui.local("Emma")
	var parts: Array = [ui.press_local(local, 2, [ui.text("›")]).about(local.map(func(now: int) -> String: return "Next: %d" % now)), ui.press_local(local, 3, [ui.text("Three")]), ui.press_local(local, 4, [ui.text("Four")]).about("Of five"),
		ui.press_local(local, 5, [ui.text("›")]).about(who.map(func(now: String) -> String: return "Next: " + now))]
	# each named by its place among them
	for at: int in parts.size():
		parts[at].named(StringName("p%d" % at))
	ui.start(ui.app(&"app", [ui.column(parts)]))
	await process_frame
	var told := func() -> Array: return range(parts.size()).map(func(at: int) -> String: return ui.node_named(StringName("p%d" % at)).get_spoken())
	var before: Array = told.call()
	ui.node_named(&"p0").pressed()
	await process_frame
	# what one is about moved, and nothing else of it: drawn again, which is when its reader is told
	var drawn: int = ui.node_named(&"p3").refresh_count
	who.set_value("Persuasion")
	await process_frame
	await process_frame
	_verdict.check(ui.node_named(&"p3").refresh_count > drawn and told.call()[3] == "Next: Persuasion", "its reader is told again as what it is about moves, its own local standing still: drawn %d times, then %d" % [drawn, ui.node_named(&"p3").refresh_count])
	_verdict.check(before.slice(0, 3) == ["Next: 1", "Three", "Of five, Four"] and told.call()[0] == "Next: 2", "called so, and again as what it is about reads now: %s, then %s" % [before, told.call()])
	made.done()


## A page 2000 high in a window of 400, the look's step 40: a room is 400, and Page down goes 360.
func _page_keys_move_a_page_by_what_it_shows_and_leave_a_line_and_a_page_left_still_alone() -> void:
	var made := Fixture.new(root, {&"types": "name it"})
	made.answer([&"types"])
	var ui := made.ui
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, room.x, 2000), Rect2(0, 60, room.x, 40)], "types": [0, 0], "size": Vector2(room.x, 2000)}
	ui.start(ui.app(&"app", [ui.planned([ui.surface(Themes.SURFACE), ui.field(&"types").named(&"line")], plan, &"Planned").named(&"page").grow()]))
	await process_frame
	await process_frame
	var bar: ScrollBar = ui.node_named(&"page").bars()[0]
	(ui.node_named(&"line").find_children("*", "LineEdit", true, false)[0] as LineEdit).release_focus()
	var held := _key(KEY_PAGEDOWN)
	held.echo = true
	var seen: Array = []
	# each key in turn, and how far down the page then stands
	for key: InputEventKey in [_key(KEY_PAGEDOWN), held, _key(KEY_PAGEUP), _key(KEY_END), _key(KEY_PAGEDOWN), _key(KEY_HOME), _key(KEY_PAGEUP)]:
		root.push_input(key)
		await process_frame
		seen.append(bar.value)
	_verdict.check(seen == [360.0, 720.0, 360.0, 1600.0, 1600.0, 0.0, 0.0], "Page down, held, Page up, End, past it, Home, before it: %s" % [seen])
	bar.value = 100.0
	ui.node_named(&"line").start_typing()
	await process_frame
	root.push_input(_key(KEY_HOME))
	await process_frame
	_verdict.check(bar.value == 100.0, "Home in a line typed into moves its caret, not the page: %s" % bar.value)
	root.push_input(_key(KEY_PAGEDOWN))
	await process_frame
	_verdict.check(bar.value == 460.0, "Page down there moves the page: %s" % bar.value)
	ByKeys.left_still[&"app"] = true
	root.push_input(_key(KEY_PAGEDOWN))
	await process_frame
	_verdict.check(bar.value == 460.0, "a page asked to be left still stays: %s" % bar.value)
	ByKeys.left_still.erase(&"app")
	made.done()


## A page of 2000 in a window of 400, 50 of it held over its top and its last 100 held at its foot, a ground and a press on that:
## 250 are left to read by, so Page down goes 210, less the look's step of 40; and a press walked to that stands behind the
## foot is brought up clear of it, one that stands in the foot moving nothing.
func _what_is_held_at_the_foot_is_no_room_to_read_by() -> void:
	var made := Fixture.new(root, {&"goes": "Go"})
	made.answer([&"goes"])
	var ui := made.ui
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, room.x, 2000), Rect2(0, 310, 60, 40), Rect2(0, 0, room.x, 50), Rect2(0, 300, room.x, 100), Rect2(0, 330, 60, 40)], "types": [0, 0, 0, 0, 0], "size": Vector2(room.x, 2000),
			"held": [Vector2.ZERO, Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.ONE]}
	var press := func(named: StringName) -> Desc: return ui.pressable(&"goes", {}, [ui.text("Go")]).named(named)
	ui.start(ui.app(&"app", [ui.planned([ui.surface(Themes.SURFACE), press.call(&"behind"), ui.surface(Themes.SURFACE), ui.surface(Themes.SURFACE), press.call(&"in it")], plan, &"Planned").named(&"page").grow()]))
	await process_frame
	await process_frame
	var page: Control = ui.node_named(&"page")
	var bar: ScrollBar = page.bars()[0]
	root.push_input(_key(KEY_PAGEDOWN))
	await process_frame
	_verdict.check(bar.value == 210.0, "Page down goes on by the room between what is held, less a step: %s" % bar.value)
	bar.value = 0.0
	await process_frame
	ByKeys.told = true
	ByKeys.hears(_key(KEY_TAB), root)
	var stood: Array = []
	# each press walked to, as an easel says it is, and where the page then stands
	for named: StringName in [&"in it", &"behind"]:
		var to: Control = ui.node_named(named)
		to.grab_focus()
		ByKeys.follow(to, Rect2(Vector2.ZERO, to.size))
		await process_frame
		await process_frame
		stood.append(bar.value)
	var ends: float = (ui.node_named(&"behind") as Control).get_global_rect().end.y - page.global_position.y
	_verdict.check(stood[0] == 0.0 and stood[1] > 0.0 and ends <= 300.0, "a press walked to behind the foot is brought up clear of it, and one in it moves nothing: %s, ending at %s" % [stood, ends])
	ByKeys.told = false
	made.done()


## The pad's right stick pushed this far down, or up; or across, by its other axis.
func _stick(over: float, axis: JoyAxis = JOY_AXIS_RIGHT_Y) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = over
	# through the engine's own input, which is asked where the stick stands
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## A page of 700 in a window of 400 holding, at its foot, a list of 500 in a box of 200, and beside that one of 300 in 200.
func _at_a_page_s_end_the_next_is_moved_by_keys_and_by_a_pad_s_stick() -> void:
	var made := Fixture.new(root, {&"goes": "Go"})
	made.answer([&"goes"])
	var ui := made.ui
	var list := func(tall: float, named: StringName) -> Desc:
		return ui.planned([ui.surface(Themes.SURFACE), ui.pressable(&"goes", {}, [ui.text("Go")])], func(room: Vector2, _on: Control) -> Dictionary:
			return {"rects": [Rect2(0, 0, room.x, tall), Rect2(0, 0, 60, 40)], "types": [0, 0], "size": Vector2(room.x, tall)}, &"Planned").named(named)
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 500, 200, 200), Rect2(200, 500, 150, 200)], "types": [0, 0], "size": Vector2(room.x, 700)}
	ui.start(ui.app(&"app", [ui.planned([list.call(500.0, &"left"), list.call(300.0, &"right")], plan, &"Planned").named(&"page").grow()]))
	await process_frame
	await process_frame
	var bars: Array = [&"page", &"left", &"right"].map(func(named: StringName) -> ScrollBar: return ui.node_named(named).bars()[0])
	var stand := func() -> Array: return bars.map(func(bar: ScrollBar) -> float: return roundf(bar.value))
	if root.gui_get_focus_owner() != null:
		root.gui_get_focus_owner().release_focus()
	var seen: Array = []
	# to every end and one press past the last, then back to every top
	for key: Key in [KEY_END, KEY_END, KEY_END, KEY_END, KEY_HOME, KEY_HOME, KEY_HOME, KEY_HOME]:
		root.push_input(_key(key))
		await process_frame
		seen.append(stand.call())
	_verdict.check(seen == [[300.0, 0.0, 0.0], [300.0, 300.0, 0.0], [300.0, 300.0, 100.0], [300.0, 300.0, 100.0], [300.0, 300.0, 0.0], [300.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]],
		"End goes on to each list as the one before is at its end, and Home back: %s" % [seen])
	(ui.node_named(&"right").find_children("*", "Control", true, false).filter(func(part: Node) -> bool: return part.get("action") == &"goes")[0] as Control).grab_focus()
	await process_frame
	root.push_input(_key(KEY_END))
	await process_frame
	_verdict.check(stand.call()[2] == 100.0 and stand.call()[1] == 0.0, "with the focus in a list, that one is moved first: %s" % [stand.call()])
	# each back to its top, and the focus let go
	for bar: ScrollBar in bars:
		bar.value = 0.0
	root.gui_get_focus_owner().release_focus()
	_stick(1.0)
	var limit := Time.get_ticks_msec() + 10000
	# held over until every one is at its end
	while stand.call() != [300.0, 300.0, 100.0] and Time.get_ticks_msec() < limit:
		await process_frame
	_verdict.check(stand.call() == [300.0, 300.0, 100.0], "the right stick held down moves each in turn to its end: %s" % [stand.call()])
	_stick(-1.0)
	# held up a little, until the last has moved back
	while stand.call()[2] == 100.0 and Time.get_ticks_msec() < limit:
		await process_frame
	_stick(0.0)
	await process_frame
	var left: Array = stand.call()
	await create_timer(0.3).timeout
	_verdict.check(left[2] < 100.0 and stand.call() == left, "pushed up it goes back, and let go it stops: %s, then %s" % [left, stand.call()])
	made.done()


## A list of 500 in a box of 200, and after it one of 500, wider than its box too, in a box no taller than its bar across,
## which leaves what it shows no height.
func _a_page_of_no_height_is_passed_over() -> void:
	var made := Fixture.new(root, {})
	var ui := made.ui
	var list := func(wide: float, named: StringName) -> Desc:
		return ui.planned([ui.surface(Themes.SURFACE)], func(_room: Vector2, _on: Control) -> Dictionary:
			return {"rects": [Rect2(0, 0, wide, 500)], "types": [0], "size": Vector2(wide, 500)}, &"Planned").named(named)
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, 200, 200), Rect2(0, 200, 200, 10)], "types": [0, 0], "size": room}
	ui.start(ui.app(&"app", [ui.planned([list.call(100.0, &"open"), list.call(600.0, &"shut")], plan, &"Planned").named(&"page").grow()]))
	await process_frame
	await process_frame
	var open: ScrollBar = ui.node_named(&"open").bars()[0]
	var shut: ScrollBar = ui.node_named(&"shut").bars()[0]
	_verdict.check(shut.page == 0.0 and shut.max_value == 500.0 and shut.visible, "one list shows none of its 500: %s of %s, its bar shown %s" % [shut.page, shut.max_value, shut.visible])
	# to the open one's end, and once more past it
	for press: int in 2:
		root.push_input(_key(KEY_END))
		await process_frame
	_verdict.check(open.value == 300.0 and shut.value == 0.0, "End moves the list with a height, and never the one with none: %s, %s" % [open.value, shut.value])
	shut.value = 0.0
	_stick(1.0)
	await create_timer(0.3).timeout
	_stick(-1.0)
	var limit := Time.get_ticks_msec() + 5000
	# held up until the open one is back at its top
	while open.value > 0.0 and Time.get_ticks_msec() < limit:
		await process_frame
	_stick(0.0)
	await process_frame
	_verdict.check(open.value == 0.0 and shut.value == 0.0, "the stick held down at its end, then up, brings it back to its top: %s, %s" % [open.value, shut.value])
	made.done()


## A box of 200 holding forty lines, one holding three, and one going across alone past its room.
func _a_scroll_down_is_a_page() -> void:
	var made := Fixture.new(root, {})
	var ui := made.ui
	var lines := func(count: int) -> Desc: return ui.column(range(count).map(func(at: int) -> Desc: return ui.text("Line %d" % at)))
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, 200, 100), Rect2(0, 100, 200, 50), Rect2(0, 150, 200, 200)], "types": [0, 0, 0], "size": room}
	ui.start(ui.app(&"app", [ui.planned([ui.scroll(lines.call(3), null, &"down").named(&"short"), ui.scroll(ui.row(range(40).map(func(at: int) -> Desc: return ui.text("Tab %d" % at))), null, &"across").named(&"across"),
		ui.scroll(lines.call(40), null, &"down").named(&"long")], plan, &"Planned").grow()]))
	await process_frame
	await process_frame
	var bars: Array = [&"short", &"across", &"long"].map(func(named: StringName) -> ScrollBar: return (ui.node_named(named) as ScrollContainer).get_v_scroll_bar())
	var long: ScrollBar = bars[2]
	var foot := long.max_value - long.page
	var seen: Array = []
	# each key in turn, and where the long one then stands
	for key: Key in [KEY_PAGEDOWN, KEY_PAGEUP, KEY_END, KEY_HOME]:
		root.push_input(_key(key))
		await process_frame
		seen.append(long.value)
	_verdict.check(foot > 200.0 and seen[0] == 160.0 and seen[1] == 0.0 and seen[2] == foot and seen[3] == 0.0, "Page down, its room of 200 less the look's step of 40, then up, End and Home move a scroll down of %s: %s" % [long.max_value, seen])
	_stick(1.0)
	var limit := Time.get_ticks_msec() + 5000
	# held over until it has moved
	while long.value == 0.0 and Time.get_ticks_msec() < limit:
		await process_frame
	_stick(0.0)
	await process_frame
	_verdict.check(long.value > 0.0 and bars[0].value == 0.0 and bars[1].value == 0.0, "the right stick moves it, and never one showing all it holds or going across alone: %s" % [bars.map(func(bar: ScrollBar) -> float: return bar.value)])
	made.done()


## A box of 200 holding forty presses, the focus on one, and after it a planned list of 500 in 100.
func _a_scroll_with_the_focus_in_it_stays_where_it_is_moved() -> void:
	var made := Fixture.new(root, {&"goes": "Go"})
	made.answer([&"goes"])
	var ui := made.ui
	var rows: Array = range(40).map(func(at: int) -> Desc: return ui.pressable(&"goes", {"at": at}, [ui.text("Row %d" % at)]))
	var after := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, room.x, 500)], "types": [0], "size": Vector2(room.x, 500)}
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, 200, 200), Rect2(0, 200, 200, 100)], "types": [0, 0], "size": room}
	ui.start(ui.app(&"app", [ui.planned([ui.scroll(ui.column(rows), null, &"down").named(&"long"), ui.planned([ui.surface(Themes.SURFACE)], after, &"Planned").named(&"after")], plan, &"Planned").grow()]))
	await process_frame
	await process_frame
	var scroll: ScrollContainer = ui.node_named(&"long")
	var long := scroll.get_v_scroll_bar()
	var next: ScrollBar = ui.node_named(&"after").bars()[0]
	var foot := long.max_value - long.page
	if root.gui_get_focus_owner() != null:
		root.gui_get_focus_owner().release_focus()
	root.push_input(_key(KEY_TAB))
	await process_frame
	var lit := root.gui_get_focus_owner()
	var seen: Array = []
	# each key pressed and let go in one frame, and where the two stand once the page has settled
	for key: Key in [KEY_PAGEDOWN, KEY_PAGEDOWN, KEY_END, KEY_END, KEY_HOME, KEY_HOME]:
		root.push_input(_key(key))
		var let_go := _key(key)
		let_go.pressed = false
		root.push_input(let_go)
		# a few frames to settle in
		for frame: int in 5:
			await process_frame
		seen.append([long.value, next.value])
	_verdict.check(lit != null and scroll.is_ancestor_of(lit) and foot > 400.0 and seen == [[160.0, 0.0], [320.0, 0.0], [foot, 0.0], [foot, 400.0], [foot, 0.0], [0.0, 0.0]],
		"with the focus on a row, Page down, End and Home leave it where they moved it, then go on to the next page and back: %s of %s" % [seen, foot])
	_stick(1.0)
	var limit := Time.get_ticks_msec() + 5000
	# held over until it is well past the row with the focus
	while long.value < 300.0 and Time.get_ticks_msec() < limit:
		await process_frame
	_stick(0.0)
	await process_frame
	var left := long.value
	# a few frames to settle in
	for frame: int in 5:
		await process_frame
	_verdict.check(left >= 300.0 and long.value == left, "the stick moves it past the row with the focus, and let go it stays: %s, then %s" % [left, long.value])
	root.push_input(_key(KEY_TAB))
	# a few frames to settle in
	for frame: int in 5:
		await process_frame
	_verdict.check(scroll.get_global_rect().grow(0.5).encloses(root.gui_get_focus_owner().get_global_rect()), "the focus walked on, its row is back in sight: %s" % [root.gui_get_focus_owner().get_global_rect()])
	made.done()


## A page of 2000 by 1000 in a window of 400, a column of 90 held at its left, and over it a heading of 300 held both ways.
func _a_page_wider_than_its_room_goes_across_by_shift_and_by_the_stick() -> void:
	var made := Fixture.new(root, {})
	var ui := made.ui
	var plan := func(_room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, 2000, 1000), Rect2(0, 0, 90, 1000), Rect2(0, 0, 300, 30)], "types": [0, 0, 0], "size": Vector2(2000, 1000), "held": [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE]}
	ui.start(ui.app(&"app", [ui.planned([ui.surface(Themes.SURFACE), ui.surface(Themes.SURFACE), ui.surface(Themes.SURFACE)], plan, &"Planned").named(&"page").grow()]))
	await process_frame
	await process_frame
	var bars: Array = ui.node_named(&"page").bars()
	var stand := func() -> Vector2: return Vector2(bars[1].value, bars[0].value)
	var step: float = bars[1].page - 90.0 - bars[1].custom_step
	var most: float = bars[1].max_value - bars[1].page
	var shifted := func(code: Key) -> InputEventKey:
		var key := _key(code)
		key.shift_pressed = true
		return key
	var seen: Array = []
	# Page down with Shift twice, back once, on past the end, and Page up with Shift past the start
	for key: InputEventKey in [shifted.call(KEY_PAGEDOWN), shifted.call(KEY_PAGEDOWN), shifted.call(KEY_PAGEUP)] + range(12).map(func(_time: int) -> InputEventKey: return shifted.call(KEY_PAGEDOWN)) + [shifted.call(KEY_HOME), _key(KEY_PAGEUP)]:
		root.push_input(key)
		await process_frame
		seen.append(stand.call())
	_verdict.check(step > 100.0 and seen.slice(0, 3) == [Vector2(step, 0), Vector2(2.0 * step, 0), Vector2(step, 0)], "Shift with Page down goes right by the room beside the held column less a step, %s, and with Page up back: %s" % [step, seen.slice(0, 3)])
	_verdict.check(seen[-3] == Vector2(most, 0) and seen[-1] == Vector2(most, 0), "to its last column and no further, Shift with Home and Page up alone moving it no way across: %s of %s" % [seen.slice(-3), most])
	# the page back at its start, and the stick over to the right, a little askew
	bars[1].value = 0.0
	_stick(0.4)
	_stick(1.0, JOY_AXIS_RIGHT_X)
	var limit := Time.get_ticks_msec() + 10000
	# held over until the last column is shown
	while stand.call().x < most and Time.get_ticks_msec() < limit:
		await process_frame
	_verdict.check(stand.call() == Vector2(most, 0), "the right stick pushed right moves it across to its end, and not down though a little askew: %s" % stand.call())
	_stick(-1.0, JOY_AXIS_RIGHT_X)
	# held back a little
	while stand.call().x == most and Time.get_ticks_msec() < limit:
		await process_frame
	_stick(0.0, JOY_AXIS_RIGHT_X)
	_stick(0.0)
	await process_frame
	var left: Vector2 = stand.call()
	await create_timer(0.3).timeout
	_verdict.check(left.x < most and stand.call() == left, "pushed left it goes back, and let go it stops: %s, then %s" % [left, stand.call()])
	made.done()
