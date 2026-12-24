"""Run every test in this folder and refuse to report green unless it ran.

gd-chime. MIT licensed; see the LICENCE file at the root of this folder.

Finds tests/test_*.gd, runs each as its own engine process, and requires THREE
things to agree before calling one passed: the process exited 0, the test said
PASSED and named itself, and nothing in its output is the engine complaining.

Each catches something the others miss. Measured on 4.6.2, a file that will not
parse does exit 1 - but a test that runs, asserts nothing and quits cleanly
also exits 0, and only the named line catches that.

A suite deliberately triggers push_error on every refusal it proves, and
push_warning where a warning is what it proves, so neither an ERROR: nor a
WARNING: line can simply be counted as a failure. Each call prints its own name
in the "at:" line directly below the message and the engine's own complaints do
not, which is the difference this reads: a bad disconnect or a freed instance
reports ERROR: and exits 0, and nothing else would notice.

The engine's warnings are complaints too. Measured on 4.6.2: a control left
unfreed prints WARNING: lines as the process ends - a leaked RID, instances
leaked at exit - after the test has said PASSED, and the process still exits 0;
so does a size set, before it is ready, on a control its anchors will resize.

Each test is a separate process because a class declared in one script is not
registered when another is run bare, so tests sharing a process do not resolve
the same way as tests run alone.

`--part=k/n` runs every n-th test from the k-th, counted from 0, in the order of
their names: the n parts hold every test once, so whoever can run several at a
time runs them all and waits for less. Each part wants a copy of this folder of
its own, since the engine writes its cache into the folder it runs in.

A test that runs longer than TIMEOUT is stopped and counted failed, so one
that hangs fails the run instead of holding it for ever; and what a test prints
is read as UTF-8 with anything that is not put in as a replacement character,
so a stray byte never stops the report (code review 4, item 15).

Deliberately absent: no timing beyond that bound, no choosing tests by name, no
parallel running within a part, and no retries. A flaky test is a defect to
find, not a thing to run twice.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

# the flag that spawns the engine without a console window; absent, and nothing, off Windows
NO_WINDOW = getattr(subprocess, "CREATE_NO_WINDOW", 0)

# the longest one test may run, in seconds, before it is stopped and failed: the slowest suite takes about a minute
TIMEOUT = 600

# lines the engine prints when a script failed rather than ran; an exit code alone misses these
FAILURE_MARKS = ("SCRIPT ERROR", "Parse Error", "Failed to load", "Cannot open file")


def complaints(said: str) -> list[str]:
    """The engine's own errors and warnings, without the push_error and push_warning calls a suite makes."""
    lines = said.splitlines()
    found = []
    # every line, taking an ERROR: or WARNING: whose "at:" underneath does not name the call a suite would have made
    for number, line in enumerate(lines):
        below = lines[number + 1] if number + 1 < len(lines) else ""
        if line.startswith("ERROR: ") and "at: push_error" not in below:
            found.append(line)
        if line.startswith("WARNING: ") and "at: push_warning" not in below:
            found.append(line)
    return found


def main() -> int:
    root, engine = Path(sys.argv[1]), Path(sys.argv[2])
    found = sorted((root / "tests").glob("test_*.gd"))
    # "--part=1/4" is ["1", "4"]; none given is the one part that holds them all
    part, parts = (int(number) for number in (sys.argv[3].removeprefix("--part=").split("/") if len(sys.argv) > 3 else ("0", "1")))
    tests = found[part::parts]

    print(f"{len(found)} test(s) found" + (f", {len(tests)} of them in part {part} of {parts}" if parts > 1 else ""))
    if not tests:
        print("no tests found, so nothing was proved", file=sys.stderr)
        return 1

    failed: list[str] = []
    # one process each, so a test cannot be affected by what another declared
    for test in tests:
        try:
            run = subprocess.run(
                [str(engine), "--headless", "--path", str(root), "--script", str(test.resolve())],
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                timeout=TIMEOUT,
                # no console window for the engine: run from a scheduler, it would open one per test
                creationflags=NO_WINDOW,
            )
            said, code = run.stdout + run.stderr, run.returncode
        except subprocess.TimeoutExpired as stopped:
            # what it printed before it was stopped, read as the finished output is
            printed = b"".join(part for part in (stopped.stdout, stopped.stderr) if isinstance(part, bytes)).decode("utf-8", "replace")
            said, code = printed + f"\nstopped after {TIMEOUT} seconds: it did not finish", 1
        complained = complaints(said)
        errored = any(mark in said for mark in FAILURE_MARKS) or complained
        passed = code == 0 and f"PASSED {test.stem}" in said and not errored

        print(f"{'PASS' if passed else 'FAIL'}  {test.stem}")
        if not passed:
            failed.append(test.stem)
            # every engine complaint, named first, since it is the easiest one to miss in the noise
            for line in complained:
                print(f"  the engine complained: {line}", file=sys.stderr)
            print(said.strip(), file=sys.stderr)

    print(f"{len(tests) - len(failed)} of {len(tests)} passed", file=sys.stderr)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
