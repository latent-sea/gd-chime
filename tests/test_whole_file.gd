extends SceneTree

## What must be true of a file written whole: written, it holds every byte and nothing is left beside it; on a disk
## that takes nothing, small write or large, the write says it failed, the file holds what it held before, and nothing
## is left beside it; with no folder to write in, it says so and makes nothing; a file there that holds nothing is
## emptied, and one not there, or holding something, is not.
##   - (T-898) a replace cut short at any step is taken up by the next read: the file's last whole aside with the next
##     beside it reads as the next, the last alone reads as the last, and a first write cut short (only what was being
##     written beside) reads as no file; a last whole left aside beside a file that is there is cleared, not read; a
##     rename that fails removes nothing it wrote, as on Windows the old file may already be gone; a whole cut short
##     that cannot be put back in place is not written over, and the write says it failed; a file removed leaves
##     nothing a read could take up again; the last whole is copied aside, not moved, and a copy that cannot be made
##     stops the write with the file as it was; stopped between any two of a write's steps, the file reads as the old
##     or the new, never as nothing; and a writer killed at random moments while it writes over and over leaves a
##     file there that reads as one whole of what it wrote, every time.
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
## How many writers are killed as they write, how many of them write at once, and how long one is given to start and
## write, in milliseconds.
const KILLS := 60
const WRITERS := 6
const STARTS_WITHIN_MSEC := 30000
## How long a writer writes where nothing kills it, so one whose run was itself killed ends: every wait of its group and more.
const WRITES_FOR_MSEC := 240000
## What the kept file holds before a full disk is asked to take more.
const BEFORE := "{\"kept\": \"before\"}"
## Mounts a 64 KB disk at $1, keeps in it what the file $2 holds, fills it, and runs this script there as the writer.
## Kept as a file to run, since the engine hands a command its arguments through a shell, in quotes, where $ is read.
const ON_A_FULL_DISK := "mount -t tmpfs -o size=64k none \"$1\" && cp \"$2\" \"$1/kept.json\" && { head -c 1000000 /dev/zero > \"$1/fill\" 2> /dev/null; exec \"$3\" --headless --path \"$4\" --script res://tests/test_whole_file.gd -- --full=\"$1\"; }\n"

## Mounts a 64 KB disk at $1 holding a kept file of 40000 bytes, fills it, frees 8 KB, and runs this script there as the
## writer of a small new whole: room for the next written beside, none for the last copied aside.
const ON_A_DISK_WITH_LITTLE_ROOM := "mount -t tmpfs -o size=64k none \"$1\" && head -c 40000 /dev/zero | tr '\\0' k > \"$1/kept.json\" && { head -c 1000000 /dev/zero > \"$1/fill\" 2> /dev/null; truncate -s -8192 \"$1/fill\"; exec \"$2\" --headless --path \"$3\" --script res://tests/test_whole_file.gd -- --copy=\"$1\"; }\n"

var _verdict := Verdict.new()


func _init() -> void:
	# run again as the writer on a full disk: what it found, said one line a size
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--full="):
			_writes_on_a_full_disk(arg.trim_prefix("--full="))
			quit(0)
			return
		# run again as the writer on a disk with room for the next but not the copy aside
		if arg.begins_with("--copy="):
			var kept := arg.trim_prefix("--copy=").path_join("kept.json")
			var said := WholeFile.written_text(kept, "small new")
			print("COPIED %s" % JSON.stringify([said, FileAccess.get_file_as_string(kept).length(), FileAccess.file_exists(kept + WholeFile.KEPT)]))
			quit(0)
			return
		# run again as a writer that writes over and over until it is killed
		if arg.begins_with("--again="):
			_writes_over_and_over(arg.trim_prefix("--again="))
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
	await _verdict.states(_a_replace_cut_short_is_taken_up_by_the_next_read)
	await _verdict.states(_a_rename_that_fails_removes_nothing_it_wrote)
	await _verdict.states(_a_whole_that_cannot_be_put_back_is_not_written_over)
	if OS.has_feature("linux"):
		await _verdict.states(_a_copy_aside_that_fails_stops_the_write)
	await _verdict.states(_stopped_between_any_two_steps_it_reads_old_or_new)
	await _verdict.states(_a_file_removed_leaves_nothing_to_take_up)
	if OS.has_feature("linux"):
		await _verdict.states(_a_writer_killed_at_any_moment_leaves_a_whole)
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


func _a_replace_cut_short_is_taken_up_by_the_next_read() -> void:
	var both := _made("both.json", "x")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(both))
	_made("both.json" + WholeFile.KEPT, "last")
	_made("both.json" + WholeFile.WRITING, "next")
	_verdict.check(WholeFile.read_text(both) == "next" and FileAccess.get_file_as_string(both) == "next" and not FileAccess.file_exists(both + WholeFile.KEPT),
		"cut after its last whole was put aside: it reads as the next, which is put in its place, the last gone: %s" % FileAccess.get_file_as_string(both))
	var last := FOLDER.path_join("last.json")
	_made("last.json" + WholeFile.KEPT, "last")
	_verdict.check(WholeFile.there(last) and WholeFile.read_text(last) == "last" and FileAccess.get_file_as_string(last) == "last",
		"cut with only its last whole aside: it reads as the last, put back")
	var first := FOLDER.path_join("first.json")
	_made("first.json" + WholeFile.WRITING, "part of a fir")
	_verdict.check(not WholeFile.there(first) and WholeFile.read_text(first) == "" and WholeFile.read(first).is_empty() and not FileAccess.file_exists(first),
		"a first write cut short, only what was being written beside: no file, and what is beside is not taken")
	var stale := _made("stale.json", "now")
	_made("stale.json" + WholeFile.KEPT, "before")
	_verdict.check(WholeFile.read_text(stale) == "now" and not FileAccess.file_exists(stale + WholeFile.KEPT),
		"a last whole left aside beside a file that is there is cleared, and the file read")
	var shut_one := FOLDER.path_join("shut.json")
	_made("shut.json" + WholeFile.KEPT, "")
	_verdict.check(WholeFile.emptied(shut_one) and not WholeFile.shut(shut_one), "emptied and shut ask of the file taken up: %s" % FileAccess.file_exists(shut_one))


func _a_rename_that_fails_removes_nothing_it_wrote() -> void:
	# a folder where the file goes makes its rename fail, as a rename on Windows can fail after the old file is gone
	var blocked := FOLDER.path_join("blocked.json")
	DirAccess.make_dir_recursive_absolute(blocked.path_join("in_the_way"))
	var said := WholeFile.written_text(blocked, "the only copy")
	_verdict.check(said != OK, "a write whose rename fails says so: %s" % error_string(said))
	_verdict.check(FileAccess.get_file_as_string(blocked + WholeFile.WRITING) == "the only copy", "and what it wrote is still beside, not removed")


func _a_whole_that_cannot_be_put_back_is_not_written_over() -> void:
	# a replace cut short, its next whole beside, where a folder at the file's name refuses the rename back
	var stuck := FOLDER.path_join("stuck.json")
	DirAccess.make_dir_recursive_absolute(stuck.path_join("in_the_way"))
	_made("stuck.json" + WholeFile.KEPT, "older")
	_made("stuck.json" + WholeFile.WRITING, "newest")
	var said := WholeFile.written_text(stuck, "next")
	_verdict.check(said != OK, "a write that cannot first put a whole cut short back says so: %s" % error_string(said))
	_verdict.check(FileAccess.get_file_as_string(stuck + WholeFile.WRITING) == "newest" and FileAccess.get_file_as_string(stuck + WholeFile.KEPT) == "older",
		"and writes nothing over it: the next whole and the last are still beside, as they were: %s" % FileAccess.get_file_as_string(stuck + WholeFile.WRITING))


func _a_file_removed_leaves_nothing_to_take_up() -> void:
	var gone := _made("gone.json", "kept")
	_made("gone.json" + WholeFile.KEPT, "older")
	_made("gone.json" + WholeFile.WRITING, "newer")
	WholeFile.removed(gone)
	_verdict.check(not WholeFile.there(gone) and not FileAccess.file_exists(gone + WholeFile.KEPT) and not FileAccess.file_exists(gone + WholeFile.WRITING),
		"a file removed, with what lay beside it: nothing is there, and no read takes anything up")


## The writer killed at random moments: a file it writes over and over, a count each time, at `path`.
func _writes_over_and_over(path: String) -> void:
	var ends := Time.get_ticks_msec() + WRITES_FOR_MSEC
	var count := 0
	# each write, the next count, until killed; or until it has written far longer than any kill waits, its run gone
	while Time.get_ticks_msec() < ends:
		count += 1
		WholeFile.written_text(path, "{\"count\": %d, \"pad\": \"%s\"}" % [count, "x".repeat(count % 4000)])


func _a_writer_killed_at_any_moment_leaves_a_whole() -> void:
	var whole := 0
	var counts: Array = []
	# KILLS kills, WRITERS at a time so the engines start side by side, each writer with a file of its own
	for first: int in range(0, KILLS, WRITERS):
		var paths: Array[String] = []
		var writers: Array[int] = []
		# each writer started
		for kill: int in range(first, first + WRITERS):
			var path := _made("again_%d.json" % kill, "{\"count\": 0, \"pad\": \"\"}")
			paths.append(path)
			writers.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/test_whole_file.gd", "--", "--again=" + ProjectSettings.globalize_path(path)]))
		# each writer, once it has written, killed at a moment of its own
		for at: int in WRITERS:
			var limit := Time.get_ticks_msec() + STARTS_WITHIN_MSEC
			# a look every few milliseconds until its first write is there
			while _count_in(paths[at]) <= 0 and Time.get_ticks_msec() < limit:
				OS.delay_msec(5)
			OS.delay_msec(((first + at) * 37) % 100)
			OS.kill(writers[at])
			OS.delay_msec(50)
			var read: Variant = JSON.parse_string(WholeFile.read_text(paths[at])) if WholeFile.there(paths[at]) else null
			if read is Dictionary and read.has("count"):
				whole += 1
				counts.append(int(read["count"]))
	_verdict.check(whole == KILLS, "a writer killed at any moment leaves a file there that reads whole, %d times of %d: %d whole, last counts %s" % [KILLS, KILLS, whole, counts.slice(-5)])
	_verdict.check(counts.all(func(count: int) -> bool: return count > 0), "and every writer had written before it was killed: %s" % [counts])


## The count in the file at `path`, read without putting anything back as WholeFile's reads do; 0 while it cannot be read.
func _count_in(path: String) -> int:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return 0
	return int((parser.data as Dictionary).get("count", 0))


func _a_copy_aside_that_fails_stops_the_write() -> void:
	# a disk with room for a small new whole beside the file, and none for the file's 40000 bytes copied aside
	var disk := ProjectSettings.globalize_path(FOLDER.path_join("little_room"))
	DirAccess.make_dir_recursive_absolute(disk)
	var script := _made("on_a_disk_with_little_room.sh", ON_A_DISK_WITH_LITTLE_ROOM)
	var out: Array = []
	var ran := OS.execute("unshare", ["-rm", "sh", ProjectSettings.globalize_path(script), disk, OS.get_executable_path(), ProjectSettings.globalize_path("res://")], out, true)
	var rows := Array(out[0].split("\n")).filter(func(line: String) -> bool: return line.begins_with("COPIED ")).map(func(line: String) -> Array: return JSON.parse_string(line.trim_prefix("COPIED ")))
	_verdict.check(ran == 0 and rows.size() == 1, "the writer ran on a disk with little room and said what it found: exit %d, %s" % [ran, out[0].right(300)])
	_verdict.check(rows.size() == 1 and rows[0][0] != OK and rows[0][1] == 40000 and not rows[0][2],
		"a copy aside the disk cannot take stops the write, the file as it was, and no part of a copy left: %s" % [rows])


func _stopped_between_any_two_steps_it_reads_old_or_new() -> void:
	# each way a write can be stopped, as the files it leaves: the next whole written beside; the last copied aside too;
	# on Windows the file deleted before the next is moved in; the next in place, the copy not yet removed
	var stops := {
		"after the next is written beside": {"": "old", WholeFile.WRITING: "new"},
		"after the last is copied aside": {"": "old", WholeFile.KEPT: "old", WholeFile.WRITING: "new"},
		"inside the rename on Windows, the file deleted": {WholeFile.KEPT: "old", WholeFile.WRITING: "new"},
		"after the rename, the copy not yet removed": {"": "new", WholeFile.KEPT: "old"}}
	var found := {}
	# each stop, its files made afresh, then read as the next start reads it
	for stop: String in stops:
		var path := FOLDER.path_join("stopped.json")
		WholeFile.removed(path)
		# each file the stop leaves, holding what it held then
		for suffix: String in stops[stop]:
			_made("stopped.json" + suffix, stops[stop][suffix])
		found[stop] = WholeFile.read_text(path) if WholeFile.there(path) else "nothing"
	_verdict.check(found.values().all(func(read: String) -> bool: return read == "old" or read == "new"),
		"stopped between any two of a write's steps, the next start reads the old or the new, never nothing: %s" % [found])
