extends SceneTree

## What must be true of an application let go while everything else goes on
## (chime_app.gd let_go, take_down.gd): a big one, hidden and stopped, is
## taken down a share of each frame at a time, never in one long frame as
## freeing it whole is, the frame it is let go in a frame's work like the rest
## and not the walk of what it built nor a screen leaving the tree;
## everything it built is freed in the end, and the app with it; the moment
## it is let go no bell of it reaches anything, so its bells rung every frame
## it is taken down reach nothing and nothing is said out loud; its plan,
## whose pieces leave one by one, is never asked again; and the same app
## stood again beside it while it goes stands and answers its own presses,
## the first still going; and an app whose pieces are laid out by what holds
## them, joined to the tree one part a frame and taken down one part a frame,
## so each holder stands a frame with nothing in it, says nothing out loud
## (T-803: a holder's script asked its missing piece's size, which ends a
## release build); and a share too small for one part still joins and frees
## one each frame, so an app is always built, and always gone, in the end: a
## frame that took none where its two readings of the clock fell in two
## microseconds never built one on a slower machine (24 Dec); and an app
## freed by what holds it while it is taken down stops being taken down: it
## holds nothing of it after, its chimes gone, and says nothing out loud
## (T-894: a game freed with its host mid take-down, the host freed as the
## engine ended, held the app's wiring and its journal and was said leaked).
##
## A FRAME IS JUDGED BY THE WORK DONE IN IT, NOT BY THE CLOCK ON THE WALL,
## where the machine says (Linux: the main thread's time on a processor,
## /proc/thread-self/schedstat, to a tick of the kernel's clock), and by the
## wall elsewhere. A frame's own work here is 1 to 8 ms; the wall adds the
## engine's pacing sleep and any wait for a processor, and in a commit gate
## running six suites at once one frame of the take-down waited 40 ms and
## stood 48.0 ms on the wall, against a limit of 45.9 (23 Dec). Freeing it
## whole is measured by the same clock, so the two are the same kind of time.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_let_go.gd

const ChimeApp := preload("res://addons/gd_chime/chime_app.gd")
const Fixture := preload("res://tests/fixture.gd")
const Verdict := preload("res://tests/verdict.gd")
const Actions := preload("res://addons/gd_chime/actions.gd")
const Desc := preload("res://addons/gd_chime/components/primitives/desc.gd")
const Capped := preload("res://addons/gd_chime/components/primitives/capped.gd")

const PRESSES := &"presses"
## Rows of the app's one big screen: each a press and a word its model's bell holds, thousands of nodes in all.
const ROWS := 400
## How tall the plan stands each row, in base pixels.
const ROW_TALL := 40.0
## The share of a frame the take-down may spend, in milliseconds.
const BUDGET_MSEC := 4.0
## Rows of a holder's one piece: more nodes than are joined or freed in one.
const HELD_ROWS := 130
## So small a share that one part is joined or freed a frame.
const ONE_PART_MSEC := 0.0001
const PATIENCE_FRAMES := 2000


## An app of one big screen, each row a press and a word that follows its model's bell, the rows a plan's pieces.
class Big extends ChimeApp:
	var counter: Fixture.Model
	var planned := 0  # how many times its plan has been asked

	func declare(register: Actions) -> void:
		register.declare_all({PRESSES: ["press"]})

	func describe() -> Desc:
		counter = Fixture.Model.new(chimes, &"home")
		counter.answering = [PRESSES]
		var rows: Array = []
		# each row: a press and the word the bell holds
		for row: int in ROWS:
			rows.append(ui.column([ui.pressable(PRESSES, {"row": row}, [ui.text("press")]).named(StringName("press %d" % row)), ui.text(counter.of(&"said", "nothing yet"))]))
		var plan := func(room: Vector2, _on: Control) -> Dictionary:
			planned += 1
			# each row stacked down the room's width, at its kind's type size
			return {"rects": range(ROWS).map(func(row: int) -> Rect2: return Rect2(0.0, row * ROW_TALL, room.x, ROW_TALL)), "types": range(ROWS).map(func(_row: int) -> int: return 0), "size": Vector2(room.x, ROWS * ROW_TALL)}
		return ui.app(&"app", [ui.screen(&"home", [ui.planned(rows, plan, &"Planned").grow()], counter)])


## An app whose one screen is `held` round a column of rows, more nodes than are joined or freed in one.
class Holding extends ChimeApp:
	var held: StringName

	func describe() -> Desc:
		var inside := ui.column(range(HELD_ROWS).map(func(row: int) -> Desc: return ui.text("row %d" % row)))
		var piece: Desc = ui.capped(ui.scroll(inside), &"SheetPlace", Capped.SPANS, Capped.NEEDS) if held == &"capped" else ui.page_scroll(inside) if held == &"page_scroll" else ui.scroll(ui.when(ui.bound(func() -> bool: return true), inside))
		return ui.app(&"app", [ui.screen(&"home", [ui.stack([piece, ui.text("beside")]).grow()])])


## Hears everything said out loud as an error.
class Hearing extends Logger:
	var said: Array[String] = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			said.append("%s %s" % [code, rationale])


var _verdict := Verdict.new()
var _hearing := Hearing.new()


func _init() -> void:
	OS.add_logger(_hearing)
	await process_frame
	root.size = Vector2i(1280, 720)
	await process_frame
	await _verdict.states(_a_big_app_let_go_is_taken_down_a_share_of_each_frame_and_all_of_it_freed)
	await _verdict.states(_the_same_app_stood_again_while_the_first_goes_stands_and_answers_its_own)
	await _verdict.states(_a_holder_standing_a_frame_with_nothing_in_it_says_nothing)
	await _verdict.states(_a_share_of_nothing_still_joins_and_frees_a_part_each_frame)
	await _verdict.states(_an_app_freed_by_its_holder_while_taken_down_stops_being_taken_down)
	OS.remove_logger(_hearing)
	quit(_verdict.deliver(get_script()))


## A Big app stood under the root, its frames passed until it stands.
func _stood() -> Big:
	var app := Big.new()
	app.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(app)
	# frames until the app stands and is laid out
	for frame: int in 4:
		await process_frame
	return app


## The time spent so far, in milliseconds: the main thread's on a processor where the machine says, else the wall's.
func _spent() -> float:
	if OS.get_name() != "Linux":
		return Time.get_ticks_usec() / 1000.0
	return int(FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ).get_line().get_slice(" ", 0)) / 1e6


## `app` hidden and stopped, as a host does the frame before it lets a game go (beside.gd, _let_go).
func _hidden(app: Big) -> void:
	app.visible = false
	app.process_mode = Node.PROCESS_MODE_DISABLED


func _a_big_app_let_go_is_taken_down_a_share_of_each_frame_and_all_of_it_freed() -> void:
	var whole: Big = await _stood()
	var began := _spent()
	root.remove_child(whole)
	whole.free()
	var whole_msec := _spent() - began
	var app: Big = await _stood()
	var built: Array = app.find_children("*", "", true, false)
	var bell: RefCounted = app.counter.of(&"said")
	var ear := RefCounted.new()
	var reached := [0]
	var chimes: RefCounted = app.chimes
	chimes.follow(ear, &"ear", func() -> void: bell.read(), func() -> void: reached[0] += 1)
	bell.set_value("rung before")
	await process_frame
	var reached_before: int = reached[0]
	var asked: int = app.planned
	var asked_after := asked
	var heard := _hearing.said.size()
	_hidden(app)
	await process_frame
	var first := 0.0
	var longest := 0.0
	var frames := 0
	var last := _spent()
	app.let_go(BUDGET_MSEC)
	# each frame while it is taken down, the one it was let go in first: its bell rung, the frame's time taken
	while is_instance_valid(app) and frames < PATIENCE_FRAMES:
		bell.set_value("rung %d" % frames)
		await process_frame
		first = _spent() - last if frames == 0 else first
		longest = maxf(longest, _spent() - last)
		last = _spent()
		frames += 1
		# while it stands, how often its plan has been asked by now
		asked_after = app.planned if is_instance_valid(app) else asked_after
	# the ear goes too, as anything following lets go of what it follows as it goes
	chimes.unfollow(ear, &"ear")
	_verdict.check(built.size() > ROWS * 4 and whole_msec > BUDGET_MSEC * 4,
		"freed whole, the app is a long frame of its own, or this proves nothing: %d nodes in %.1f ms" % [built.size(), whole_msec])
	_verdict.check(first < whole_msec / 8.0,
		"the frame it is let go in is a frame's work, not its walk or a screen leaving the tree: %.1f ms against the %.1f ms of freeing it whole" % [first, whole_msec])
	_verdict.check(frames > 2 and longest < whole_msec / 2.0,
		"let go, it is taken down over %d frames, the longest %.1f ms, under half the %.1f ms of freeing it whole" % [frames, longest, whole_msec])
	_verdict.check(not is_instance_valid(app) and built.all(func(node: Variant) -> bool: return not is_instance_valid(node)),
		"and in the end the app and everything it built are freed: %d of %d still stand" % [built.filter(func(node: Variant) -> bool: return is_instance_valid(node)).size(), built.size()])
	_verdict.check(reached_before == 1 and reached[0] == reached_before,
		"let go, no bell of it reaches anything: one wired to its bell was reached %d time before and %d times in all" % [reached_before, reached[0]])
	_verdict.check(asked > 0 and asked_after == asked, "its plan, its pieces leaving one by one, is never asked again: %d times before, %d in all" % [asked, asked_after])
	_verdict.check(_hearing.said.size() == heard, "its bell rung every frame it went reached nothing freed, and nothing was said out loud: %s" % [_hearing.said.slice(heard)])


func _the_same_app_stood_again_while_the_first_goes_stands_and_answers_its_own() -> void:
	var first: Big = await _stood()
	var told_first := first.counter
	var heard := _hearing.said.size()
	_hidden(first)
	await process_frame
	first.let_go(BUDGET_MSEC)
	var again: Big = await _stood()
	var going := is_instance_valid(first)
	again.ui.node_named(&"press 7").pressed()
	await process_frame
	_verdict.check(going and again.counter.told_actions == [PRESSES],
		"stood again while the first is still being taken down, the app stands and answers its own press: going %s, told %s" % [going, again.counter.told_actions])
	var frames := 0
	# frames until the first is gone
	while is_instance_valid(first) and frames < PATIENCE_FRAMES:
		await process_frame
		frames += 1
	again.ui.node_named(&"press 9").pressed()
	await process_frame
	_verdict.check(not is_instance_valid(first) and not is_instance_valid(told_first) and again.counter.told_actions == [PRESSES, PRESSES],
		"and the first goes in the end, its model with it, the second answering as before: %s" % [again.counter.told_actions])
	_verdict.check(_hearing.said.size() == heard, "with nothing said out loud: %s" % [_hearing.said.slice(heard)])
	again.queue_free()
	await process_frame


func _a_holder_standing_a_frame_with_nothing_in_it_says_nothing() -> void:
	# each kind that lays out the one piece it holds
	for held: StringName in [&"capped", &"page_scroll", &"when"]:
		var app := Holding.new()
		app.held = held
		app.builds_over_msec = ONE_PART_MSEC
		app.set_anchors_preset(Control.PRESET_FULL_RECT)
		var heard := _hearing.said.size()
		root.add_child(app)
		var frames := 0
		# frames until all of it has joined and the reader has arrived
		while app.driver.get_top().is_empty() and frames < PATIENCE_FRAMES:
			await process_frame
			frames += 1
		_verdict.check(frames > HELD_ROWS and frames < PATIENCE_FRAMES and _hearing.said.size() == heard,
			"%s joined before what it holds says nothing: %d frames, %s" % [held, frames, _hearing.said.slice(heard)])
		heard = _hearing.said.size()
		app.visible = false
		app.process_mode = Node.PROCESS_MODE_DISABLED
		app.let_go(ONE_PART_MSEC)
		frames = 0
		# frames until it is gone
		while is_instance_valid(app) and frames < PATIENCE_FRAMES:
			await process_frame
			frames += 1
		_verdict.check(frames > HELD_ROWS and not is_instance_valid(app) and _hearing.said.size() == heard,
			"%s let go after what it held says nothing: %d frames, %s" % [held, frames, _hearing.said.slice(heard)])


func _a_share_of_nothing_still_joins_and_frees_a_part_each_frame() -> void:
	var app := Holding.new()
	app.held = &"capped"
	app.builds_over_msec = ONE_PART_MSEC
	app.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(app)
	var parts: int = app._joining._joins.size()
	var shares := 0
	# shares of nothing, given one after another until it is built, or more of them than it has parts
	while not app._joining.is_built() and shares <= parts:
		app._joining._joined_a_share(0.0)
		shares += 1
	# the first move made
	await process_frame
	_verdict.check(parts > HELD_ROWS and shares == parts and not app.driver.get_top().is_empty(),
		"a share of nothing joins a part each time, and the app is built and started: %d parts in %d shares" % [parts, shares])
	app.visible = false
	app.process_mode = Node.PROCESS_MODE_DISABLED
	app.let_go(0.0)
	var frames := 0
	# frames until it is gone
	while is_instance_valid(app) and frames < PATIENCE_FRAMES:
		await process_frame
		frames += 1
	_verdict.check(frames > HELD_ROWS and not is_instance_valid(app), "and a share of nothing takes it down a part a frame until it is gone: %d frames" % frames)


func _an_app_freed_by_its_holder_while_taken_down_stops_being_taken_down() -> void:
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(holder)
	var app := Big.new()
	app.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(app)
	# frames until the app stands and is laid out
	for frame: int in 4:
		await process_frame
	var heard := _hearing.said.size()
	var wiring: WeakRef = weakref(app.chimes)
	_hidden(app)
	await process_frame
	app.let_go(BUDGET_MSEC)
	# two frames into the take-down, its walk under way
	for frame: int in 2:
		await process_frame
	var going := is_instance_valid(app)
	holder.free()
	# frames for the take-down to come to its next step and stop
	for frame: int in 4:
		await process_frame
	_verdict.check(going and wiring.get_ref() == null and _hearing.said.size() == heard,
		"an app freed with its holder while it is taken down stops being taken down, holds nothing of it after, its chimes gone, and says nothing: still going when freed %s, chimes gone %s, %s" % [going, wiring.get_ref() == null, _hearing.said.slice(heard)])
