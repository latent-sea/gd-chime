extends SubViewportContainer

const Themes := preload("theme.gd")
const SafeArea := preload("safe_area.gd")
const Canvas := preload("easel_canvas.gd")
const Touch := preload("touch.gd")
const Handheld := preload("handheld.gd")
const EaselReadings := preload("easel_readings.gd")
const ByKeys := preload("by_keys.gd")
const Spoken := preload("spoken.gd")

## The easel: the rect a host gives an application, with the application's
## canvas drawn at the base size on it and stretched to fit - the window's
## canvas_items stretch, scoped to one node's rect - with the safe rect on
## that canvas, where the app and its pop-ups stand.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## THE WINDOW BELONGS TO THE HOST. An easel never writes the window's stretch mode or base size, its clear colour or
## the input map: it owns exactly its own subtree, and nothing outside it can notice it is there. So a game hosts one
## beside its own scenes, in a side panel or over the whole window, and two of them in one window have nothing to
## fight over.
##
## HOW IT SCALES. Its viewport renders at the real pixels of its rect, so words stay crisp, and draws its canvas at
## the BASE SIZE - the project's `display/window/size` - stretched to fit, the way the window's canvas_items stretch
## with aspect expand does: the canvas is scaled by the same factor each way, covers the whole rect, and grows past
## the base along whichever side has the room. A layout in shares of the canvas is therefore a layout in shares of the
## rect, and a size written once in the theme is a size on every screen. A pointer reaches the easel under it, and the
## container forwards it, so nothing about pressing changes.
##
## NEVER SMALLER THAN THE LOOK SAYS IS READABLE. A phone has a desk's pixels in a hand's width, so a canvas only
## fitted to it is drawn a fifth the size. The look names the least a base pixel may measure on the screen,
## `least_pixel_um` under the type Shape, in thousandths of a millimetre; where fitting would draw it smaller the
## canvas is drawn at that, and so holds fewer base pixels than the base. Pixels become millimetres by the screen's
## dots to the inch, which `reads_dpi` answers: the engine's own, until a host that knows its screen better sets
## another. A look that names none is only fitted. How big a base pixel is drawn on the glass is said on the
## viewport for every finger's target (touch.gd: PIXEL_UM, pressable.gd).
##
## OR IN REAL MILLIMETRES, NEVER FITTED: a look naming `um_per_pixel` under Shape has a base pixel drawn that real
## size, times the system's zoom (`reads_zoom`, 1 until a host sets another) and scale_by; the canvas holds what the
## rect has room for, so a big screen shows more, never the same larger. The least, fit and floor go unused.
##
## A KEY GOES TO THE APP HOLDING THE FOCUS. The engine keeps one focus across every viewport in a window, gives a key
## to the viewport holding it, and offers one that viewport leaves untaken to every other container's viewport before
## the host (measured on 4.6.2). So a key or a pad button goes on to the canvas only while a control here holds that
## focus - or, while nothing in the window holds it, while a control here held it last, since a focused control hidden
## or freed must not leave its app deaf. A HIDDEN APP IS PASSED OVER: one that takes the focus while hidden, stood up
## ready behind another, or is hidden after, leaves the keys to the app shown that held it last. One this app takes
## never reaches the host, one it leaves goes on to the game, and another app never hears it. Which app held the focus
## last is the floor's own to keep, so nothing outside an app notices it. The easel takes no focus itself, so a click
## on the canvas's bare ground leaves the focus where it was.
##
## TURNING SWAPS THE BASE. A rect on its end drawn at a landscape base would be fitted by the width, every word shrunk
## to a stamp; so the base turns with the rect - the project's base, or its transpose - and a line of words keeps the
## same share of the short side either way round. A frame after a turn, everything on the canvas is asked what it
## needs again: the turn re-arranges screens not shown as well as the one that is, and the engine says nothing of a
## hidden thing's needs moving.
##
## THE APP STANDS IN THE SAFE RECT. Each time the canvas is fitted, how far
## in from each edge is safe is worked out (safe_area.gd) from what covers the
## rect on its screen (handheld.gd): the system's unobscured area, which
## `reads_safe_area` answers; the corners' radius, which `reads_corner_um`
## answers - the look's Shape/corner_um on a handheld window covering its
## screen; and, while a field holds the focus, `reads_keyboard`'s keyboard. The
## look's gutter, Shape/edge at the sides and Shape/edge_ends at the top and
## foot, is on top. The canvas lays every
## piece standing on it in what is left (easel_canvas.gd). EVERY READING IS
## READ AGAIN EACH PHYSICS FRAME (easel_readings.gd), the canvas fitted again as
## soon as one moves: the engine says nothing of the keyboard rising, nor of the
## dots to the inch, the zoom or the unobscured area changing. A reader handed
## in, as an app does in describe() once the easel has fitted, fits it at once.
##
## THE READER MAY ASK IT LARGER OR SMALLER (scale_by, which multiplies the
## fitted scale and the least alike), but NEVER UNDER THE FLOOR. The scale the
## least pixel asks for is lowered where it would leave the safe room's short
## side under the look's Shape/floor, in base pixels: on a small window the type
## is drawn smaller rather than any screen given less room than it is designed at (safe_area.gd).
##
## THE GROUND IS ITS OWN. The canvas paints the look's ground across the whole rect, so a light look is light to
## the edge where nothing draws; the window's clear colour is never touched. The look is the canvas's Theme - a
## Theme reaches nothing through a viewport, so it is worn inside it.
##
## IT SCALES ONCE: a host that has stretched its window would scale this twice, which is why the settings the
## framework needs say the window is not stretched (needed_settings.gd); and a rect is measured on its screen in
## the window's own pixels, which holds while that is so.

## The project's base: what `display/window/size` says, read as the easel enters the tree.
const WIDTH := "display/window/size/viewport_width"
const HEIGHT := "display/window/size/viewport_height"

## The look's type naming the least a base pixel may measure on the screen, the gutter, the corners and the floor.
const REAL_SIZE := &"Shape"

## By each window, the easels whose canvases have held its focus, the last to at the end, all by instance id; one freed goes as the next is told.
static var _held: Dictionary = {}

## The viewport the canvas is drawn in, at the rect's real pixels.
var viewport := SubViewport.new()
## The canvas everything is built on, spread over the viewport, wearing the look.
var canvas := Canvas.new()
## The dots to the inch of the screen the rect is on, asked each time the canvas is fitted; handed in, it is fitted again.
var reads_dpi: Callable = DisplayServer.screen_get_dpi:
	set(reads):
		reads_dpi = reads
		fit()
## How much larger the system asks everything drawn, 1 at its own size, asked each time a look in real millimetres is
## fitted; handed in, it is fitted again.
var reads_zoom: Callable = func() -> float: return 1.0:
	set(reads):
		reads_zoom = reads
		fit()
## The system's unobscured area of the screen, in its pixels, asked each time the canvas is fitted; an empty one covers
## nothing. Handed in, it is fitted again.
var reads_safe_area: Callable = Handheld.unobscured:
	set(reads):
		reads_safe_area = reads
		fit()
## The radius of the screen's rounded corners, in thousandths of a millimetre, asked each time the canvas is fitted;
## handed in, it is fitted again.
var reads_corner_um: Callable = _corners_of_a_handheld:
	set(reads):
		reads_corner_um = reads
		fit()
## The keyboard's height up from the window's foot, in pixels, asked each frame while a field holds the focus.
var reads_keyboard: Callable = Handheld.keyboard
## How much larger the reader asks the canvas drawn, 1 as the look draws it; set, it is fitted again.
var scale_by := 1.0:
	set(by):
		scale_by = by
		fit()
var _base: Vector2i  # the project's base, landscape
var _turned: bool = false  # whether the base stands transposed now
var keyboard: float = 0.0  # the keyboard's height as last read while a field held the focus; none once it lets go


func _init() -> void:
	# a click on the canvas's bare ground leaves the window's one focus where it was, on a control of the app or the host's
	focus_mode = Control.FOCUS_NONE
	stretch = true
	viewport.size_2d_override_stretch = true
	add_child(viewport)
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(canvas)
	viewport.gui_focus_changed.connect(_focused)
	# a look worn after the rect was fitted may name another least size; deferred, since the engine tells of the change before the canvas reads the new look
	canvas.theme_changed.connect(fit, CONNECT_DEFERRED)
	add_child(EaselReadings.new(self))


## The base the canvas is drawn at now: the project's, or its transpose while the rect is on its end.
func get_base() -> Vector2i:
	return Vector2i(_base.y, _base.x) if _turned else _base


## The look's corner radius on a handheld window covering its screen, whose
## corners are the screen's; none on any other.
func _corners_of_a_handheld() -> int:
	return canvas.get_theme_constant(&"corner_um", REAL_SIZE) if Handheld.covers_screen(get_window()) else 0


## Whether an event goes on to the canvas: one with a place in the window
## reaches the easel under it by itself; any other - a key, a pad - only
## while a control of this app holds the window's one focus, or held it last
## and nothing in the window holds it now; the cancel key also where no app shown ever has - never while this app is hidden.
func _propagate_input_event(event: InputEvent) -> bool:
	ByKeys.hears(event, viewport)
	# a pointer, a finger or a gesture: it has a place in the window
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventGesture:
		return true
	var nowhere := get_viewport().gui_get_focus_owner() == null
	return is_visible_in_tree() and (viewport.gui_get_focus_owner() != null or (nowhere and _held_last(get_window()) in ([get_instance_id(), 0] if event.is_action(&"ui_cancel") else [get_instance_id()])))


## Of the apps shown in a window, the one whose canvas held its focus last; 0 where none has.
static func _held_last(window: Window) -> int:
	var shown: Array = _held.get(window.get_instance_id(), []).filter(func(id: int) -> bool: return is_instance_id_valid(id) and (instance_from_id(id) as Control).is_visible_in_tree())
	return 0 if shown.is_empty() else shown.back()


## The control holding the focus in the app shown in `window` that held it last, for whoever tells a screen reader; null where none does (spoken.gd).
static func focus_in(window: Window) -> Control:
	var app := _held_last(window)
	return instance_from_id(app).viewport.gui_get_focus_owner() if app != 0 else null


## A control of this app took the window's focus: this is the app that held it last, and its page follows it, one walked inside following its own part (by_keys.gd).
func _focused(on: Control) -> void:
	if not on.is_in_group(ByKeys.WALKED_INSIDE): ByKeys.follow(on, Rect2(Vector2.ZERO, on.size))
	var window := get_window().get_instance_id()
	_held[window] = _held.get(window, []).filter(func(id: int) -> bool: return is_instance_id_valid(id) and id != get_instance_id()) + [get_instance_id()]


## Entering the tree, the project's base read - so settings a host applied in
## its own _ready, before it added this, are the base - and the canvas fitted to the rect it comes in with; resized, again.
func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE:
		_base = Vector2i(ProjectSettings.get_setting(WIDTH), ProjectSettings.get_setting(HEIGHT))
		viewport.size_2d_override = get_base()
		fit()
	elif what == NOTIFICATION_RESIZED:
		fit()
	Spoken.frame_told(self, what)


## The canvas fitted to the rect: the base turned with it; the scale, the one
## that fits the base inside the rect, or the least, and never so large the
## safe room is under the floor; the override grown past the base along the
## side with room, so one scale covers the rect; and the safe rect handed to
## the canvas. A rect of no width or no height fits nothing until it has
## both: there is no scale that fits a base into nothing.
func fit() -> void:
	if size.x == 0.0 or size.y == 0.0:
		return
	var turning: bool = (size.y > size.x) != _turned
	_turned = size.y > size.x
	var dpi := float(reads_dpi.call())
	var window := Rect2(Vector2.ZERO, get_window().size)
	var rect := get_global_rect()
	var unobscured := Rect2(reads_safe_area.call())
	# the system's area is given on the screen: moved to be measured, as the window and this rect are, from the window's corner
	if unobscured.has_area():
		unobscured.position -= Vector2(get_window().position)
	var corner := float(reads_corner_um.call())
	var gutter := float(canvas.get_theme_constant(&"edge", REAL_SIZE))
	var ends := float(canvas.get_theme_constant(&"edge_ends", REAL_SIZE))
	# the least a base pixel may be drawn, in the rect's pixels: 25,400 thousandths of a millimetre to the inch
	var least: float = canvas.get_theme_constant(&"least_pixel_um", REAL_SIZE) / 25400.0 * dpi
	var steady := SafeArea.covered(window, rect, unobscured, 0.0, corner, dpi)
	var drawn := SafeArea.drawn_at(size, steady, Vector2(get_base()) / scale_by, least * scale_by, float(canvas.get_theme_constant(&"floor", REAL_SIZE)), maxf(gutter, ends))
	var real_um: int = canvas.get_theme_constant(&"um_per_pixel", REAL_SIZE)
	# a look in real millimetres: a base pixel drawn its real size, times the system's zoom and the reader's
	if real_um > 0:
		drawn = real_um / 25400.0 * dpi * float(reads_zoom.call()) * scale_by
	viewport.size_2d_override = Vector2i((size / drawn).round())
	# how big a base pixel is drawn on the glass, said for every finger's target, which reads it as a finger lands; and moved, as a window is made larger at one shape,
	# what is laid out in millimetres laid out again though the canvas holds the same: the outermost first, or a page is planned in the room it is about to leave
	var drawn_um := drawn * 25400.0 / dpi
	if viewport.get_meta(Touch.PIXEL_UM, drawn_um) != drawn_um: canvas.propagate_call(&"queue_sort", [], true)
	viewport.set_meta(Touch.PIXEL_UM, drawn_um)
	canvas.set_insets(SafeArea.insets(SafeArea.covered(window, rect, unobscured, keyboard, corner, dpi), drawn, gutter, ends))
	if turning:
		_measure_again.call_deferred()


## Once the turn is laid out, everything on the canvas asked what it needs again, and laid in the safe rect by it. DEFERRED, NEVER AWAITED: dropped if this is freed first.
func _measure_again() -> void:
	# every piece standing on the canvas
	for piece: Node in canvas.get_children():
		if piece is Control:
			(piece as Control).update_minimum_size()
