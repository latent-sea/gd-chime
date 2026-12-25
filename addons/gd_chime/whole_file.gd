extends RefCounted

## A file written whole, or not at all: what an application keeps between runs that a write cut short must never
## spoil - its settings, a list, a sign-in.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## THE ENGINE DOES NOT SAY A WRITE FAILED. On a full disk a file opens for writing as on any other, and a write small
## enough to wait in the engine's buffer answers that it was stored while nothing reaches the disk: the bytes go at the
## close, and a close that fails is said to no one (tried on a full disk, 23 Dec: 100 bytes stored, true; the file 0
## bytes). So the bytes are written beside the file (WRITING), measured on the disk once it is closed, and only bytes
## all there go on to replace it.
##
## A RENAME DOES NOT REPLACE IN ONE STEP ON WINDOWS. The engine's Windows build deletes the file there, then moves the
## new one in (its exe calls DeleteFileW and MoveFileW, never MoveFileExW; desktop-build, 25 Dec): a stop between the
## two leaves nothing at the name. So the file's last whole is first copied aside (KEPT), and checked as the new one is,
## then the new one renamed over the file, and only then the copy removed, on every system alike. A stop at any moment
## leaves the file, or its last whole aside with the next checked whole beside it, and READING TAKES THAT UP: every read
## of a file this writes goes through read(), read_text(), there(), emptied() or shut(), which finish a replace cut
## short before anything is read, and removed() removes what a write leaves beside a file first, so nothing taken up
## brings a removed file back.
##
## A FILE IS WRITTEN AND READ ON ONE THREAD. A read's take-up is for a write that was cut short; on another thread it
## would move or remove the files of a write going on.
##
## A write that fails removes nothing it wrote: on Windows the file there may already be gone, the new one the only copy.
## What is left beside is taken up, or written over by the next write.
##
## NOTHING HERE FORCES A FILE TO THE DISK: the engine has no call for it (FileAccess.flush empties its own buffer only).
## A kill at any moment is survived; a lost power is only as safe as the system makes a rename that replaces a file, which
## is why the new whole is renamed over the file, not into an empty place: ext4, as Linux and Android keep it, writes a
## file's bytes before a rename that replaces another is kept. Where the bytes must be on the disk, C++ does it
## (authority's written_whole.h).

## The name beside a file that its next whole is written under.
const WRITING := ".writing"
## The name beside a file that its last whole is kept under while the next is put in its place.
const KEPT := ".old"


## Where the whole of `path` lies, a replace cut short finished first where it can be: `path`, the name it lies under
## where it cannot be moved back, or "" where there is none. A file whose first write was cut short has none: what
## is beside it may be part of a write, and only a write checked whole is ever kept aside beside it.
static func _taken_up(path: String) -> String:
	var here := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		# a replace that ended before its last whole was removed: done with now
		if FileAccess.file_exists(path + KEPT):
			DirAccess.remove_absolute(here + KEPT)
		return path
	if not FileAccess.file_exists(path + KEPT):
		return ""
	# cut between the last whole put aside and the next put in its place: the next, checked whole before, else the last
	var whole := path + WRITING if FileAccess.file_exists(path + WRITING) else path + KEPT
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(whole), here) != OK:
		return whole
	DirAccess.remove_absolute(here + KEPT)
	return path


## `bytes` written whole at `path` (an absolute path or user://), over what it held, or not at all: OK, or why not, the
## file left as it was or its last whole kept aside to be taken up. Its folder must be there. A whole cut short that
## cannot be put back in place is not written over: the write fails, and it waits beside to be taken up.
static func written(path: String, bytes: PackedByteArray) -> Error:
	var at := _taken_up(path)
	if at != "" and at != path:
		return ERR_FILE_CANT_WRITE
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
	var here := ProjectSettings.globalize_path(path)
	# the last whole copied aside, and checked, before the next replaces it, so a stop between the two leaves one (the header)
	if FileAccess.file_exists(path):
		var was := FileAccess.open(path, FileAccess.READ)
		if was == null:
			return FileAccess.get_open_error()
		var kept_was := was.get_length()
		was = null
		var copied := DirAccess.copy_absolute(here, here + KEPT)
		if copied != OK:
			return copied
		# measured on the disk, as the next whole is: a copy short of the file is no copy
		var kept := FileAccess.open(path + KEPT, FileAccess.READ)
		var kept_is := -1 if kept == null else kept.get_length()
		kept = null
		if kept_is != kept_was:
			DirAccess.remove_absolute(here + KEPT)
			return ERR_FILE_CANT_WRITE
	var moved := DirAccess.rename_absolute(ProjectSettings.globalize_path(beside), here)
	if moved != OK:
		return moved
	DirAccess.remove_absolute(here + KEPT)
	return OK


## `text` written whole at `path`, as written() writes bytes.
static func written_text(path: String, text: String) -> Error:
	return written(path, text.to_utf8_buffer())


## What the file at `path` holds whole, a replace cut short taken up first; nothing where there is no file.
static func read(path: String) -> PackedByteArray:
	var at := _taken_up(path)
	return PackedByteArray() if at == "" else FileAccess.get_file_as_bytes(at)


## What the file at `path` holds as text, as read() reads it.
static func read_text(path: String) -> String:
	var at := _taken_up(path)
	return "" if at == "" else FileAccess.get_file_as_string(at)


## Whether a whole of the file at `path` is there, a replace cut short taken up first.
static func there(path: String) -> bool:
	return _taken_up(path) != ""


## The file at `path` removed, and first what a write leaves beside it, so no read takes a removed file up again.
static func removed(path: String) -> void:
	var here := ProjectSettings.globalize_path(path)
	DirAccess.remove_absolute(here + KEPT)
	DirAccess.remove_absolute(here + WRITING)
	DirAccess.remove_absolute(here)


## Whether the file at `path` is there but holds nothing: a write the engine said was stored that never reached the
## disk, before this was used (the header). Such a file is not "nothing kept": it was something, and is lost. One that
## cannot be opened is not known to be (shut()).
static func emptied(path: String) -> bool:
	var at := _taken_up(path)
	var file: FileAccess = null if at == "" else FileAccess.open(at, FileAccess.READ)
	return file != null and file.get_length() == 0


## Whether the file at `path` is there but cannot be opened now, as while another program holds it: what it holds is not
## known, so nothing may be written over it on the word of a read that found nothing.
static func shut(path: String) -> bool:
	var at := _taken_up(path)
	return at != "" and FileAccess.open(at, FileAccess.READ) == null
