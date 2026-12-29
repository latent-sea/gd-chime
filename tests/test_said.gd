extends SceneTree

## What must be true of words said to a screen reader as something happens: when they are told, beside the focus.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_said.gd
##
## Proved here: words wait until the focus has stood where it is, whoever moves it meanwhile starting the wait again; a focus
## that never rests holds them no longer than MOST; words that come while others wait go with them, in order; nothing is
## looked at while no words wait; and with no reader running nothing is said at all.
##
## What a reader is then told, and in which order beside the focus, the game's tests ask Linux's accessibility bus.

const Said := preload("res://addons/gd_chime/said.gd")
const Verdict := preload("res://tests/verdict.gd")

var _verdict := Verdict.new()
var _said: Said
var _presses: Array = []


func _initialize() -> void:
	await process_frame
	_said = Said.new()
	root.add_child(_said)
	# two presses for the focus to move between
	for at: int in 2:
		_presses.append(Button.new())
		root.add_child(_presses[at])
	await _verdict.states(_words_wait_for_the_focus_to_settle)
	await _verdict.states(_a_focus_that_never_rests_holds_them_no_longer_than_the_most)
	await _verdict.states(_with_no_reader_nothing_is_said)
	quit(_verdict.deliver(get_script()))


## How long the words now waiting wait, in ms, with the focus moved between the presses each frame until `moves_for` ms are gone.
func _waited(moves_for: int) -> int:
	var from := Time.get_ticks_msec()
	var at := 0
	# a frame at a time until they are told
	while _said.is_processing():
		if Time.get_ticks_msec() - from < moves_for:
			at = 1 - at
			_presses[at].grab_focus()
		await process_frame
	return Time.get_ticks_msec() - from


## The words waiting let go, as the engine's telling lets them go one by one.
func _told() -> Array:
	var words: Array = []
	# each told, then taken back
	while not _said._waiting.is_empty() or _said._saying != "":
		_said._notification(Node.NOTIFICATION_ACCESSIBILITY_UPDATE)
		if _said._saying != "":
			words.append(_said._saying)
	return words


func _words_wait_for_the_focus_to_settle() -> void:
	_verdict.check(not _said.is_processing(), "nothing is looked at while no words wait")
	_said._waits("A letter came")
	_said._waits("From Emma")
	_said._notification(Node.NOTIFICATION_ACCESSIBILITY_UPDATE)
	_verdict.check(_said._saying == "" and _said._waiting.size() == 2, "told of the page meanwhile, a reader is told no words yet: %s" % _said._saying)
	var still: int = await _waited(0)
	_verdict.check(still >= Said.SETTLES and still < Said.MOST, "with the focus still, they wait for it to have settled: %d ms" % still)
	var words := _told()
	_verdict.check(words == ["A letter came", "From Emma"] and not _said.is_processing(), "then each is told, in order: %s" % [words])
	_said._waits("A letter came")
	var moved: int = await _waited(250)
	_told()
	_verdict.check(moved >= 250 + Said.SETTLES and moved < Said.MOST, "the focus moving starts the wait again: %d ms" % moved)


func _a_focus_that_never_rests_holds_them_no_longer_than_the_most() -> void:
	_said._waits("A letter came")
	var held: int = await _waited(Said.MOST * 3)
	_told()
	_verdict.check(held >= Said.MOST and held < Said.MOST * 2, "a focus that never rests holds them %d ms" % held)


func _with_no_reader_nothing_is_said() -> void:
	Said.say(root.get_child(0), "A letter came")
	await process_frame
	_verdict.check(not is_accessibility_enabled() and not root.has_meta(Said.HELD), "with no reader running nothing is said")
