extends SceneTree

## What must be true of the arrows walking a page that scrolls: a planned piece (planned.gd) longer than its room, a
## list of cards, each a press with smaller presses laid over it, and a foot press under the page, as a list of cards
## stands on a phone held sideways, its room showing one card and a sliver of the next.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_walk_inside.gd
##
## Down, pressed from the first card, comes to every card in turn before it leaves the page for the foot, however
## little of the next card the room shows; the page is scrolled to each card walked to. Up from the last card comes
## back through every row to the first. Each smaller press laid over a card is reached by the arrows from its card, and back.
## Down past the last card leaves the page, for the foot. Along a bar that does not scroll, its presses in two groups
## with a gap between and a press under the gap's near side, Right comes to every press of the bar in turn, and Left
## back, before anything under it. Down from a table that walks its own parts (by_keys.gd WALKED_INSIDE), taller than
## the room and scrolled to its foot, goes from the part the keys are on: to the press laid over the table under its
## last row, never aside to a press beside it. A press laid over another is reached from the press it lies over,
## never in its place: Down from a tab above a row comes to the row, though the row's (i) stands nearer the tab, and
## Right from the row then comes to its (i). On a page that scrolls, Right from the first of two presses side by side
## comes to the second, never to a small press on the row below, though that one's middle stands a hair to the right.
## Down from a table's last row comes to a link laid over that row, a little below and aside of the row's middle.
## Along a bar under a room that clips a table taller than it, Right comes to the next press of the bar: the part of
## the table the room hides, under the bar, is not a press the bar's presses are laid over. Down from the first of two
## presses side by side comes to a line as wide as both under them, though its middle stands further aside than down.
## In a list that scrolls inside a planned page holding a press under the list, Down from a card comes to the next card,
## though the room hides it whole and the press under the list stands nearer: the inner piece says first. Down from a
## tab over the end of a slider and a press beside it comes to the press, whose middle stands nearer the tab's. Right
## from the first of two wide presses side by side comes to the second, never a small press above the second's far half.
## In a list an engine scroll container holds, inside a planned page, Down from the last row its room shows comes to the
## next row, though the room hides it and a press under the list stands nearer. Right from a pager's ‹ comes across the
## row to its ›, never down to a table near under the row: one in line before any aside. From a link laid over a
## table, Down comes to the next link down the table, never back to the table under it. Left from a settings row comes
## to the (i) laid over its left part before a press beyond the row's edge. Left along a row of tabs comes to each tab
## in turn, never down to a press as wide as the page just under them. The page's own bar is no stop of Tab's, nor while a
## screen reader runs, when the engine makes a bar one: it has nothing to say there (planned_bars.gd).

const Fixture := preload("res://tests/fixture.gd")
const Themes := preload("res://addons/gd_chime/theme.gd")
const ByKeys := preload("res://addons/gd_chime/by_keys.gd")
const Verdict := preload("res://tests/verdict.gd")
const Easel := preload("res://addons/gd_chime/easel.gd")

## How many rows, how far apart they stand, and the window, held sideways: the page's room shows one row and part of
## the next, as a phone's does. A row is a picture press, a magnifier over its corner, and a wide press beside it.
const CARDS := 6
const STRIDE := 250.0
const PICTURE := Rect2(0.0, 0.0, 380.0, 180.0)
const SMALL := Rect2(310.0, 10.0, 60.0, 60.0)
const WIDE := Rect2(400.0, 150.0, 380.0, 60.0)
const WINDOW := Vector2i(800, 400)

var _verdict := Verdict.new()
var _easel: Easel


## A table that walks its own parts, as a game's are (by_keys.gd WALKED_INSIDE): the keys on its last row of parts, a
## line of its own under it, which says where it is in the table's own pixels as walked() does.
class Walked extends Control:
	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		add_to_group(&"gd_chime_walked_inside")

	func walked() -> Array:
		return [Rect2(0.0, size.y - 120.0, size.x, 60.0), "the last row"]


func _init() -> void:
	root.theme = Themes.new(Themes.NEUTRAL)
	await process_frame
	root.size = WINDOW
	await _verdict.states(_down_walks_every_card_before_it_leaves_the_page_and_up_comes_back)
	await _verdict.states(_a_smaller_press_laid_over_a_card_is_reached_from_it)
	await _verdict.states(_along_a_bar_the_arrows_come_to_each_of_its_presses_before_what_is_under_it)
	await _verdict.states(_down_from_a_table_walking_its_own_parts_goes_from_the_part_the_keys_are_on)
	await _verdict.states(_a_press_laid_over_another_is_reached_from_it_never_in_its_place)
	await _verdict.states(_right_comes_to_the_press_beside_not_one_below_it)
	await _verdict.states(_down_from_a_table_comes_to_a_link_on_its_last_row)
	await _verdict.states(_a_press_over_what_a_room_hides_is_not_laid_over_it)
	await _verdict.states(_down_comes_to_a_wide_press_under_whose_middle_stands_aside)
	await _verdict.states(_the_inner_of_two_planned_pieces_says_first)
	await _verdict.states(_down_from_a_tab_comes_to_the_press_under_it_not_a_slider_aside)
	await _verdict.states(_right_comes_to_the_wide_press_beside_not_a_small_one_above_it)
	await _verdict.states(_a_scroll_container_inside_a_planned_piece_says_first)
	await _verdict.states(_right_comes_across_a_row_before_down_to_what_is_near)
	await _verdict.states(_from_a_link_on_a_table_down_comes_to_the_next_link)
	await _verdict.states(_left_from_a_row_comes_to_its_own_i_before_a_press_beyond)
	await _verdict.states(_left_along_tabs_comes_to_each_tab_before_a_press_below)
	await _verdict.states(_the_pages_own_bar_is_no_stop_of_tabs)
	quit(_verdict.deliver(get_script()))


## One press of an arrow, down and up, as the keyboard sends it, a few frames given to it.
func _pressed(code: Key) -> void:
	# down, then up
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		root.push_input(key)
	await process_frame
	await process_frame


## The page, built on an easel as an application stands: CARDS rows in a planned page over a foot press, each row its
## picture press, the small press over the picture's corner, and the wide press beside it, each named for its row.
func _page() -> Fixture:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var row := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [PICTURE, SMALL, WIDE], "types": [0, 0, 0], "size": Vector2(room.x, WIDE.end.y)}
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": range(CARDS).map(func(at: int) -> Rect2: return Rect2(0.0, at * STRIDE, room.x, WIDE.end.y)),
			"types": range(CARDS).map(func(_at: int) -> int: return 0), "size": Vector2(room.x, (CARDS - 1) * STRIDE + WIDE.end.y)}
	var rows: Array = range(CARDS).map(func(at: int) -> RefCounted:
		return ui.planned([ui.pressable(&"opens", {"at": at}, [ui.text("Card %d" % at)]).named(StringName("card %d" % at)),
			ui.pressable(&"opens", {"at": at}, [ui.text("?")]).named(StringName("small %d" % at)),
			ui.pressable(&"opens", {"at": at}, [ui.text("Pair")]).named(StringName("wide %d" % at))], row, &"Planned"))
	ui.start(ui.app(&"app", [ui.column([ui.planned(rows, page, &"Planned").named(&"page").grow(),
		ui.pressable(&"opens", {"at": -1}, [ui.text("All pairs")]).named(&"foot")])]))
	# frames for the plans to lay out and the bar to be set aside
	for frame: int in 6:
		await process_frame
	return made


## The name of the press holding the focus, as the page named it, or none.
func _lit(made: Fixture) -> String:
	var on := _easel.viewport.gui_get_focus_owner()
	var names: Array = ["foot"] + range(CARDS).reduce(func(all: Array, at: int) -> Array: return all + ["card %d" % at, "small %d" % at, "wide %d" % at], [])
	# each name the page gave, for the press holding the focus
	for name: String in names:
		if made.ui.node_named(StringName(name)) == on:
			return name
	return "none"


func _down_walks_every_card_before_it_leaves_the_page_and_up_comes_back() -> void:
	var made: Fixture = await _page()
	made.ui.node_named(&"card 0").grab_focus()
	var walked: Array = []
	# Down, more times than there are presses on the page, each press noted where it is new
	for step: int in CARDS * 4:
		await _pressed(KEY_DOWN)
		walked.append(_lit(made))
	var cards_first: Array = walked.filter(func(lit: String) -> bool: return lit.begins_with("card")).reduce(func(seen: Array, lit: String) -> Array: return seen if lit in seen else seen + [lit], ["card 0"])
	var reached_foot: int = walked.find("foot")
	_verdict.check(cards_first == range(CARDS).map(func(at: int) -> String: return "card %d" % at),
		"Down comes to every card in turn: %s" % [walked])
	_verdict.check(reached_foot > walked.find("card %d" % (CARDS - 1)) and walked.find("card %d" % (CARDS - 1)) >= 0,
		"and leaves the page for the foot only after the last card: %s" % [walked])
	var page: Control = made.ui.node_named(&"page")
	made.ui.node_named(&"card %d" % (CARDS - 1)).grab_focus()
	await process_frame
	await process_frame
	var last: Control = made.ui.node_named(&"card %d" % (CARDS - 1))
	_verdict.check(page.get_global_rect().intersects(last.get_global_rect()), "the page is scrolled to the last card walked to: %s in %s" % [last.get_global_rect(), page.get_global_rect()])
	var back: Array = ["card %d" % (CARDS - 1)]
	# Up from the last card, until the first card or as many steps as there are presses
	for step: int in CARDS * 4:
		await _pressed(KEY_UP)
		back.append(_lit(made))
	_verdict.check(range(CARDS).all(func(at: int) -> bool: return back.any(func(lit: String) -> bool: return lit.ends_with(" %d" % at))),
		"Up from the last card comes back through every row to the first: %s" % [back])
	made.done()
	_easel.free()


func _a_smaller_press_laid_over_a_card_is_reached_from_it() -> void:
	var made: Fixture = await _page()
	var reached: Array = []
	# each of the first two cards: from it, each arrow once, back to the card each time
	for at: int in 2:
		var lit: Array = []
		# each arrow from the card, for the press it comes to
		for code: Key in [KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_LEFT]:
			made.ui.node_named(&"card %d" % at).grab_focus()
			await process_frame
			await _pressed(code)
			lit.append(_lit(made))
		reached.append(lit)
	_verdict.check(reached.all(func(lit: Array) -> bool: return lit.any(func(one: String) -> bool: return one.begins_with("small"))),
		"the small press over a card's corner is reached from the card by an arrow: %s" % [reached])
	made.ui.node_named(&"small 1").grab_focus()
	await process_frame
	var from_small: Array = []
	# from the small press, each arrow once
	for code: Key in [KEY_LEFT, KEY_DOWN]:
		made.ui.node_named(&"small 1").grab_focus()
		await process_frame
		await _pressed(code)
		from_small.append(_lit(made))
	_verdict.check(from_small.any(func(one: String) -> bool: return one == "card 1" or one == "wide 1"),
		"and from it the arrows come back into its own card: %s" % [from_small])
	made.done()
	_easel.free()


## A bar 91 high across the window, which does not scroll: three square presses at its left, a gap, three wide ones at
## its right; under it a press beside the third square's foot, nearer that square on the window than the first wide one.
func _along_a_bar_the_arrows_come_to_each_of_its_presses_before_what_is_under_it() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var rects: Array = [Rect2(12, 8, 75, 75), Rect2(117, 8, 75, 75), Rect2(222, 8, 75, 75), Rect2(650, 8, 160, 75), Rect2(840, 8, 170, 75), Rect2(1040, 8, 160, 75)]
	var bar := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": rects, "types": rects.map(func(_one: Rect2) -> int: return 0), "size": Vector2(room.x, 91.0)}
	var under := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(247, 39, 75, 75)], "types": [0], "size": Vector2(room.x, 200.0)}
	var presses: Array = range(rects.size()).map(func(at: int) -> RefCounted: return ui.pressable(&"opens", {"at": at}, [ui.text("%d" % at)]).named(StringName("bar %d" % at)))
	ui.start(ui.app(&"app", [ui.column([ui.planned(presses, bar, &"Planned", Vector2(0.0, 91.0)),
		ui.planned([ui.pressable(&"opens", {"at": -1}, [ui.text("-")]).named(&"under")], under, &"Planned").grow()])]))
	# frames for the plans to lay out
	for frame: int in 6:
		await process_frame
	made.ui.node_named(&"bar 0").grab_focus()
	var names: Array = range(rects.size()).map(func(at: int) -> String: return "bar %d" % at) + ["under"]
	var lit := func() -> String:
		var on := _easel.viewport.gui_get_focus_owner()
		return names.filter(func(name: String) -> bool: return made.ui.node_named(StringName(name)) == on).front() if names.any(func(name: String) -> bool: return made.ui.node_named(StringName(name)) == on) else "none"
	var walked: Array = []
	# Right along the bar, once for each press after the first
	for step: int in rects.size() - 1:
		await _pressed(KEY_RIGHT)
		walked.append(lit.call())
	_verdict.check(walked == range(1, rects.size()).map(func(at: int) -> String: return "bar %d" % at), "Right comes to each press of the bar in turn: %s" % [walked])
	var back: Array = []
	# Left back along it
	for step: int in rects.size() - 1:
		await _pressed(KEY_LEFT)
		back.append(lit.call())
	_verdict.check(back == range(rects.size() - 2, -1, -1).map(func(at: int) -> String: return "bar %d" % at), "and Left back: %s" % [back])
	made.done()
	_easel.free()


## A page that scrolls, holding a table 1200 high that walks its own parts, the keys on its last row; beside it a press
## in a rail at its left, lower than the table's middle, and laid over the table under the last row a press of its own,
## as a link is laid under a row's words.
func _down_from_a_table_walking_its_own_parts_goes_from_the_part_the_keys_are_on() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 700, 100, 60), Rect2(610, 1150, 100, 40), Rect2(120, 0, 600, 1200)], "types": [0, 0, 0], "size": Vector2(room.x, 1200.0)}
	ui.start(ui.app(&"app", [ui.planned([ui.pressable(&"opens", {"at": 0}, [ui.text("Rail")]).named(&"rail"),
		ui.pressable(&"opens", {"at": 1}, [ui.text("Under")]).named(&"under")], page, &"Planned").named(&"page").grow()]))
	var table := Walked.new()
	made.ui.node_named(&"page").add_child(table)
	# frames for the plan to lay out and the bar to be set aside
	for frame: int in 6:
		await process_frame
	table.grab_focus()
	var bar: ScrollBar = made.ui.node_named(&"page").bars()[0]
	bar.value = bar.max_value
	await process_frame
	await _pressed(KEY_DOWN)
	var on := _easel.viewport.gui_get_focus_owner()
	_verdict.check(on == made.ui.node_named(&"under"), "Down from the table's last row comes to the press laid under it, never aside to the rail: %s" % [
		"rail" if on == made.ui.node_named(&"rail") else "under" if on == made.ui.node_named(&"under") else "the table" if on == table else str(on)])
	made.done()
	_easel.free()


## A tab over a row that is one press, its (i) laid over it near its left, nearer the tab's middle than the row's.
func _a_press_laid_over_another_is_reached_from_it_never_in_its_place() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, 150, 60), Rect2(0, 100, 700, 120), Rect2(20, 110, 40, 40)], "types": [0, 0, 0], "size": Vector2(room.x, 240.0)}
	ui.start(ui.app(&"app", [ui.planned([ui.pressable(&"opens", {"at": 0}, [ui.text("Tab")]).named(&"tab"),
		ui.pressable(&"opens", {"at": 1}, [ui.text("A setting")]).named(&"row"),
		ui.pressable(&"opens", {"at": 2}, [ui.text("i")]).named(&"about")], page, &"Planned").grow()]))
	# frames for the plan to lay out
	for frame: int in 6:
		await process_frame
	var names: Array = ["tab", "row", "about"]
	var lit := func() -> String:
		var on := _easel.viewport.gui_get_focus_owner()
		return names.filter(func(name: String) -> bool: return made.ui.node_named(StringName(name)) == on).front() if names.any(func(name: String) -> bool: return made.ui.node_named(StringName(name)) == on) else "none"
	made.ui.node_named(&"tab").grab_focus()
	await process_frame
	await _pressed(KEY_DOWN)
	var down: String = lit.call()
	_verdict.check(down == "row", "Down from the tab comes to the row, never its (i) in its place: %s" % down)
	made.ui.node_named(&"row").grab_focus()
	await process_frame
	var reached: Array = []
	# each arrow from the row, for the (i) laid over it
	for code: Key in [KEY_RIGHT, KEY_LEFT, KEY_UP, KEY_DOWN]:
		made.ui.node_named(&"row").grab_focus()
		await process_frame
		await _pressed(code)
		reached.append(lit.call())
	_verdict.check(reached.has("about"), "and an arrow from the row comes to its (i): %s" % [reached])
	made.done()
	_easel.free()


## A settings page taller than the window: two choices side by side on one row, and on the row below a small press
## whose middle stands two pixels right of the first choice's.
func _right_comes_to_the_press_beside_not_one_below_it() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(60, 100, 265, 75), Rect2(345, 100, 265, 75), Rect2(157, 215, 75, 75)], "types": [0, 0, 0], "size": Vector2(room.x, 1200.0)}
	ui.start(ui.app(&"app", [ui.planned([ui.pressable(&"opens", {"at": 0}, [ui.text("Whole course")]).named(&"whole"),
		ui.pressable(&"opens", {"at": 1}, [ui.text("Closer")]).named(&"closer"),
		ui.pressable(&"opens", {"at": 2}, [ui.text("i")]).named(&"below")], page, &"Planned").grow()]))
	# frames for the plan to lay out and the bar to be set aside
	for frame: int in 6:
		await process_frame
	made.ui.node_named(&"whole").grab_focus()
	await process_frame
	await _pressed(KEY_RIGHT)
	var on := _easel.viewport.gui_get_focus_owner()
	_verdict.check(on == made.ui.node_named(&"closer"), "Right from the first choice comes to the second, never the press below: %s" % [
		"below" if on == made.ui.node_named(&"below") else "whole" if on == made.ui.node_named(&"whole") else str(on)])
	made.done()
	_easel.free()


## A page that scrolls, holding a table that walks its own parts, the keys on its last row of parts, and a link laid over
## that row a little below and to the left of its middle, as a link stands under a row's words.
func _down_from_a_table_comes_to_a_link_on_its_last_row() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(323, 1095, 126, 60), Rect2(120, 0, 600, 1200)], "types": [0, 0], "size": Vector2(room.x, 1200.0)}
	ui.start(ui.app(&"app", [ui.planned([ui.pressable(&"opens", {"at": 0}, [ui.text("Link")]).named(&"link")], page, &"Planned").named(&"page").grow()]))
	var table := Walked.new()
	made.ui.node_named(&"page").add_child(table)
	# frames for the plan to lay out and the bar to be set aside
	for frame: int in 6:
		await process_frame
	table.grab_focus()
	var bar: ScrollBar = made.ui.node_named(&"page").bars()[0]
	bar.value = bar.max_value
	await process_frame
	await _pressed(KEY_DOWN)
	var on := _easel.viewport.gui_get_focus_owner()
	_verdict.check(on == made.ui.node_named(&"link"), "Down from the table's last row comes to the link laid over it: %s" % ["the table" if on == table else str(on)])
	made.done()
	_easel.free()


## A page that does not scroll: a room 300 high that clips what it holds, holding a table 900 high that walks its own
## parts, and under the room a bar of three presses, the second and third over the part of the table the room hides,
## as a form grid's table runs on under the foot bar of a phone held upright.
func _a_press_over_what_a_room_hides_is_not_laid_over_it() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 320, 150, 60), Rect2(200, 320, 150, 60), Rect2(400, 320, 150, 60), Rect2(100, 0, 600, 300)],
			"types": [0, 0, 0, 0], "size": Vector2(room.x, 380.0)}
	ui.start(ui.app(&"app", [ui.planned([ui.pressable(&"opens", {"at": 0}, [ui.text("Card")]).named(&"first"),
		ui.pressable(&"opens", {"at": 1}, [ui.text("Grid")]).named(&"second"),
		ui.pressable(&"opens", {"at": 2}, [ui.text("Stats")]).named(&"third")], page, &"Planned").named(&"page").grow()]))
	var room := Control.new()
	room.clip_contents = true
	made.ui.node_named(&"page").add_child(room)
	var table := Walked.new()
	table.size = Vector2(600.0, 900.0)
	room.add_child(table)
	# frames for the plan to lay out
	for frame: int in 6:
		await process_frame
	var walked: Array = []
	# Right from each press of the bar but the last, for the press beside it
	for name: StringName in [&"first", &"second"]:
		made.ui.node_named(name).grab_focus()
		await process_frame
		await _pressed(KEY_RIGHT)
		var on := _easel.viewport.gui_get_focus_owner()
		walked.append("the table" if on == table else ["first", "second", "third"].filter(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on).front())
	_verdict.check(walked == ["second", "third"], "Right along the bar comes to the press beside, never the table the room hides under it: %s" % [walked])
	made.done()
	_easel.free()


## A page that does not scroll: two presses side by side, under them a line as wide as both, and under that two more,
## as a world's name stands under Continue and New world, over Rename and Delete.
func _down_comes_to_a_wide_press_under_whose_middle_stands_aside() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, 310, 90), Rect2(330, 0, 310, 90), Rect2(0, 145, 640, 75), Rect2(0, 240, 310, 75), Rect2(330, 240, 310, 75)],
			"types": [0, 0, 0, 0, 0], "size": Vector2(room.x, 315.0)}
	var names: Array = ["continue", "new", "name", "rename", "delete"]
	ui.start(ui.app(&"app", [ui.planned(names.map(func(name: String) -> RefCounted: return ui.pressable(&"opens", {"at": name}, [ui.text(name)]).named(StringName(name))), page, &"Planned").grow()]))
	# frames for the plan to lay out
	for frame: int in 6:
		await process_frame
	var walked: Array = []
	# Down from each press over the line, for the line
	for name: StringName in [&"continue", &"new"]:
		made.ui.node_named(name).grab_focus()
		await process_frame
		await _pressed(KEY_DOWN)
		var on := _easel.viewport.gui_get_focus_owner()
		walked.append(names.filter(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on).front() if names.any(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on) else "none")
	_verdict.check(walked == ["name", "name"], "Down from each press over the wide line comes to the line, never past it: %s" % [walked])
	made.done()
	_easel.free()


## A planned page that does not scroll, holding a planned list that does, its room showing one card and none of the
## next, and a press under the list nearer the first card on the window than the second card is.
func _the_inner_of_two_planned_pieces_says_first() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var list := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": range(3).map(func(at: int) -> Rect2: return Rect2(0.0, at * 250.0, room.x, 210.0)), "types": [0, 0, 0], "size": Vector2(room.x, 710.0)}
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 0, room.x, 240), Rect2(0, 260, room.x, 60)], "types": [0, 0], "size": Vector2(room.x, 320.0)}
	var cards: Array = range(3).map(func(at: int) -> RefCounted: return ui.pressable(&"opens", {"at": at}, [ui.text("Card %d" % at)]).named(StringName("card %d" % at)))
	ui.start(ui.app(&"app", [ui.planned([ui.planned(cards, list, &"Planned").named(&"list"),
		ui.pressable(&"opens", {"at": -1}, [ui.text("Under")]).named(&"under")], page, &"Planned").grow()]))
	# frames for the plans to lay out and the list's bar to be set aside
	for frame: int in 6:
		await process_frame
	made.ui.node_named(&"card 0").grab_focus()
	await process_frame
	await _pressed(KEY_DOWN)
	var on := _easel.viewport.gui_get_focus_owner()
	_verdict.check(on == made.ui.node_named(&"card 1"), "Down from the first card comes to the second, which the room hides, never the press under the list: %s" % [
		"under" if on == made.ui.node_named(&"under") else "card 0" if on == made.ui.node_named(&"card 0") else str(on)])
	made.done()
	_easel.free()


## A settings page that does not scroll: a tab at the right, under it a slider from the left edge to under the tab's
## left part, and beside the slider's end a press under the tab's right part, as a sound setting's mute stands.
func _down_from_a_tab_comes_to_the_press_under_it_not_a_slider_aside() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(480, 0, 300, 80), Rect2(0, 150, 650, 60), Rect2(690, 150, 70, 60)], "types": [0, 0, 0], "size": Vector2(room.x, 210.0)}
	var names: Array = ["tab", "slider", "mute"]
	ui.start(ui.app(&"app", [ui.planned(names.map(func(name: String) -> RefCounted: return ui.pressable(&"opens", {"at": name}, [ui.text(name)]).named(StringName(name))), page, &"Planned").grow()]))
	# frames for the plan to lay out
	for frame: int in 6:
		await process_frame
	made.ui.node_named(&"tab").grab_focus()
	await process_frame
	await _pressed(KEY_DOWN)
	var on := _easel.viewport.gui_get_focus_owner()
	var said: String = names.filter(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on).front() if names.any(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on) else "none"
	_verdict.check(said == "mute", "Down from the tab comes to the press under it, never the slider reaching under its edge: %s" % said)
	made.done()
	_easel.free()


## A settings page that does not scroll: two wide choices side by side, and a small press above the second's far half,
## its foot a little above the row, as an (i) stands over Closer on a phone held sideways.
func _right_comes_to_the_wide_press_beside_not_a_small_one_above_it() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(60, 200, 265, 75), Rect2(345, 200, 265, 75), Rect2(400, 110, 75, 75)], "types": [0, 0, 0], "size": Vector2(room.x, 275.0)}
	var names: Array = ["whole", "closer", "about"]
	ui.start(ui.app(&"app", [ui.planned(names.map(func(name: String) -> RefCounted: return ui.pressable(&"opens", {"at": name}, [ui.text(name)]).named(StringName(name))), page, &"Planned").grow()]))
	# frames for the plan to lay out
	for frame: int in 6:
		await process_frame
	made.ui.node_named(&"whole").grab_focus()
	await process_frame
	await _pressed(KEY_RIGHT)
	var on := _easel.viewport.gui_get_focus_owner()
	var said: String = names.filter(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on).front() if names.any(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on) else "none"
	_verdict.check(said == "closer", "Right from the first choice comes to the second, never the small press above it: %s" % said)
	made.done()
	_easel.free()


## A planned page that does not scroll, holding a scroll container whose room shows three rows and none of the fourth,
## and a press under it a little nearer the third row than the fourth row is, as Form history's list stands.
func _a_scroll_container_inside_a_planned_piece_says_first() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 259, room.x, 60), Rect2(0, 0, room.x, 249)], "types": [0, 0], "size": Vector2(room.x, 319.0)}
	ui.start(ui.app(&"app", [ui.planned([ui.pressable(&"opens", {"at": -1}, [ui.text("Under")]).named(&"under")], page, &"Planned").named(&"page").grow()]))
	var scroller := ScrollContainer.new()
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(column)
	var rows: Array = range(5).map(func(at: int) -> Control:
		var row := Control.new()
		row.focus_mode = Control.FOCUS_ALL
		row.custom_minimum_size = Vector2(0.0, 75.0)
		column.add_child(row)
		return row)
	made.ui.node_named(&"page").add_child(scroller)
	# frames for the plan to lay out
	for frame: int in 6:
		await process_frame
	rows[2].grab_focus()
	await process_frame
	await _pressed(KEY_DOWN)
	var on := _easel.viewport.gui_get_focus_owner()
	_verdict.check(on == rows[3], "Down from the last row the room shows comes to the next, never the press under the list: %s" % [
		"under" if on == made.ui.node_named(&"under") else "row %d" % rows.find(on) if rows.has(on) else str(on)])
	made.done()
	_easel.free()


## A page that does not scroll: a pager's ‹ and › at either end of a row, and under the row, from just right of the ‹, a
## table, as a round's pager stands over its results.
func _right_comes_across_a_row_before_down_to_what_is_near() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(20, 100, 75, 75), Rect2(600, 100, 75, 75), Rect2(180, 215, 400, 75)], "types": [0, 0, 0], "size": Vector2(room.x, 290.0)}
	var names: Array = ["back", "on", "table"]
	ui.start(ui.app(&"app", [ui.planned(names.map(func(name: String) -> RefCounted: return ui.pressable(&"opens", {"at": name}, [ui.text(name)]).named(StringName(name))), page, &"Planned").grow()]))
	# frames for the plan to lay out
	for frame: int in 6:
		await process_frame
	made.ui.node_named(&"back").grab_focus()
	await process_frame
	await _pressed(KEY_RIGHT)
	var on := _easel.viewport.gui_get_focus_owner()
	var said: String = names.filter(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on).front() if names.any(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on) else "none"
	_verdict.check(said == "on", "Right from the pager's back comes across the row to its on, never down to the table: %s" % said)
	made.done()
	_easel.free()


## A page that does not scroll: a table that walks its own parts, and two links laid over it one above the other, as
## a transfers page's links stand on its rows.
func _from_a_link_on_a_table_down_comes_to_the_next_link() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(300, 40, 120, 50), Rect2(300, 240, 120, 50), Rect2(0, 0, 800, 380)], "types": [0, 0, 0], "size": Vector2(room.x, 380.0)}
	ui.start(ui.app(&"app", [ui.planned([ui.pressable(&"opens", {"at": 0}, [ui.text("Coast")]).named(&"first"),
		ui.pressable(&"opens", {"at": 1}, [ui.text("Shore")]).named(&"second")], page, &"Planned").named(&"page").grow()]))
	var table := Walked.new()
	made.ui.node_named(&"page").add_child(table)
	# frames for the plan to lay out
	for frame: int in 6:
		await process_frame
	made.ui.node_named(&"first").grab_focus()
	await process_frame
	await _pressed(KEY_DOWN)
	var on := _easel.viewport.gui_get_focus_owner()
	_verdict.check(on == made.ui.node_named(&"second"), "Down from a link on the table comes to the next link, never back to the table: %s" % [
		"the table" if on == table else "first" if on == made.ui.node_named(&"first") else str(on)])
	made.done()
	_easel.free()


## A settings page that does not scroll: a row, its (i) laid over its left part, and beyond the row's left edge a choice
## of the column beside it, as Settings stands in two columns on a phone held sideways.
func _left_from_a_row_comes_to_its_own_i_before_a_press_beyond() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(0, 100, 250, 75), Rect2(300, 100, 400, 105), Rect2(330, 115, 75, 75)], "types": [0, 0, 0], "size": Vector2(room.x, 205.0)}
	var names: Array = ["beside", "row", "about"]
	ui.start(ui.app(&"app", [ui.planned(names.map(func(name: String) -> RefCounted: return ui.pressable(&"opens", {"at": name}, [ui.text(name)]).named(StringName(name))), page, &"Planned").grow()]))
	# frames for the plan to lay out
	for frame: int in 6:
		await process_frame
	made.ui.node_named(&"row").grab_focus()
	await process_frame
	await _pressed(KEY_LEFT)
	var on := _easel.viewport.gui_get_focus_owner()
	var said: String = names.filter(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on).front() if names.any(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on) else "none"
	_verdict.check(said == "about", "Left from the row comes to its own (i), never past it to the column beside: %s" % said)
	made.done()
	_easel.free()


## A page that does not scroll: four tabs along a row, and just under the row a press as wide as the page, as a record's
## Summary, Form, By place and Family tabs stand over its choice of places at a desk.
func _left_along_tabs_comes_to_each_tab_before_a_press_below() -> void:
	_easel = Easel.new()
	_easel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_easel.canvas.theme = Themes.new(Themes.NEUTRAL)
	root.add_child(_easel)
	await process_frame
	var made := Fixture.new(_easel.canvas, {&"opens": "open it"})
	made.answer([&"opens"])
	var ui := made.ui
	var page := func(room: Vector2, _on: Control) -> Dictionary:
		return {"rects": [Rect2(100, 0, 180, 82), Rect2(300, 0, 110, 82), Rect2(430, 0, 160, 82), Rect2(610, 0, 160, 82), Rect2(0, 94, 800, 82)],
			"types": [0, 0, 0, 0, 0], "size": Vector2(room.x, 176.0)}
	var names: Array = ["summary", "form", "places", "family", "choice"]
	ui.start(ui.app(&"app", [ui.planned(names.map(func(name: String) -> RefCounted: return ui.pressable(&"opens", {"at": name}, [ui.text(name)]).named(StringName(name))), page, &"Planned").grow()]))
	# frames for the plan to lay out
	for frame: int in 6:
		await process_frame
	var walked: Array = []
	# Left from each tab but the first, for the tab beside it
	for name: StringName in [&"family", &"places", &"form"]:
		made.ui.node_named(name).grab_focus()
		await process_frame
		await _pressed(KEY_LEFT)
		var on := _easel.viewport.gui_get_focus_owner()
		walked.append(names.filter(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on).front() if names.any(func(one: String) -> bool: return made.ui.node_named(StringName(one)) == on) else "none")
	_verdict.check(walked == ["places", "form", "summary"], "Left along the tabs comes to each tab in turn, never down to the press below: %s" % [walked])
	made.done()
	_easel.free()


func _the_pages_own_bar_is_no_stop_of_tabs() -> void:
	var made: Fixture = await _page()
	var bars: Array = made.ui.node_named(&"page").bars()
	_verdict.check(bars[0].visible, "the page scrolls, its bar shown")
	_verdict.check(bars.all(func(bar: ScrollBar) -> bool: return bar.get_focus_mode_with_override() == Control.FOCUS_NONE),
		"neither bar takes the focus, by Tab or by a screen reader's: modes %s" % [bars.map(func(bar: ScrollBar) -> int: return bar.focus_mode)])
	made.done()
	_easel.free()
