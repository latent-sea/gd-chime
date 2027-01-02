extends SceneTree

## What must be true of pieces laid where a plan puts them: each piece
## stands at the plan's rect, its words at the plan's type size, and back
## at its kind's where the plan leaves it; asked again when the room moves;
## where all of it is taller than the room, the bar's room is set aside and
## the plan asked in what is left, the bar shown, holding a finger on it as
## its own (touch.gd HOLDS: its thumb is never panned), and the pieces moved up
## as it scrolls by an arrow's step or a wheel's, each drawn again where it
## now stands and the plan not asked again (it moved nothing the plan stands
## on: the optimisation review, 26 Nov); where it then fits, no bar
## shows and no room is lost to one; a piece the plan leaves out is hidden,
## a height of its own is its least, a ground may reach past it, unclipped,
## and a piece's words line up as the plan says; and a value its plan read
## moving lays it out again, with the room unchanged; shown again with nothing
## it read, its room nor its look moved, its pieces stand where the last plan
## put them and the plan is not asked again (a page come back to), but a piece
## changed while it was hidden has it asked again; and on an easel's canvas a
## window made larger or smaller at the same shape, whose canvas holds the same
## base pixels each drawn larger or smaller on the glass, has it asked again,
## shown or hidden meanwhile (T-1025: a plan in millimetres kept the last
## window's); a field's typed
## words are drawn at the plan's size, as a label's are; and a planned inside
## another keeps its own words' sizes when the one round it lays out again,
## leaving that piece's words to its kind; and with no room at all it shows no
## bar, whether it never had any or lost it, and comes back scrolled where it
## was as its room does (T-852: a sheet with no rows drew two bars) (Ian, 2026-11-06: a nested plan's
## words went small for a moment as an entry was picked). And of pages whose
## room moves together, as a window turned moves them all, the one shown is
## laid at once and those hidden a few at a time over the frames after, one
## opened before its turn laid as it is opened, a planned inside it too, and
## one whose plan sets how high it asks to be laid at once though hidden, for
## a place makes room for what it hides (T-1113). And nothing empty stands
## before its pieces, which would cut a screen reader's list short where the
## first of them is hidden (spoken.gd).
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_planned.gd
##
## The floor's look: a bar 24 thick, a step of 40. The plan stacks its two
## pieces down the room's width, each `tall` high, so how high all of it is
## is a sum worked out by hand.

const Fixture := preload("res://tests/fixture.gd")
const Verdict := preload("res://tests/verdict.gd")
const Themes := preload("res://addons/gd_chime/theme.gd")
const Desc := preload("res://addons/gd_chime/components/primitives/desc.gd")
const Planned := preload("res://addons/gd_chime/planned.gd")
const PlannedOwed := preload("res://addons/gd_chime/planned_owed.gd")
const Touch := preload("res://addons/gd_chime/touch.gd")
const Easel := preload("res://addons/gd_chime/easel.gd")

## The look's bar and step (theme_placeholders.gd).
const BAR := 24.0
const STEP := 40.0
## How many times a plan that tells what fits its room may tell it, and how many times it may be asked while it settles.
const TELLS_AT_MOST := 100
const ASKED_SETTLING := 12

var _verdict := Verdict.new()
var _asked: Array[Vector2] = []  # every room the plan was asked in, in turn


func _init() -> void:
	root.theme = Themes.new(Themes.NEUTRAL)
	await process_frame
	root.size = Vector2i(1600, 800)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await _verdict.states(_each_piece_stands_at_the_plan_s_rect_at_its_type_size)
	await _verdict.states(_taller_than_the_room_it_scrolls_with_the_bar_s_room_set_aside)
	await _verdict.states(_wider_and_taller_both_bars_show_and_the_square_where_they_meet_is_covered)
	await _verdict.states(_fitting_it_shows_no_bar_and_loses_no_room_to_one)
	await _verdict.states(_a_piece_left_out_is_hidden_its_own_height_is_its_least_and_its_ground_reaches_past_it)
	await _verdict.states(_a_value_its_plan_read_moving_lays_it_out_again)
	await _verdict.states(_a_plan_that_tells_what_fits_its_room_settles_with_its_bar)
	await _verdict.states(_a_plan_taller_in_the_whole_room_than_beside_its_bar_settles_with_it)
	await _verdict.states(_a_page_whose_own_height_moves_with_what_it_tells_settles)
	await _verdict.states(_one_page_in_one_room_looks_one_way_however_it_was_come_to)
	await _verdict.states(_shown_again_with_nothing_moved_its_last_plan_stands)
	await _verdict.states(_a_window_of_the_same_shape_and_another_size_lays_it_out_again)
	await _verdict.states(_hidden_it_comes_back_scrolled_where_it_was_left)
	await _verdict.states(_a_field_s_typed_words_are_drawn_at_the_plan_s_size)
	await _verdict.states(_a_planned_inside_another_keeps_its_words_sizes_as_the_outer_lays_out_again)
	await _verdict.states(_with_no_room_it_shows_no_bar_and_keeps_where_it_is_scrolled)
	await _verdict.states(_the_room_moved_the_page_shown_is_laid_at_once_and_those_hidden_follow)
	await _verdict.states(_a_hidden_one_that_sets_its_own_least_never_holds_the_page_shown_to_the_last_room_s)
	await _verdict.states(_nothing_empty_stands_before_its_pieces)
	quit(_verdict.deliver(get_script()))


func _a_frame_passes() -> void:
	await process_frame
	await process_frame


## A plain control of this size under the root, for a piece to be built into.
func _host(of: Vector2) -> Control:
	var host := Control.new()
	host.size = of
	root.add_child(host)
	return host


## Two pieces of words stacked down the room's width, each `tall` high, the first at type size `type`.
func _stacked(ui: RefCounted, tall: float, type: int) -> Desc:
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		_asked.append(room)
		return {"rects": [Rect2(0, 0, room.x, tall), Rect2(0, tall, room.x, tall)], "types": [type, 0], "size": Vector2(room.x, 2.0 * tall)}
	return ui.planned([ui.text("the first", Themes.WORDS).named(&"one"), ui.text("the second", Themes.WORDS).named(&"two")], plan, &"Planned").grow().named(&"planned")


## The label a text piece draws its words in.
func _words(piece: Control) -> Label:
	return Planned.labels_in(piece)[0]


func _each_piece_stands_at_the_plan_s_rect_at_its_type_size() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 400))
	_asked.clear()
	made.ui.build(_stacked(made.ui, 100.0, 37), host)
	await _a_frame_passes()
	var one: Control = made.ui.node_named(&"one")
	var two: Control = made.ui.node_named(&"two")
	_verdict.check(one.get_rect() == Rect2(0, 0, 600, 100) and two.get_rect() == Rect2(0, 100, 600, 100), "each piece at the plan's rect: %s and %s" % [one.get_rect(), two.get_rect()])
	_verdict.check(_words(one).get_theme_font_size(&"font_size") == 37, "the first's words at the plan's size, 37: %s" % _words(one).get_theme_font_size(&"font_size"))
	_verdict.check(not _words(two).has_theme_font_size_override(&"font_size"), "the second's left at its kind's size, the plan giving it none")
	host.size = Vector2(500, 400)
	await _a_frame_passes()
	_verdict.check(_asked.back() == Vector2(500, 400) and one.size.x == 500.0, "asked again in the room as it moves, and laid there: %s, %s" % [_asked.back(), one.size])
	host.free()
	made.done()


## A piece 40 mm wide by its plan, so never narrower than its word, on an easel across a window of one shape at three sizes.
func _a_window_of_the_same_shape_and_another_size_lays_it_out_again() -> void:
	var was := root.size
	root.size = Vector2i(1280, 720)
	var easel := Easel.new()
	easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	easel.reads_dpi = func() -> int: return 96
	root.add_child(easel)
	await _a_frame_passes()
	var made := Fixture.new(easel.canvas)
	var asked: Array = []
	var plan := func(room: Vector2, on: Control) -> Dictionary:
		asked.append([room, on.get_viewport().get_meta(Touch.PIXEL_UM)])
		return {"rects": [Rect2(0, 0, 40000.0 / float(on.get_viewport().get_meta(Touch.PIXEL_UM)), 40)], "types": [0], "size": Vector2(100, 40)}
	made.ui.build(made.ui.column([made.ui.column([made.ui.planned([made.ui.text("ten", Themes.WORDS).named(&"one")], plan, &"Planned").grow().named(&"planned")]).grow()]).grow(), easel.canvas)
	await _a_frame_passes()
	var planned: Control = made.ui.node_named(&"planned")
	var one: Control = made.ui.node_named(&"one")
	var holds := easel.viewport.size_2d_override
	# how wide the piece is drawn on the glass, in millimetres
	var wide := func() -> float: return one.size.x * float(easel.viewport.get_meta(Touch.PIXEL_UM)) / 1000.0
	var drawn: Array = [wide.call()]
	# larger, then as it was, each at the same shape
	for to: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = to
		await _a_frame_passes()
		drawn.append(wide.call())
	_verdict.check(easel.viewport.size_2d_override == holds and drawn.all(func(mm: float) -> bool: return absf(mm - 40.0) < 0.1), "40 mm wide on the glass at each size, the canvas holding the same %s: %s" % [holds, drawn])
	planned.visible = false
	root.size = Vector2i(1920, 1080)
	await _a_frame_passes()
	planned.visible = true
	await _a_frame_passes()
	_verdict.check(absf(wide.call() - 40.0) < 0.1, "and shown again after the window moved while it was hidden: %s mm" % wide.call())
	asked.clear()
	root.size = Vector2i(1500, 1400)
	await _a_frame_passes()
	_verdict.check(not asked.is_empty() and asked.all(func(one_asked: Array) -> bool: return one_asked == [planned.size, easel.viewport.get_meta(Touch.PIXEL_UM)]), "and to another shape, it is asked only in the room it ends with, at the size a pixel ends drawn: asked %s, ends %s" % [asked, planned.size])
	made.done()
	easel.free()
	root.size = was
	await _a_frame_passes()


func _with_no_room_it_shows_no_bar_and_keeps_where_it_is_scrolled() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 0))
	made.ui.build(_stacked(made.ui, 200.0, 0), host)
	await _a_frame_passes()
	var planned: Control = made.ui.node_named(&"planned")
	var shown := func() -> Array: return planned.bars().map(func(bar: ScrollBar) -> bool: return bar.visible)
	_verdict.check(shown.call() == [false, false], "given no height it shows neither bar: %s" % [shown.call()])
	host.size = Vector2(600, 300)
	await _a_frame_passes()
	planned.bars()[0].value = 60.0
	await _a_frame_passes()
	_verdict.check(shown.call() == [true, false], "given room for some of it, the bar down shows: %s" % [shown.call()])
	host.size = Vector2(600, 0)
	await _a_frame_passes()
	_verdict.check(shown.call() == [false, false], "its height gone again, neither shows: %s" % [shown.call()])
	host.size = Vector2(600, 300)
	await _a_frame_passes()
	_verdict.check(shown.call() == [true, false] and planned.bars()[0].value == 60.0, "and back, it is scrolled where it was: %s at %s" % [shown.call(), planned.bars()[0].value])
	host.free()
	made.done()


func _taller_than_the_room_it_scrolls_with_the_bar_s_room_set_aside() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 300))
	_asked.clear()
	made.ui.build(_stacked(made.ui, 200.0, 0), host)
	await _a_frame_passes()
	var planned: Control = made.ui.node_named(&"planned")
	var two: Control = made.ui.node_named(&"two")
	var down: ScrollBar = planned.bars()[0]
	_verdict.check(_asked.has(Vector2(600 - BAR, 300)) and two.size.x == 600 - BAR, "400 high in 300, the plan asked again 24 narrower, for the bar's room: %s; laid %s" % [_asked, two.size])
	_verdict.check(down.visible and down.get_rect() == Rect2(600 - BAR, 0, BAR, 300), "the bar shows down the right, 24 thick, the room's height: %s" % down.get_rect())
	_verdict.check(planned.bars().all(func(bar: ScrollBar) -> bool: return bar.is_in_group(Touch.HOLDS)), "and each bar holds a finger on it as its own, so its thumb drags alone and is never panned")
	var drawn: Array[Node] = planned.get_children(true)
	_verdict.check(drawn.find(planned.bars()[0]) > drawn.find(two) and drawn.find(planned.bars()[1]) > drawn.find(two) and not drawn.back().visible,
		"and both bars are drawn after every piece, over any piece scrolled into their room; the corner, after them, shows only where both do: %s"
			% [drawn.map(func(child: Node) -> String: return child.name)])
	var asked := _asked.size()
	# how often the second piece is drawn, kept where the drawing's call can count it
	var drawn_again := {"times": 0}
	two.draw.connect(func() -> void: drawn_again["times"] += 1)
	down.value += down.custom_step
	await _a_frame_passes()
	_verdict.check(is_equal_approx(two.position.y, 200.0 - STEP), "an arrow's step moves the pieces up by 40: %s" % two.position)
	_verdict.check(_asked.size() == asked and drawn_again["times"] > 0,
		"scrolled, the plan is not asked again and the piece is drawn again where it now stands: asked %d then %d, drawn %d" % [asked, _asked.size(), drawn_again["times"]])
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	planned._gui_input(wheel)
	planned._gui_input(wheel)
	planned._gui_input(wheel)
	await _a_frame_passes()
	_verdict.check(is_equal_approx(two.position.y, 200.0 - 100.0), "a wheel steps it on, and never past the end, 100 down: %s" % two.position)
	host.free()
	made.done()


func _wider_and_taller_both_bars_show_and_the_square_where_they_meet_is_covered() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 300))
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, 900, 500)], "types": [0], "size": Vector2(900, 500)}
	made.ui.build(made.ui.planned([made.ui.text("wide", Themes.WORDS).named(&"wide")], plan, &"Planned").grow().named(&"planned"), host)
	await _a_frame_passes()
	var planned: Control = made.ui.node_named(&"planned")
	var corner: Control = planned.get_children(true).back()
	var shown: Array = planned.bars().filter(func(bar: ScrollBar) -> bool: return bar.visible)
	_verdict.check(shown.size() == 2 and corner.visible and corner.get_rect() == Rect2(600 - BAR, 300 - BAR, BAR, BAR) and corner.mouse_filter == Control.MOUSE_FILTER_STOP,
		"900 by 500 in 600 by 300: both bars show, and the square where they meet is covered, after them, taking presses: %s" % corner.get_rect())
	host.free()
	made.done()


func _fitting_it_shows_no_bar_and_loses_no_room_to_one() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 300))
	_asked.clear()
	made.ui.build(_stacked(made.ui, 150.0, 0), host)
	await _a_frame_passes()
	var planned: Control = made.ui.node_named(&"planned")
	var bars: Array = planned.bars().filter(func(bar: ScrollBar) -> bool: return bar.visible)
	_verdict.check(bars.is_empty() and _asked.all(func(room: Vector2) -> bool: return room == Vector2(600, 300)), "300 high in 300: no bar, and the plan only ever asked in the whole room: %s" % [_asked])
	host.free()
	made.done()


func _a_piece_left_out_is_hidden_its_own_height_is_its_least_and_its_ground_reaches_past_it() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 300))
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, 100, 75), Rect2(100, 0, 100, 75)], "types": [0, 0], "size": Vector2(room.x, 75), "shown": [true, false], "ground": Rect2(-30, -30, room.x + 60, 105), "aligns": [HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_LEFT]}
	made.ui.build(made.ui.column([made.ui.planned([made.ui.text("shown", Themes.WORDS).named(&"one"), made.ui.text("left out", Themes.WORDS).named(&"two")], plan, &"Planned", Vector2(0, 75)).named(&"planned"), made.ui.row([]).grow()]), host)
	await _a_frame_passes()
	var planned: Control = made.ui.node_named(&"planned")
	_verdict.check(planned.size.y == 75.0 and planned.get_combined_minimum_size() == Vector2(0, 75), "its own height, 75, is its least, and a column gives it that: %s" % planned.size)
	_verdict.check(made.ui.node_named(&"one").visible and not made.ui.node_named(&"two").visible, "the piece the plan leaves out is hidden, the other shown")
	_verdict.check(_words(made.ui.node_named(&"one")).horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, "its words centred, as the plan says")
	_verdict.check(planned.laid()["ground"] == Rect2(-30, -30, 660, 105) and not planned.clip_contents, "its ground reaches 30 past it on three sides, and nothing it draws is clipped while it does not scroll: %s" % planned.laid()["ground"])
	host.free()
	made.done()


func _a_value_its_plan_read_moving_lays_it_out_again() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 300))
	var across: RefCounted = made.ui.local(100.0)
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, across.read(), 50)], "types": [0], "size": room}
	made.ui.build(made.ui.planned([made.ui.text("one", Themes.WORDS).named(&"one")], plan, &"Planned"), host)
	await _a_frame_passes()
	var one: Control = made.ui.node_named(&"one")
	var before := one.size.x
	across.set_value(250.0)
	await _a_frame_passes()
	await _a_frame_passes()
	_verdict.check(before == 100.0 and one.size.x == 250.0, "the width its plan reads moving from 100 to 250, the piece is laid again at 250 in the same room: %s then %s" % [before, one.size.x])
	host.free()
	# freed, it follows nothing more: the value moving again reaches no freed piece, which would be said as an error
	across.set_value(300.0)
	await _a_frame_passes()
	made.done()


## A plan taller than its room that tells a value of its own by the room it is asked in (Browse's search hint, fitted
## to the field's width: UW-28): laid with its bar, it settles. Asked first in the whole room each time, its first pass
## told one word and its second, the bar's room set aside, the other, each a value it read moving, so it was laid out
## again on every frame and never stood (the engine's queue ran out at 200% on a phone held upright).
func _a_plan_that_tells_what_fits_its_room_settles_with_its_bar() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 300))
	var fitted: RefCounted = made.ui.local("")
	var asked := {"times": 0}
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		asked["times"] += 1
		var now := "whole" if room.x >= 600.0 else "short"
		# told on a later frame, as a page tells what it fitted, and only where it moved; a hundred times at most, so a plan
		# that never stands is counted here rather than running the engine's queue out
		if fitted.read() != now and asked["times"] < TELLS_AT_MOST:
			fitted.set_value.call_deferred(now)
		return {"rects": [Rect2(0, 0, room.x, 400)], "types": [0], "size": Vector2(room.x, 400)}
	made.ui.build(made.ui.planned([made.ui.text("one", Themes.WORDS).named(&"one")], plan, &"Planned"), host)
	# frames for it to settle
	for frame: int in 10:
		await process_frame
	var settled: int = asked["times"]
	# twenty more, in which nothing it stands on moves
	for frame: int in 20:
		await process_frame
	_verdict.check(settled < ASKED_SETTLING and asked["times"] == settled and fitted.read() == "short", "400 high in 300, telling what fits its room, it settles with its bar: asked %d times settling, %d after, telling %s" % [settled, asked["times"] - settled, fitted.read()])
	host.free()
	made.done()


## A plan whose own told value makes it taller than the room as laid in the whole room, and fit as laid beside the bar
## (Battle's bar folded by the room it was told, 1460 wide at 125%: T-1210): it settles, keeping its bar. Given its bar
## back each time the answer beside it fitted, it was asked in the whole room, told its fold there, was too tall, took
## the bar, told the other fold, fitted, and went round for ever, until the engine's queue ran out.
func _a_plan_taller_in_the_whole_room_than_beside_its_bar_settles_with_it() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 300))
	var fitted: RefCounted = made.ui.local("whole")
	var asked := {"times": 0}
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		asked["times"] += 1
		var now := "whole" if room.x >= 600.0 else "short"
		# told on a later frame and only where it moved, a hundred times at most, so a plan that never stands is counted
		if fitted.read() != now and asked["times"] < TELLS_AT_MOST:
			fitted.set_value.call_deferred(now)
		# as last told: folded for the whole room it is taller than the room, folded for beside the bar it fits
		var tall := 400.0 if fitted.read() == "whole" else 290.0
		return {"rects": [Rect2(0, 0, room.x, tall)], "types": [0], "size": Vector2(room.x, tall)}
	made.ui.build(made.ui.planned([made.ui.text("one", Themes.WORDS).named(&"one")], plan, &"Planned"), host)
	# frames for it to settle
	for frame: int in 10:
		await process_frame
	var settled: int = asked["times"]
	# twenty more, in which nothing it stands on moves
	for frame: int in 20:
		await process_frame
	_verdict.check(settled < ASKED_SETTLING and asked["times"] == settled and fitted.read() == "short", "taller in the whole room than beside its bar, it settles with the bar: asked %d times settling, %d after, telling %s" % [settled, asked["times"] - settled, fitted.read()])
	host.free()
	made.done()


## A page whose own height moves with what its plan tells, as a bar over it that folds by the room moves it (security-
## fixes on T-1210): 290 high, in a page 280 high while it tells it was laid in the whole room and 300 while it tells it
## was laid beside the bar, it settles. Each turn a room of another size, it was asked afresh each time, what it had
## given back forgotten, and went round for ever.
func _a_page_whose_own_height_moves_with_what_it_tells_settles() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 280))
	var fitted: RefCounted = made.ui.local("whole")
	var asked := {"times": 0}
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		asked["times"] += 1
		var now := "whole" if room.x >= 600.0 else "short"
		# told on a later frame, the page's height with it, and only where it moved: a hundred times at most
		if fitted.read() != now and asked["times"] < TELLS_AT_MOST:
			fitted.set_value.call_deferred(now)
			host.set_deferred(&"size", Vector2(600, 280 if now == "whole" else 300))
		return {"rects": [Rect2(0, 0, room.x, 290)], "types": [0], "size": Vector2(room.x, 290)}
	made.ui.build(made.ui.planned([made.ui.text("one", Themes.WORDS).named(&"one")], plan, &"Planned").grow(), host)
	# frames for it to settle
	for frame: int in 10:
		await process_frame
	var settled: int = asked["times"]
	# twenty more, in which nothing it stands on moves
	for frame: int in 20:
		await process_frame
	_verdict.check(settled < ASKED_SETTLING and asked["times"] == settled, "its own height moving with what it tells, it settles: asked %d times settling, %d after, telling %s" % [settled, asked["times"] - settled, fitted.read()])
	host.free()
	made.done()


## A page that fits the whole room but would wrap taller beside a bar (290 high in 300, 310 in the 576 beside the bar)
## shows no bar, however it was come to: after a longer tab shown on it, and after a lower room, as when it is gone to
## straight (security-fixes on UW-28: the bars a plan carried from its last layout kept a needless bar for good).
func _one_page_in_one_room_looks_one_way_however_it_was_come_to() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 300))
	var tab: RefCounted = made.ui.local("long")
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		var tall := 500.0 if tab.read() == "long" else (290.0 if room.x >= 600.0 else 310.0)
		return {"rects": [Rect2(0, 0, room.x, tall)], "types": [0], "size": Vector2(room.x, tall)}
	made.ui.build(made.ui.planned([made.ui.text("one", Themes.WORDS).named(&"one")], plan, &"Planned").grow().named(&"planned"), host)
	# frames for the long tab to be laid, with its bar
	for frame: int in 5:
		await process_frame
	var planned: Control = made.ui.node_named(&"planned")
	var one: Control = made.ui.node_named(&"one")
	var long_bar: bool = planned.bars()[0].visible
	tab.set_value("short")
	# frames for the shorter tab to be laid
	for frame: int in 10:
		await process_frame
	var after_tab := [planned.bars()[0].visible, one.size.x]
	host.size = Vector2(600, 200)
	# frames for the lower room, with its bar
	for frame: int in 10:
		await process_frame
	host.size = Vector2(600, 300)
	# frames for the room as it was
	for frame: int in 10:
		await process_frame
	var after_room := [planned.bars()[0].visible, one.size.x]
	_verdict.check(long_bar and after_tab == [false, 600.0] and after_room == [false, 600.0], "290 high in 300, 310 beside a bar: no bar and the whole width after a longer tab, %s, and after a lower room, %s (the long tab's bar %s)" % [after_tab, after_room, long_bar])
	host.free()
	made.done()


func _shown_again_with_nothing_moved_its_last_plan_stands() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 400))
	_asked.clear()
	made.ui.build(_stacked(made.ui, 100.0, 37), host)
	await _a_frame_passes()
	var planned: Control = made.ui.node_named(&"planned")
	var two: Control = made.ui.node_named(&"two")
	var asked := _asked.size()
	planned.visible = false
	await _a_frame_passes()
	planned.visible = true
	await _a_frame_passes()
	_verdict.check(asked > 0 and _asked.size() == asked and two.get_rect() == Rect2(0, 100, 600, 100) and _words(made.ui.node_named(&"one")).get_theme_font_size(&"font_size") == 37,
		"hidden and shown again with nothing moved, the plan is not asked again and the pieces stand where it put them: asked %d then %d, the second at %s" % [asked, _asked.size(), two.get_rect()])
	# a piece changed while hidden asks for its room as it is shown, which plans it again
	planned.visible = false
	await _a_frame_passes()
	_words(two).text = "the second, longer"
	planned.visible = true
	await _a_frame_passes()
	_verdict.check(_asked.size() > asked, "a piece changed while it was hidden, the plan is asked again as it is shown: asked %d then %d" % [asked, _asked.size()])
	host.size = Vector2(500, 400)
	await _a_frame_passes()
	_verdict.check(_asked.back() == Vector2(500, 400) and two.size.x == 500.0, "its room moving, the plan is asked again: %s, %s" % [_asked.back(), two.size])
	host.free()
	made.done()


## A page 1000 high in a room of 400, scrolled 200 down, then hidden - a
## detail opened over it - while what its plan reads makes it short, as a
## place left reads nothing, and back again: shown again it stands 200
## down, where the reader left it (note 48: a game's page came back from a
## detail at its top).
func _hidden_it_comes_back_scrolled_where_it_was_left() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 400))
	var tall: RefCounted = made.ui.local(1000.0)
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, room.x, tall.read())], "types": [0], "size": Vector2(room.x, tall.read())}
	made.ui.build(made.ui.planned([made.ui.text("one", Themes.WORDS).named(&"one")], plan, &"Planned").grow().named(&"planned"), host)
	await _a_frame_passes()
	var planned: Control = made.ui.node_named(&"planned")
	var down: ScrollBar = planned.bars()[0]
	down.value = 200.0
	await _a_frame_passes()
	planned.visible = false
	tall.set_value(300.0)
	await _a_frame_passes()
	tall.set_value(1000.0)
	await _a_frame_passes()
	planned.visible = true
	await _a_frame_passes()
	_verdict.check(down.value == 200.0 and made.ui.node_named(&"one").position.y == -200.0, "shown again, it stands 200 down where it was left: %s, the piece at %s" % [down.value, made.ui.node_named(&"one").position.y])
	host.free()
	made.done()


func _a_field_s_typed_words_are_drawn_at_the_plan_s_size() -> void:
	var made := Fixture.new(root, {&"types_a_name": "Type a name"})
	var host := _host(Vector2(600, 300))
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, 400, 60)], "types": [33], "size": room}
	made.ui.build(made.ui.planned([made.ui.field(&"types_a_name").named(&"typed")], plan, &"Planned"), host)
	await _a_frame_passes()
	var typed: LineEdit = Planned.words_in(made.ui.node_named(&"typed").get_parent()).filter(func(one: Control) -> bool: return one is LineEdit)[0]
	_verdict.check(typed.get_theme_font_size(&"font_size") == 33, "the field's typed words at the plan's size, 33: %s" % typed.get_theme_font_size(&"font_size"))
	host.free()
	made.done()


func _a_planned_inside_another_keeps_its_words_sizes_as_the_outer_lays_out_again() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 300))
	var across: RefCounted = made.ui.local(400.0)
	var inner := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, room.x, 50)], "types": [37], "size": room}
	var outer := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, across.read(), 200)], "types": [0], "size": room}
	var held: Desc = made.ui.planned([made.ui.text("inside", Themes.WORDS).named(&"inside")], inner, &"Planned")
	made.ui.build(made.ui.planned([held], outer, &"Planned").named(&"outer"), host)
	await _a_frame_passes()
	var words := _words(made.ui.node_named(&"inside"))
	var before := words.get_theme_font_size(&"font_size")
	across.set_value(500.0)
	# the outer laid out again at once, before the inner has had a frame to lay out itself
	made.ui.node_named(&"outer").notification(Container.NOTIFICATION_SORT_CHILDREN)
	_verdict.check(before == 37 and words.has_theme_font_size_override(&"font_size") and words.get_theme_font_size(&"font_size") == 37,
		"the inner's words at its plan's 37 before and still as the outer, leaving its piece's words to their kind, lays out again: %s, then %s" % [before, words.get_theme_font_size(&"font_size")])
	host.free()
	made.done()


## Six pages over one another, the first shown, each plan taking longer than
## a frame's catching up, so at most one hidden page is laid a frame; each
## holds a planned of its own. The room turned, the last is opened while it
## still waits its turn.
func _the_room_moved_the_page_shown_is_laid_at_once_and_those_hidden_follow() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 400))
	var asked := {}  # each page's rooms, in turn
	var pages: Array[Control] = []
	# each page, its plan its room's own, with a planned of its own inside
	for at: int in 6:
		asked[at] = []
		var inner := func(room: Vector2, _on: Control) -> Dictionary:
			return {"rects": [Rect2(0, 0, room.x, 50)], "types": [0], "size": room}
		var plan := func(room: Vector2, _on: Control) -> Dictionary:
			asked[at].append(room)
			OS.delay_usec(PlannedOwed.FRAME_USEC + 1000)
			return {"rects": [Rect2(0, 0, room.x, 100)], "types": [0], "size": room}
		var held: Desc = made.ui.planned([made.ui.text("inside", Themes.WORDS).named(StringName("in %d" % at))], inner, &"Planned")
		made.ui.build(made.ui.planned([held], plan, &"Planned").named(StringName("page %d" % at)), host)
		pages.append(made.ui.node_named(StringName("page %d" % at)))
	await _a_frame_passes()
	# all but the first hidden
	for page: Control in pages.slice(1):
		page.visible = false
	await _a_frame_passes()
	var turned := Vector2(400, 600)
	var laid := func(at: int) -> bool: return asked[at].back() == turned and made.ui.node_named(StringName("in %d" % at)).size.x == 400.0
	host.size = turned
	await process_frame
	var at_once: Array = range(6).filter(func(at: int) -> bool: return asked[at].back() == turned)
	_verdict.check(laid.call(0) and at_once.size() <= 2, "the room turned, the page shown is laid whole on that frame, and of the five hidden one at most: laid %s" % [at_once])
	_verdict.check(asked[5].back() != turned, "the last still waits its turn: %s" % [asked[5]])
	pages[0].visible = false
	pages[5].visible = true
	_verdict.check(laid.call(5), "opened while it waits, it is laid as it is opened, before anything is chosen on it: asked %s" % [asked[5]])
	await process_frame
	_verdict.check(laid.call(5) and made.ui.node_named(&"in 5").is_visible_in_tree(), "and whole on that frame, the planned inside it too: inside %s wide" % made.ui.node_named(&"in 5").size.x)
	# a frame for each still waiting, and one for what is inside the last
	for frame: int in 6:
		await process_frame
	_verdict.check(range(6).all(laid), "each hidden one is laid in the frames after, whole: %s" % [asked])
	_verdict.check(range(6).all(func(at: int) -> bool: return asked[at].count(turned) == 1), "each asked once for the turn, none again: %s" % [asked])
	host.free()
	made.done()


## What it holds, given the whole of its rect, as an easel's canvas and a place
## give it (easel_canvas.gd, place.gd): its least, a hidden piece's too, where
## it `makes_room`.
class Holder extends Container:
	var makes_room := false

	func _get_minimum_size() -> Vector2:
		var least := Vector2.ZERO
		# every piece, hidden or shown
		for child: Control in get_children() if makes_room else []:
			least = least.max(child.get_combined_minimum_size())
		return least

	func _notification(what: int) -> void:
		if what == NOTIFICATION_SORT_CHILDREN:
			# every piece, hidden or shown
			for child: Control in get_children():
				fit_child_in_rect(child, Rect2(Vector2.ZERO, size))


## A page shown and one hidden in a place, each plan setting how high its page
## asks to be from how wide it is, as a form history's axis does: turned to a
## lower room, the place asks for no more than that room on the frame of the
## turn, and stands no taller than it.
func _a_hidden_one_that_sets_its_own_least_never_holds_the_page_shown_to_the_last_room_s() -> void:
	var made := Fixture.new(root)
	var canvas := Holder.new()
	var place := Holder.new()
	place.makes_room = true
	root.add_child(canvas)
	canvas.add_child(place)
	canvas.size = Vector2(1000, 800)
	# the page shown, asking for a tenth of its width, and the one hidden, for seven tenths
	for share: float in [0.1, 0.7]:
		var plan := func(room: Vector2, on: Control) -> Dictionary:
			on.custom_minimum_size.y = room.x * share
			return {"rects": [Rect2(0, 0, room.x, 50)], "types": [0], "size": room}
		made.ui.build(made.ui.planned([made.ui.text("words", Themes.WORDS)], plan, &"Planned"), place)
	await _a_frame_passes()
	(place.get_child(1) as Control).visible = false
	await _a_frame_passes()
	_verdict.check(place.get_combined_minimum_size().y == 700.0, "the place makes room for the page it hides: %s" % place.get_combined_minimum_size())
	canvas.size = Vector2(500, 400)
	await process_frame
	_verdict.check(place.get_combined_minimum_size().y == 350.0 and place.size == canvas.size, "turned, it asks for what the hidden page needs now and stands in the room, on that frame: asks %s, stands %s" % [place.get_combined_minimum_size(), place.size])
	canvas.free()
	made.done()


## Every part of its own before its first piece, internal ones among them as
## the engine tells a reader of them, holds something.
func _nothing_empty_stands_before_its_pieces() -> void:
	var made := Fixture.new(root)
	var host := _host(Vector2(600, 400))
	var plan := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, room.x, 50)], "types": [0], "size": room}
	made.ui.build(made.ui.planned([made.ui.text("words", Themes.WORDS)], plan, &"Planned").named(&"page"), host)
	await _a_frame_passes()
	var page: Planned = made.ui.node_named(&"page")
	var parts := page.get_children(true)
	var before: Array = parts.slice(0, parts.find(page.pieces()[0]))
	_verdict.check(before.all(func(part: Node) -> bool: return part.get_child_count(true) > 0), "nothing empty before its pieces: %s" % [before.map(func(part: Node) -> int: return part.get_child_count(true))])
	host.free()
	made.done()
