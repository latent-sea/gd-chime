extends RefCounted

## The marks a page is drawn with that the engine's own font does not have: ▲ ▼ ▶ ◀ ▴ ▾ ✕ ✓ ← →.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## THE DEFAULT FONT, Open Sans, HAS NONE OF THEM, and the engine then draws each from whatever font the machine has. A
## machine with none shows a box in its place, and two machines show two different marks. So the framework carries its
## own, a font of these ten alone, and hands it to the default font as the first place to look (join): the same mark
## on every machine. The machine's fonts are still asked after it, for a player's name in another alphabet.
##
## THE FONT IS HELD HERE AS TEXT, not as a file beside this one, so it needs no import and is in every export. It is
## made by marks/make_marks.py, where a mark is added; TTF is never written by hand.

const TTF := "AAEAAAAKAIAAAwAgT1MvMoHVfzYAAACsAAAAYGNtYXAAEeggAAABDAAAAJRnbHlm8VMUrgAAAaAAAAHEaGVhZGYxSPMAAANkAAAANmhoZWEPbgTUAAADnAAAACRobXR4Pw4D8QAAA8AAAAAsbG9jYQAACqAAAAPsAAAAMG1heHAAEAARAAAEHAAAACBuYW1lCawaUAAABDwAAACYcG9zdAADAAAAAATUAAAAIAADBXgCWAAFAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABMVFNFAEAhkCcVCFr9tgAACFoCSgAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAwAKAAAADAAMAAAAAACIAAAAAAAAAAoAACGQAAAhkAAAAAEAACGSAAAhkgAAAAIAACWyAAAlsgAAAAMAACW0AAAltAAAAAQAACW2AAAltgAAAAUAACW8AAAlvAAAAAYAACW+AAAlvgAAAAcAACXAAAAlwAAAAAgAACcTAAAnEwAAAAkAACcVAAAnFQAAAAoAAwAjAFEG0QRjAAMABwALAAABAQEBAQEBAQEBAQEG0fmYAAAGaPuq/jT/dAHMAAD+NACMAcwCAAAAALQAAAEh/j4AjgHC++4BwgCO/j4AAAADAEEAUQbvBGMAAwAHAAsAAAEBAQEBAQEBAQEBAQBBBmgAAPmYBOIBzP90/jQAAAHMAIz+NAK0AAD/TAAAAmP+Pv9yAcL9CgHC/3L+PgAAAAEAPP8QBcgFAAACAAABAQEAPALGAsb/EAXw+hAAAAAAAQA8AB4DsQPyAAIAAAEBAQA8AboBuwAeA9T8LAAAAAABADz/EAXIBQAAAgAAAQEBADwAAAWM/xAF8P0IAAAAAAEAPP8QBcgFAAACAAABAQEAPAWM/ToFAAAA+hAAAAAAAQA8AB4DsQPyAAIAAAEBAQA8A3X+RQPyAAD8LAAAAAABADz/EAXIBQAAAgAAAQEBBcj6dAWM/xAC+AL4AAAAAAEBIgC5BTwE9gAFAAABAQEBAQEBIgCMAOYCHACM/WwClABu/ugDDP+c/CcAAgEDAJUFhwUVAAMABwAAAQEBAQEBAQEBkQP2/3L8CgAAA/YAjvwKBRX8Dv9yA/L8nAPy/3L8DgABAAAAAQAAQkqkO18PPPUACwfQAAAAAAAAAAAAAAAAAAAAAAAj/xAG7wUVAAAACAACAAEAAAAAAAEAAAha/bYAAAcSACMAAAbvAAEAAAAAAAAAAAAAAAAAAAALA+gAAAcSACMHEgBBBgQAPAPsADwGBAA8BgQAPAPsADwGBAA8Bo0BIgaNAQMAAAAAAAAAAAAAAFAAAACgAAAAwAAAAOAAAAEAAAABIAAAAUAAAAFgAAABjAAAAcQAAQAAAAsAEAAEAAAAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAQANgADAAEECQABABwAAAADAAEECQACAA4AHAADAAEECQAEABwAKgADAAEECQAGABwARgBnAGQALQBjAGgAaQBtAGUAIABtAGEAcgBrAHMAUgBlAGcAdQBsAGEAcgBnAGQALQBjAGgAaQBtAGUAIABtAGEAcgBrAHMAZwBkAC0AYwBoAGkAbQBlAC0AbQBhAHIAawBzAAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
## Each mark the font has.
const HAD := "▲▼▶◀▴▾✕✓←→"

static var _font: FontFile


## The font of the marks, made once.
static func font() -> FontFile:
	if _font == null:
		_font = FontFile.new()
		_font.data = Marshalls.base64_to_raw(TTF)
	return _font


## The marks given to the engine's default font, once: it looks here for what it has not, before the machine's fonts.
static func join() -> void:
	var base := ThemeDB.fallback_font
	if not base.fallbacks.has(font()):
		base.fallbacks = [font()] as Array[Font] + base.fallbacks
