extends RefCounted

## A file written whole, or not at all: what an application keeps between runs that a write cut short must never
## spoil - its settings, a list, a sign-in.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## THE ENGINE DOES NOT SAY A WRITE FAILED. On a full disk a file opens for writing as on any other, and a write small
## enough to wait in the engine's buffer answers that it was stored while nothing reaches the disk: the bytes go at the
## close, and a close that fails is said to no one (tried on a full disk, 23 Dec: 100 bytes stored, true; the file 0
## bytes). A file written beside its place and renamed over it on the store's word is then an empty file put over a
## whole one. So the bytes are written beside the file, the file beside is measured on the disk once it is closed, and
## only bytes all there are put in the file's place; anything short is removed, and the file is left as it was.
##
## IT NEVER LEAVES THE FILE BESIDE. What is written aside is `path` + WRITING, there only while it is written.

## The name beside a file that its next whole is written under.
const WRITING := ".writing"


## `bytes` written whole at `path` (an absolute path or user://), over what it held, or not at all: OK, or why not, the
## file left as it was. Its folder must be there.
static func written(path: String, bytes: PackedByteArray) -> Error:
	var beside := path + WRITING
	var file := FileAccess.open(beside, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(bytes)
	file.close()
	# measured on the disk, closed: the engine's own answer to the store is no answer (the header)
	var measured := FileAccess.open(beside, FileAccess.READ)
	var on_disk := -1 if measured == null else measured.get_length()
	measured = null
	if on_disk != bytes.size():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(beside))
		return ERR_FILE_CANT_WRITE
	var moved := DirAccess.rename_absolute(ProjectSettings.globalize_path(beside), ProjectSettings.globalize_path(path))
	if moved != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(beside))
	return moved


## `text` written whole at `path`, as written() writes bytes.
static func written_text(path: String, text: String) -> Error:
	return written(path, text.to_utf8_buffer())


## Whether the file at `path` is there but holds nothing: a write the engine said was stored that never reached the
## disk, before this was used (the header). Such a file is not "nothing kept": it was something, and is lost. One that
## cannot be opened is not known to be (shut()).
static func emptied(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	return file != null and file.get_length() == 0


## Whether the file at `path` is there but cannot be opened now, as while another program holds it: what it holds is not
## known, so nothing may be written over it on the word of a read that found nothing.
static func shut(path: String) -> bool:
	return FileAccess.file_exists(path) and FileAccess.open(path, FileAccess.READ) == null
