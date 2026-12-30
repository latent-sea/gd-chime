extends RefCounted

## The words of a piece a plan lays (planned.gd), drawn at the size the plan says, or at their kind's where it says none.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.


## Each of `said` at the size `type`, 0 its kind's; only where it moves: a size set again tells the words their look
## moved, which would lay the planned out again.
static func sized(said: Array[Control], type: int) -> void:
	# every word in the piece; none of one itself planned (planned.gd, words_in)
	for words: Control in said:
		if type > 0 and (not words.has_theme_font_size_override(&"font_size") or words.get_theme_font_size(&"font_size") != type):
			words.add_theme_font_size_override(&"font_size", type)
		elif type == 0 and words.has_theme_font_size_override(&"font_size"):
			words.remove_theme_font_size_override(&"font_size")
