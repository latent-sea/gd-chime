extends SceneTree

## What must be true of what a screen reader is told, beyond a control's own name.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_spoken.gd
##
## Proved here: a list of parts is made whole - the part before a hidden one
## holding parts is given one to hold where it shows and holds nothing, the
## hidden ones between them passed over, and is given it once however often it
## is told; a part before a shown one, a hidden empty one or the first is left
## as it is; the canvas an app stands on, and a plan, do so as they are told
## by the engine; a drawing says the lines it was given for the value it draws,
## and one given none says nothing; what is put in is internal, so a walk of the pieces never meets it;
## a press's words are left to its name, its label told to no reader, while words standing alone and a figure the name leaves
## out keep theirs; a word made to break between its letters is told without the breaks, alone, in a press or in a drawing's lines, and one
## with none is left to the engine;
## and with no reader running a frame shown or hidden describes nothing.
##
## The engine's own fault this goes round is seen only from a reader's side: the
## game's tests ask Linux's accessibility bus for the list itself.

const Spoken := preload("res://addons/gd_chime/spoken.gd")
const Canvas := preload("res://addons/gd_chime/easel_canvas.gd")
const Themes := preload("res://addons/gd_chime/theme.gd")
const Fixture := preload("res://tests/fixture.gd")
const Verdict := preload("res://tests/verdict.gd")

var _verdict := Verdict.new()


func _initialize() -> void:
	await process_frame
	await _verdict.states(_a_part_that_would_cut_the_list_is_given_one_to_hold)
	await _verdict.states(_one_that_would_not_is_left_as_it_is)
	await _verdict.states(_the_canvas_does_so_as_the_engine_tells_it)
	await _verdict.states(_a_plan_does_so_too)
	await _verdict.states(_a_drawing_says_the_words_it_was_given_for_what_it_draws_now)
	await _verdict.states(_a_press_s_words_are_told_once)
	await _verdict.states(_a_word_made_to_break_is_told_whole)
	await _verdict.states(_with_no_reader_a_frame_shown_describes_nothing)
	quit(_verdict.deliver(get_script()))


## A box holding a part, or none, shown or hidden.
static func box(holds: bool, shown: bool) -> Container:
	var made := VBoxContainer.new()
	made.visible = shown
	if holds:
		made.add_child(Control.new())
	return made


## The parts put in a parent, which is told, and how many each then holds, its own internal ones among them.
func _held(parts: Array, times := 1, on: Node = VBoxContainer.new()) -> Array:
	root.add_child(on)
	# each part, in the order given
	for part: Node in parts:
		on.add_child(part)
	# told as often as asked, a frame between
	for time: int in times:
		if on is Canvas:
			on._notification(Node.NOTIFICATION_ACCESSIBILITY_UPDATE)
		else:
			Spoken.list_whole(on)
		await process_frame
	var held := parts.map(func(part: Node) -> int: return part.get_child_count(true))
	_verdict.check(parts.all(func(part: Node) -> bool: return part.get_child_count() == part.get_children().size() and part.get_children().all(func(one: Node) -> bool: return one is Control)), "nothing put in is met by a walk of the pieces")
	on.queue_free()
	await process_frame
	return held


func _a_part_that_would_cut_the_list_is_given_one_to_hold() -> void:
	_verdict.check(await _held([Node.new(), box(true, false)]) == [1, 1], "an empty part shown before a hidden one holding parts is given one to hold")
	_verdict.check(await _held([Node.new(), box(true, false)], 3) == [1, 1], "and only one, however often it is told")
	_verdict.check(await _held([Node.new(), box(false, false), box(true, false)]) == [1, 0, 1], "a hidden empty one between them is passed over")
	_verdict.check(await _held([box(true, false), Node.new(), Node.new(), box(true, false), box(true, false)]) == [1, 0, 1, 1, 1], "the last shown before each run of hidden ones, and no other")


func _one_that_would_not_is_left_as_it_is() -> void:
	_verdict.check(await _held([box(true, true), box(true, false)]) == [1, 1], "one that holds a part already is left as it is")
	_verdict.check(await _held([Node.new(), box(true, true)]) == [0, 1], "so is one before a shown part")
	_verdict.check(await _held([Node.new(), box(false, false)]) == [0, 0], "and one before a hidden part that holds nothing")


func _the_canvas_does_so_as_the_engine_tells_it() -> void:
	_verdict.check(await _held([Node.new(), box(true, false)], 1, Canvas.new()) == [1, 1], "the canvas an app stands on does so as the engine tells it")


func _a_plan_does_so_too() -> void:
	var host := Control.new()
	host.size = Vector2(300, 200)
	root.add_child(host)
	var made := Fixture.new(root)
	var plan := func(_room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, 50, 50), Rect2(0, 50, 50, 50)], "types": [0, 0], "size": Vector2(50, 100), "shown": [true, false]}
	var planned: Control = made.ui.build(made.ui.planned([made.ui.canvas(func(_on: Control, _now: Variant) -> void: pass), made.ui.row([made.ui.text("left out", Themes.WORDS)])], plan, &"Planned"), host)
	await process_frame
	await process_frame
	var pieces: Array = planned.pieces()
	planned._notification(Node.NOTIFICATION_ACCESSIBILITY_UPDATE)
	await process_frame
	_verdict.check(not pieces[1].visible and pieces[0].get_child_count(true) == 1 and pieces[0].get_child_count() == 0, "a drawing before a piece the plan leaves out is given one to hold")
	host.free()
	made.done()


func _a_drawing_says_the_words_it_was_given_for_what_it_draws_now() -> void:
	var host := Control.new()
	root.add_child(host)
	var made := Fixture.new(root)
	var nothing := func(_on: Control, _now: Variant) -> void: pass
	var says: Control = made.ui.build(made.ui.canvas(nothing, 3).tells(func(now: Variant) -> Array: return ["%d drawn" % now, "and a line more"]), host)
	var silent: Control = made.ui.build(made.ui.canvas(nothing, 3), host)
	await process_frame
	await process_frame
	_verdict.check(says.get_told() == ["3 drawn", "and a line more"] and silent.get_told() == [], "a drawing told what to say says it of the value it draws, and one told nothing says nothing: %s %s" % [says.get_told(), silent.get_told()])
	host.free()
	made.done()


func _with_no_reader_a_frame_shown_describes_nothing() -> void:
	var frame := SubViewportContainer.new()
	var inside := Control.new()
	frame.add_child(inside)
	root.add_child(frame)
	Spoken.frame_told(frame, CanvasItem.NOTIFICATION_VISIBILITY_CHANGED)
	_verdict.check(not is_accessibility_enabled() and inside.accessibility_description == "" and not frame.has_meta(Spoken.MARKED), "with no reader running a frame shown describes nothing")
	frame.queue_free()
	await process_frame


func _a_press_s_words_are_told_once() -> void:
	var host := Control.new()
	root.add_child(host)
	var made := Fixture.new(root)
	var local: Object = made.ui.local(0)
	var parts: Array = [made.ui.press_local(local, 1, [made.ui.text("Open", Themes.WORDS)]), made.ui.text("Open", Themes.WORDS), made.ui.press_local(local, 2, [made.ui.text("5", Themes.WORDS)]).about("Emma"),
		made.ui.press_local(local, 3, [made.ui.text("5", Themes.WORDS)]).about("Room 15"), made.ui.press_local(local, 4, [made.ui.text("5", Themes.WORDS)]).about("Room 5")]
	var clock := made.ui.build(made.ui.press_local(local, 5, [made.ui.text("Closed", Themes.WORDS)]).about("Shop"), host)
	var one := func(on: Node) -> Label: return on.find_children("*", "Label", true, false)[0]
	var told := parts.map(func(part: Object) -> Label: return one.call(made.ui.build(part, host)))
	await process_frame
	# the engine's telling, which comes only with a reader
	for label: Label in told + [one.call(clock)]:
		label.get_parent()._notification(Node.NOTIFICATION_ACCESSIBILITY_UPDATE)
	await process_frame
	_verdict.check(told.map(_left_out) == [true, false, false, false, false],
		"a press's words are its name's alone; words by themselves, a figure its name leaves out, and one found only within another figure or in what the press is about, are still told: %s" % [told.map(_left_out)])
	var closed: bool = _left_out(one.call(clock))
	one.call(clock).text = "0:41"
	var ticking: bool = _left_out(one.call(clock))
	one.call(clock).text = "Closed"
	_verdict.check(closed and not ticking and _left_out(one.call(clock)), "a label whose words come to be left out of its press's name is told again, and left to the name once it says them: %s %s" % [closed, ticking])
	_verdict.check([["5", "15"], ["5", "1.5"], ["41", "0:41"], ["5", "-5"], ["Page", "Pages"], ["(i)", "The (i)"], ["Open", "Open, Open"]].map(func(pair: Array) -> int: return Spoken.times(pair[0], pair[1])) == [0, 0, 0, 0, 0, 1, 2],
		"words stand whole in a name, or not at all")
	host.free()
	made.done()


func _a_word_made_to_break_is_told_whole() -> void:
	var made := Fixture.new(root)
	var host := Control.new()
	root.add_child(host)
	var name := made.ui.local("Kadin")
	var label: Label = made.ui.build(made.ui.text(made.ui.bound(func() -> String: return name.read()), Themes.WORDS), host).find_children("*", "Label", true, false)[0]
	await process_frame
	label.get_parent()._notification(Node.NOTIFICATION_ACCESSIBILITY_UPDATE)
	await process_frame
	var plain: bool = label.get_script() == null
	name.set_value(Spoken.MARK.join("Kadin".split("")))
	await process_frame
	label.get_parent()._notification(Node.NOTIFICATION_ACCESSIBILITY_UPDATE)
	await process_frame
	_verdict.check(plain and label.get_script() == Spoken.Unsaid and label.text.length() == 9, "a word with breaks is told by a label that leaves them out, and drawn as it was; one with none is left to the engine: %s, %s" % [plain, label.get_script()])
	_verdict.check(not Spoken.is_said(label), "and standing alone it is still told")
	host.free()
	made.done()


## Whether a reader is not told this label, since the name of its press says it: a label made one that asks, and what it answers.
static func _left_out(label: Label) -> bool:
	return label.get_script() == Spoken.Unsaid and Spoken.is_said(label)
