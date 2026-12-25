extends SceneTree

## What must be true of the marks the framework carries (marks.gd): the engine's own font still has none of them, so
## they are still needed; with the machine's fonts not asked, each is drawn, and as something, from the framework's;
## each takes the room it always took, and no line grows by one; joined twice, they are there once; and a letter the
## default font has is still its own.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_marks.gd

const Marks := preload("res://addons/gd_chime/marks.gd")
const NeededSettings := preload("res://addons/gd_chime/needed_settings.gd")
const Verdict := preload("res://tests/verdict.gd")

## The size they are measured at, and how far each moves the pen at it: as a Linux machine's fonts drew them (T-801).
const SIZE := 1000
const MOVES := {"▲": 770, "▼": 770, "▶": 770, "◀": 770, "▴": 502, "▾": 502, "✕": 838, "✓": 838, "←": 905, "→": 905}

var _verdict := Verdict.new()


func _init() -> void:
	var base := ThemeDB.fallback_font as FontFile
	var had := Array(Marks.HAD.split(""))
	_verdict.check(had.size() == MOVES.size() and had.all(func(mark: String) -> bool: return MOVES.has(mark)), "every mark is measured here")
	_verdict.check(not had.any(func(mark: String) -> bool: return base.has_char(mark.unicode_at(0))), "the engine's own font has none of them")
	var line := base.get_height(SIZE)
	var letter := base.get_string_size("a", HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE)
	# no font of the machine's, so what is drawn is the framework's or nothing
	base.allow_system_fallback = false
	NeededSettings.apply(root)
	NeededSettings.apply(root)
	_verdict.check(base.fallbacks.count(Marks.font()) == 1, "joined twice, they are there once")
	var font: RID = Marks.font().get_rids()[0]
	var writes := TextServerManager.get_primary_interface()
	# each mark, as the default font is asked to write it
	for mark: String in had:
		var glyph := writes.font_get_glyph_index(font, SIZE, mark.unicode_at(0), 0)
		writes.font_render_glyph(font, Vector2i(SIZE, 0), glyph)
		var drawn := writes.font_get_glyph_size(font, Vector2i(SIZE, 0), glyph)
		var written := base.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE)
		_verdict.check(base.has_char(mark.unicode_at(0)) and glyph > 0 and drawn.x > SIZE / 4.0 and drawn.y > SIZE / 4.0, "%s is drawn: %s" % [mark, drawn])
		_verdict.check(absf(written.x - MOVES[mark]) <= 1.0 and written.y == line, "%s takes the room it took, and its line is no taller: %s" % [mark, written])
	_verdict.check(base.get_string_size("a", HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE) == letter, "a letter is the default font's own")
	base.allow_system_fallback = true
	quit(_verdict.deliver(get_script()))
