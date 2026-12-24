extends SceneTree

## What must be true of a file written whole: written, it holds every byte and nothing is left beside it; on a disk
## that takes nothing, small write or large, the write says it failed, the file holds what it held before, and nothing
## is left beside it; with no folder to write in, it says so and makes nothing; a file there that holds nothing is
## emptied, and one not there, or holding something, is not.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## Run:  godot --headless --path <this folder> --script res://tests/test_whole_file.gd
##
## A full disk is a real one: a 64 KB tmpfs, filled, in a mount namespace of the run's own (`unshare`), where this
## script runs again as the writer (`--full=<folder>`) and says what it found. Where there is no `unshare` (Windows)
## no full disk can be made and that property is not asked: the run says so, and the night's run in the cloud asks it.

const WholeFile := preload("res://addons/gd_chime/whole_file.gd")
const Verdict := preload("res://tests/verdict.gd")

## The folder these files are written in, made fresh for the run.
const FOLDER := "user://test_whole_file"
## What the kept file holds before a full disk is asked to take more.
const BEFORE := "{\"kept\": \"before\"}"
## Mounts a 64 KB disk at $1, keeps in it what the file $2 holds, fills it, and runs this script there as the writer.
## Kept as a file to run, since the engine hands a command its arguments through a shell, in quotes, where $ is read.
const ON_A_FULL_DISK := "mount -t tmpfs -o size=64k none \"$1\" && cp \"$2\" \"$1/kept.json\" && { head -c 1000000 /dev/zero > \"$1/fill\" 2> /dev/null; exec \"$3\" --headless --path \"$4\" --script res://tests/test_whole_file.gd -- --full=\"$1\"; }\n"

var _verdict := Verdict.new()


func _init() -> void:
	# run again as the writer on a full disk: what it found, said one line a size
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--full="):
			_writes_on_a_full_disk(arg.trim_prefix("--full="))
			quit(0)
			return
	DirAccess.make_dir_recursive_absolute(FOLDER)
	await _verdict.states(_written_it_holds_every_byte_and_nothing_is_left_beside)
	if OS.has_feature("linux"):
		await _verdict.states(_on_a_full_disk_it_fails_and_the_file_holds_what_it_held)
	else:
		print("  not asked here: on a full disk it fails and the file holds what it held (no full disk can be made off Linux)")
	await _verdict.states(_with_no_folder_it_fails_and_makes_nothing)
	await _verdict.states(_a_file_holding_nothing_is_emptied_and_no_other)
	quit(_verdict.deliver(get_script()))


## A file of `name` in the run's folder, holding `text`, written as any file is.
func _made(name: String, text: String) -> String:
	var path := FOLDER.path_join(name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	return path


func _written_it_holds_every_byte_and_nothing_is_left_beside() -> void:
	var path := _made("settings.json", "{\"old\": true}")
	var bytes := PackedByteArray()
	bytes.resize(70000)
	bytes.fill(7)
	var said := WholeFile.written(path, bytes)
	_verdict.check(said == OK, "written, it says OK: %s" % error_string(said))
	_verdict.check(FileAccess.get_file_as_bytes(path) == bytes, "written, it holds every byte: %d" % FileAccess.get_file_as_bytes(path).size())
	_verdict.check(not FileAccess.file_exists(path + WholeFile.WRITING), "written, nothing is left beside it")
	_verdict.check(WholeFile.written_text(path, "new") == OK and FileAccess.get_file_as_string(path) == "new", "written as text, it holds the text: %s" % FileAccess.get_file_as_string(path))


## The writer on the full disk at `folder`: a small write, which the engine holds and says it stored, and a large one,
## which it tries and is refused, each said as size, error, what the file holds, and whether anything is left beside.
func _writes_on_a_full_disk(folder: String) -> void:
	var path := folder.path_join("kept.json")
	# each size asked of the full disk
	for size: int in [100, 70000]:
		var bytes := PackedByteArray()
		bytes.resize(size)
		bytes.fill(65)
		var said := WholeFile.written(path, bytes)
		print("WROTE %s" % JSON.stringify([size, said, FileAccess.get_file_as_string(path), FileAccess.file_exists(path + WholeFile.WRITING)]))


func _on_a_full_disk_it_fails_and_the_file_holds_what_it_held() -> void:
	var disk := ProjectSettings.globalize_path(FOLDER.path_join("full"))
	DirAccess.make_dir_recursive_absolute(disk)
	var script := _made("on_a_full_disk.sh", ON_A_FULL_DISK)
	var before := _made("before.json", BEFORE)
	var out: Array = []
	var ran := OS.execute("unshare", ["-rm", "sh", ProjectSettings.globalize_path(script), disk, ProjectSettings.globalize_path(before), OS.get_executable_path(), ProjectSettings.globalize_path("res://")], out, true)
	# what the writer said, one row a size
	var rows := Array(out[0].split("\n")).filter(func(line: String) -> bool: return line.begins_with("WROTE ")).map(func(line: String) -> Array: return JSON.parse_string(line.trim_prefix("WROTE ")))
	_verdict.check(ran == 0 and rows.size() == 2, "the writer ran on a full disk and said what it found: exit %d, %s" % [ran, out[0].right(400)])
	# each size the writer asked
	for row: Array in rows:
		_verdict.check(row[1] != OK, "%d bytes on a full disk, it says it failed: %s" % [row[0], error_string(row[1])])
		_verdict.check(row[2] == BEFORE, "%d bytes on a full disk, the file holds what it held: '%s'" % [row[0], row[2].left(60)])
		_verdict.check(not row[3], "%d bytes on a full disk, nothing is left beside it" % row[0])


func _with_no_folder_it_fails_and_makes_nothing() -> void:
	var path := FOLDER.path_join("not_made").path_join("list.json")
	var said := WholeFile.written_text(path, "[]")
	_verdict.check(said != OK, "with no folder, it says it failed: %s" % error_string(said))
	_verdict.check(not DirAccess.dir_exists_absolute(path.get_base_dir()), "with no folder, it makes none")


func _a_file_holding_nothing_is_emptied_and_no_other() -> void:
	_verdict.check(WholeFile.emptied(_made("emptied.json", "")), "a file there holding nothing is emptied")
	_verdict.check(not WholeFile.emptied(_made("whole.json", "{}")), "a file holding something is not emptied")
	_verdict.check(not WholeFile.emptied(FOLDER.path_join("never.json")), "a file not there is not emptied")
