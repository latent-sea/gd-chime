extends Node

const Touch := preload("touch.gd")
const ByKeys := preload("by_keys.gd")

## What an easel reads to fit its canvas, read again every physics frame, and
## the easel fitted again as soon as any of it moves (easel.gd).
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## A FIT IS MADE FROM WHAT IS READ AT ITS MOMENT AND HELD UNTIL THE NEXT. The
## engine tells of some changes - the easel resized, its look worn anew - and
## says nothing of others: the screen's dots to the inch, the system's zoom,
## the system's unobscured area, a keyboard rising. So each is read here once a
## physics frame and set against what was read the frame before: the easel's
## size, its window's, the unobscured area, the dots to the inch, the zoom,
## the reader's scale, and, while a field holds the focus, the keyboard's
## height (none otherwise: the engine says nothing as it rises, and a height
## left over once the field lets go is no keyboard). Any of them moved, the
## easel is fitted again (note 48, 7 Dec: the whole content drawn smaller in a
## window that kept its size, put right only by closing the game).
##
## A FIT MADE BETWEEN ITS FRAMES IS MADE AGAIN. The engine's resize notice, the
## reader's scale set, a look worn anew: each fits the easel at once, from what
## the readings say at that moment, which may be a value passing through - the
## dots to the inch wrong for a moment as the screen settles. Read back a frame
## later, the readings stand where they stood and nothing seems moved, so the
## fit made from the passing value would be held until a new easel (note 69, 8
## Dec: shrunk on one screen, put right only by another app's easel). So what
## the easel draws is kept as each frame here ends, and found otherwise at the
## next, a fit was made between: the easel is fitted again from the readings
## as they stand now, said as `BETWEEN` where that changed what it draws.
##
## IT SAYS WHY. Where its fit changed what the easel draws - how big a base
## pixel is drawn, the canvas's base pixels, its safe rect - `tells_refit` is
## called with which readings moved, and `last_refit` holds them with the frame it was
## made in, for whoever keeps a journal (diagnostics' fit_watch); a fit that changed nothing, the easel having fitted already on the
## engine's word, is not said.
##
## Cheap: a few values read and compared; nothing fitted while nothing moves.
## On the physics frame, as the easel's own reading of the keyboard was: an app
## made on the easel has a drawn frame of its own.

## Told, as it is made, of a fit made here that changed what the easel draws: the readings that moved, by name.
## Handed in by whoever keeps a journal, as the easel's reads are; a signal is a bell's alone in gd-chime.
var tells_refit: Callable = func(_moved: Array[StringName]) -> void: pass

## What is said as moved where the easel was fitted between frames here, no reading having moved.
const BETWEEN := &"fitted_between_frames"

## The easel this reads for.
var _easel: Control
## What was read the frame before, by name; nothing before the first frame.
var _read: Dictionary = {}
## What the easel drew as the last frame here ended; nothing before the first.
var _drawn: Array = []
## The last fit made here that changed what the easel draws: {"frame": the process frame, "moved": the readings that
## moved, by name}; nothing until one is made.
var last_refit: Dictionary = {}


func _init(easel: Control) -> void:
	# an easel is made: whether the reader is walking the focus is heard from here on (by_keys.gd)
	ByKeys.told = true
	_easel = easel
	name = "EaselReadings"
	process_mode = Node.PROCESS_MODE_ALWAYS


## What the easel fits from, read now: by name, each as the easel reads it.
func read() -> Dictionary:
	var focus: Control = _easel.viewport.gui_get_focus_owner()
	var typing: bool = focus is LineEdit or focus is TextEdit
	return {&"easel": _easel.size, &"window": _easel.get_window().size, &"unobscured": Rect2(_easel.reads_safe_area.call()), &"dpi": float(_easel.reads_dpi.call()),
		&"zoom": float(_easel.reads_zoom.call()), &"reader_scale": float(_easel.scale_by), &"keyboard": float(_easel.reads_keyboard.call()) if typing else 0.0}


## What the easel draws: how big a base pixel is drawn on the glass, the canvas's base pixels and its safe rect.
func drawn() -> Array:
	return [_easel.viewport.get_meta(Touch.PIXEL_UM, 0.0), _easel.viewport.size_2d_override, _easel.canvas.get_safe()]


## Once a physics frame: the readings set against the last frame's, and the easel fitted again where any moved.
func _physics_process(_delta: float) -> void:
	var now := read()
	# each reading that moved since the frame before: none on the first frame, the easel fitting as it enters the tree
	var moved: Array[StringName] = []
	moved.assign(now.keys().filter(func(named: StringName) -> bool: return _read.has(named) and _read[named] != now[named]))
	_read = now
	var before := drawn()
	# fitted between frames, nothing read having moved: fitted again from the readings as they stand
	if moved.is_empty() and not _drawn.is_empty() and before != _drawn:
		moved = [BETWEEN]
	_drawn = before
	if moved.is_empty():
		return
	_easel.keyboard = now[&"keyboard"]
	_easel.fit()
	_drawn = drawn()
	if _drawn != before:
		last_refit = {"frame": Engine.get_process_frames(), "moved": moved}
		tells_refit.call(moved)
