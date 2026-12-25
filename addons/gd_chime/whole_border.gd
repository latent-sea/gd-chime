extends RefCounted

## A box's square border drawn whole on the screen, however small a base pixel is there.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## The engine draws a square border with no smoothing: a side shows where it covers the middle of a pixel. One thinner
## than a pixel, as two base pixels are on a desk where each is 0.38 of the screen's, falls between two at some places
## and not at others, so a box shows three sides, or two, and a rule under a bar none at all. Drawn as many base pixels
## thick as cover one, a side shows wherever it stands.
##
## A BORDER A PIXEL THICK OR MORE IS LEFT AS IT IS, and so is a box with round corners, which the engine smooths, and one
## that is not the engine's flat box. A BASE PIXEL IS AS LARGE AS THE SCREEN HAS IT AT REST: a pop-up is drawn as it starts to
## arrive, smaller than it will be, and its drawing kept as it grows. The look's own box is never changed: it is asked its border and its room by others.


## `box` as `on` is to draw it: itself, or a copy whose sides thinner than one of the screen's pixels cover one.
static func of(box: StyleBox, on: Control) -> StyleBox:
	var flat := box as StyleBoxFlat
	if flat == null or flat.corner_radius_top_left > 0 or flat.corner_radius_top_right > 0 or flat.corner_radius_bottom_left > 0 or flat.corner_radius_bottom_right > 0:
		return box
	var a_pixel := ceili(1.0 / on.get_viewport().get_final_transform().get_scale().x)
	var thin := [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM].filter(func(side: Side) -> bool: return flat.get_border_width(side) > 0 and flat.get_border_width(side) < a_pixel)
	if thin.is_empty():
		return box
	var whole: StyleBoxFlat = flat.duplicate()
	# each side too thin to be sure of a pixel
	for side: Side in thin:
		whole.set_border_width(side, a_pixel)
	return whole
