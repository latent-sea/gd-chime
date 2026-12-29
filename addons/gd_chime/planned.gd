extends Container

const ScrollFinger := preload("components/primitives/scroll_finger.gd")
const PlannedBars := preload("components/primitives/planned_bars.gd")
const Touch := preload("touch.gd")
const WholeBorder := preload("whole_border.gd")
const Spoken := preload("spoken.gd")
const PlannedWalk := preload("planned_walk.gd")
## The group every planned is in, so one laying out never reaches into another's words: those are its own plan's.
const PLANNED := &"gd_chime_planned"
## Pieces laid where a plan puts them in the room this is given, at the type sizes it gives them: a screen that works out
## its own giving way - every length its own rule's, tried step by step until the screen fits (the templates of
## design/ui/layout) - standing on the floor like any other, its pieces pressed, focused and gone back from as theirs are.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## THE PLAN is asked, with the room and this (so it may read the look's fonts), what stands where: {"rects": a Rect2
## for each piece in order, "types": a type size for each, the size all words in that piece are drawn at, a field's
## typed words among them, 0 leaving them at their kind's, and "size": all of it}, every length in base pixels. It is
## asked again whenever the room moves. It may also say "shown", whether each piece shows, a piece it leaves out
## hidden; "aligns", how each piece's words line up across, a HorizontalAlignment; and "ground", a rect the look's
## `ground` box is drawn in under the pieces, which may reach past this into the room round it - a bar's colour running
## to the window's edges past the safe margin. IT FOLLOWS WHAT ITS PLAN READS (chimes.gd, follow): a value the plan
## read moving - the tab a page shows, a fact's words - lays it out again. WHILE HIDDEN, AS IT IS FIRST SHOWN AGAIN AND
## AS IT IS SCROLLED (its pieces placed again and drawn again where they now stand), THE LAST PLAN STANDS where nothing
## it read, no piece's least room, its size, its scale, how big a base pixel is drawn (the easel's fit alone says it, never a plan, or a plan would ask itself again for ever) nor the look has moved. HIDDEN, ITS BARS KEEP WHERE IT IS SCROLLED.
## LET GO, IT STANDS STILL (chimes.gd, is_silenced): never asked again nor placed, so its pieces leaving ask for nothing.
##
## WHAT DOES NOT FIT SCROLLS, WITH A BAR AND ITS ARROWS SHOWN. Where all of it is longer than the room on an axis,
## the bar's thickness (the look's `bar`) is set aside on that axis and the plan asked again in what is left, at most
## once for each axis; a bar set aside that the plan no longer needs gives its room back and is not shown. A bar is
## drawn over the pieces, so a piece scrolled into its room never hides it, and so is the square where both meet
## (planned_bars.gd). The arrows step by the look's `step`; a wheel steps the same, and a finger pans it (touch.gd).
## A FINGER ON A BAR IS THE BAR'S (touch.gd HOLDS): its thumb drags alone, never panned, so a list let go stays there.
## ITS LEAST IS WHAT IT IS BUILT WITH, nothing unless a height of its own is given - a bar's: what does not fit scrolls
## inside it. It clips what it holds only while it scrolls, so a ground may reach past it. THE ARROWS WALK WHAT IT HOLDS (planned_walk.gd).
##
## IT STANDS WITH THE FLOOR'S OWN MACHINERY, not among the components, as fitted_text.gd does: it sets the size words are
## drawn at, which a component never does (convention_lint.py), and only as its plan says.

## The kind it is built as (ui.gd).
const KIND := &"planned"
## The two bars' kinds, the look's variations of the engine's scroll bars.
const DOWN_BAR := &"PlannedDown"
const ACROSS_BAR := &"PlannedAcross"

var _plan: Callable
var _look: StringName
var _down := VScrollBar.new()
var _across := HScrollBar.new()
var _corner := PlannedBars.new(_down)  # the square where the bars meet, which ranges them
var _finger: ScrollFinger
var _laid: Dictionary = {}  # what the plan said when it was last asked: rects, types and size
var _room := Vector2.ZERO  # the room the plan was last asked in, the bars' set aside
var _asked_in: Array = []  # its size and its scale on the screen when the plan was last asked
var _stale := true  # whether what the plan read or the look moved since it was last asked
var _shown_again := false  # whether it has just been shown again, and not laid out since
var _shown_on := -1  # the frame it was last laid out on as shown again: laid out twice on it, as its words settle, one plan does
var _placing := false  # whether its pieces are being placed, when the bars' values moving lay nothing again
var _scrolled_on := -1  # the frame a bar last moved on, when the plan stands and its pieces are only placed again
var _least: Vector2
var _chimes: RefCounted


func _init(ui: RefCounted, plan: Callable, look: StringName, least: Vector2) -> void:
	_plan = plan
	_look = look
	_least = least
	_chimes = ui.chimes
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_to_group(Touch.TAKES)
	add_to_group(PLANNED)
	# each bar its look's, after the pieces in the tree, so it is drawn over them and pressed before them
	for bar: ScrollBar in [_down, _across]:
		bar.theme_type_variation = DOWN_BAR if bar == _down else ACROSS_BAR
		# filling the rect it is fitted in, never shrunk to the engine's least
		bar.size_flags_horizontal = Control.SIZE_FILL
		bar.size_flags_vertical = Control.SIZE_FILL
		bar.add_to_group(Touch.HOLDS)
		add_child(bar, false, Node.INTERNAL_MODE_BACK)
	add_child(PlannedWalk.new(self), false, Node.INTERNAL_MODE_BACK)
	add_child(_corner, false, Node.INTERNAL_MODE_BACK)
	_down.value_changed.connect(_scrolled)
	_across.value_changed.connect(_scrolled)
	_finger = ScrollFinger.new(self, ui.motion, _down, _across)


## A bar moved, by its arrows, its thumb, a wheel or a finger: the pieces placed again where it now shows them.
func _scrolled(_to: float) -> void:
	if not _placing:
		_scrolled_on = Engine.get_process_frames()
		queue_sort()


func _get_minimum_size() -> Vector2:
	return _least


## The pieces it lays, in the plan's order: every child but its bars.
func pieces() -> Array[Control]:
	var held: Array[Control] = []
	# the children added by the builder, which are the pieces; the bars and the walk are internal
	held.assign(get_children())
	return held


## Its two bars, down and across, shown or not.
func bars() -> Array[ScrollBar]:
	return [_down, _across]


## Every label and every field a piece holds, a field's typed words sized as a label's are, its own internal ones among
## them, as a text keeps its own; none in a planned inside it, whose words its own plan sizes (a nested plan's blocks: an
## outer pass took their sizes away and the words showed small for a frame, Ian 2026-11-06). Put in `found` in one walk of
## the piece: a list of many rows walks every one as it is laid (T-1050).
static func words_in(piece: Node, found: Array[Control] = []) -> Array[Control]:
	# the piece and everything under it, internal children included, but no planned's inside it
	for child: Node in piece.get_children(true):
		if child.is_in_group(PLANNED):
			continue
		if child is Label or child is LineEdit:
			found.append(child)
		words_in(child, found)
	return found


## Every label among them.
static func labels_in(piece: Node) -> Array[Label]:
	var found: Array[Label] = []
	found.assign(words_in(piece).filter(func(one: Control) -> bool: return one is Label))
	return found


## What the plan said when it was last asked: {"rects", "types", "size"}, in base pixels.
func laid() -> Dictionary:
	return _laid


## The plan asked in the room, with a bar's room set aside on an axis that
## overflows, and given back where it no longer needs it; then whether each
## bar shows. Returns [the plan's answer, the room it was asked in].
func _planned() -> Array:
	var thickness := float(get_theme_constant(&"bar", _look))
	var set_aside := Vector2.ZERO  # 1 on an axis whose bar's room is set aside
	var asked := {}
	var room := size
	# at most a pass for each axis: each sets aside room on one not yet set aside
	for _pass: int in 3:
		room = size - Vector2(set_aside.y, set_aside.x) * thickness
		var answer := {}
		# the plan asked, and followed: what it read moving asks it again as this is laid out next
		_chimes.follow(self, &"plan", func() -> void: answer["plan"] = _plan.call(room, self), func() -> void: _stale = true; queue_sort())
		asked = answer["plan"]
		var over := Vector2(1.0 if asked["size"].x > room.x + 0.5 else 0.0, 1.0 if asked["size"].y > room.y + 0.5 else 0.0)
		if over.x <= set_aside.x and over.y <= set_aside.y:
			break
		set_aside = Vector2(maxf(set_aside.x, over.x), maxf(set_aside.y, over.y))
	return [asked, room]


func _notification(what: int) -> void:
	# freed, it follows nothing more: a ring after would reach a piece no longer there
	if what == NOTIFICATION_PREDELETE:
		_chimes.unfollow(self, &"plan")
		return
	Spoken.frame_told(self, what)
	if what == NOTIFICATION_ACCESSIBILITY_UPDATE: Spoken.list_whole(self)
	# laid out only once it has a room, its bars hidden till then, and never once its app is let go: no plan for nothing
	_stale = _stale or what == NOTIFICATION_THEME_CHANGED
	_shown_again = _shown_again or what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree()
	if what != NOTIFICATION_SORT_CHILDREN or _chimes.is_silenced():
		return
	if size.x <= 0.0 or size.y <= 0.0:
		_corner.hides(bars())
		return
	# what the plan stands on beyond what it reads: its size, its scale on the screen, how big a base pixel is drawn on the glass (easel.gd), each piece's least room
	var asked_in: Array = [size, get_global_transform_with_canvas().get_scale(), get_viewport().get_meta(Touch.PIXEL_UM, 0.0), pieces().map(func(piece: Control) -> Vector2: return piece.get_combined_minimum_size())]
	# the last plan kept while hidden, on the first layout after being shown again, and scrolled, nothing it stood on having moved
	if not ((_shown_again or Engine.get_process_frames() in [_shown_on, _scrolled_on] or not is_visible_in_tree()) and not _stale and asked_in == _asked_in):
		var answer: Array = _planned()
		_laid = answer[0]
		_room = answer[1]
		_asked_in = asked_in
		_stale = false
	_shown_on = Engine.get_process_frames() if _shown_again and is_visible_in_tree() else _shown_on
	_shown_again = _shown_again and not is_visible_in_tree()
	var all: Vector2 = _laid["size"]
	var thickness := float(get_theme_constant(&"bar", _look))
	_placing = true
	# hidden, the bars keep their range and so where it is scrolled: a plan made for a place left would clamp it to the top
	if is_visible_in_tree():
		_corner.ranged(bars(), _room, all, float(get_theme_constant(&"step", _look)), thickness)
	clip_contents = _down.visible or _across.visible
	fit_child_in_rect(_down, Rect2(_room.x, 0.0, thickness, _room.y))
	fit_child_in_rect(_across, Rect2(0.0, _room.y, _room.x, thickness))
	var offset := Vector2(_across.value, _down.value)
	var held := pieces()
	# each piece at its type size, then where the plan puts it, less how far it is scrolled
	for at: int in held.size():
		var type: int = _laid["types"][at]
		var said: Array[Control] = []
		if not held[at].is_in_group(PLANNED):
			words_in(held[at], said)
		# every word in the piece, sized as the plan says or as its kind says; none of one itself planned (words_in)
		for words: Control in said:
			# only where it moves: a size set again tells the words their look moved, which would lay this out again
			if type > 0 and (not words.has_theme_font_size_override(&"font_size") or words.get_theme_font_size(&"font_size") != type):
				words.add_theme_font_size_override(&"font_size", type)
			elif type == 0 and words.has_theme_font_size_override(&"font_size"):
				words.remove_theme_font_size_override(&"font_size")
		var rect: Rect2 = _laid["rects"][at]
		fit_child_in_rect(held[at], Rect2(rect.position - offset, rect.size))
		# scrolled, drawn again where it now stands, as when every scroll asked the plan again: some draw on whole pixels
		if _scrolled_on == Engine.get_process_frames(): held[at].queue_redraw()
		held[at].visible = _laid["shown"][at] if _laid.has("shown") else true
		# the piece's words lined up as the plan says, where it says
		for words: Control in said.filter(func(one: Control) -> bool: return one is Label) if _laid.has("aligns") else []:
			(words as Label).horizontal_alignment = _laid["aligns"][at]
	_placing = false
	queue_accessibility_update(); queue_redraw()  # a piece hidden now may cut a reader's list short (Spoken.list_whole)


func _draw() -> void:
	if _laid.has("ground"):
		draw_style_box(WholeBorder.of(get_theme_stylebox(&"ground", _look), self), _laid["ground"])


func _gui_input(event: InputEvent) -> void:
	if PlannedBars.wheeled(event, _down, _across):
		accept_event()


## A finger along its way, where it can move for it (touch.gd).
func takes_finger(axis: StringName, travel: Vector2) -> bool:
	return _finger.takes(axis, travel)


func finger_moved(_travel: Vector2, relative: Vector2) -> void:
	_finger.moved(relative)


func finger_ended(velocity: Vector2, _cancelled: bool) -> void:
	_finger.ended(velocity)


static func build(ui: RefCounted, desc: RefCounted, parent: Node) -> Control:
	var made: Control = ui.primitive(KIND).new(ui, desc.props["plan"], desc.props["look"], desc.props["least"])
	ui.attach(made, parent, desc.facts)
	return made
