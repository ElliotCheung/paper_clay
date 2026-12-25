#!/usr/bin/env python3
"""Moves a repository to another Flutter: writes its tool/flutter.pin.

    tool/pin_flutter.py                       the newest stable, and what is pinned here
    tool/pin_flutter.py 3.50.5                pins it here
    tool/pin_flutter.py 3.50.5 ../app ...     pins it in those folders instead

What goes in is what Flutter's own lists of releases say: the commit, and the
SHA-256 of the archive for each system. A pin kept back on purpose has a file
of its own beside it (tool/flutter-intel-mac.pin), and is written only with
--pin flutter-intel-mac. Nothing is installed and nothing is committed.
README.md, "A new Flutter", says what comes before and after.
"""

import argparse
import json
import pathlib
import re
import sys
import urllib.request

LISTS = "https://storage.googleapis.com/flutter_infra_release/releases/releases_{}.json"
# Our name for a system, the list it is in, and what that list calls its processor.
SYSTEMS = [
    ("windows-x64", "windows", "x64"),
    ("linux-x64", "linux", "x64"),
    ("macos-arm64", "macos", "arm64"),
    ("macos-x64", "macos", "x64"),
]


def releases():
    found = {}
    for system in ("windows", "linux", "macos"):
        with urllib.request.urlopen(LISTS.format(system), timeout=60) as reply:
            found[system] = json.load(reply)
    return found


def newest(lists):
    linux = lists["linux"]
    commit = linux["current_release"]["stable"]
    return next(r["version"] for r in linux["releases"] if r["hash"] == commit and r["channel"] == "stable")


def pin(lists, version):
    """The lines that change with the version."""
    commits, lines = set(), []
    for name, system, processor in SYSTEMS:
        for release in lists[system]["releases"]:
            if (
                release["version"] == version
                and release["channel"] == "stable"
                and release.get("dart_sdk_arch", "x64") == processor
            ):
                commits.add(release["hash"])
                lines.append(f"{name}={release['sha256']}")
    if not lines:
        sys.exit(f"Flutter has no stable release {version}.")
    if len(commits) != 1:
        sys.exit(f"Flutter's lists do not agree on what {version} is: {', '.join(sorted(commits))}")
    if any(not re.fullmatch(r"[a-z0-9-]+=[0-9a-f]{64}", line) for line in lines):
        sys.exit("Flutter's lists hold something that is not a SHA-256.")
    return [f"version={version}", f"commit={commits.pop()}", *lines]


def pinned(file):
    match = re.search(r"^version=(.+)$", file.read_text(encoding="utf-8"), re.M)
    return match[1] if match else "nothing"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("version", nargs="?")
    parser.add_argument("folder", nargs="*", type=pathlib.Path)
    parser.add_argument("--pin", default="flutter", help="another pin than tool/flutter.pin, by its name")
    given = parser.parse_args()
    here = pathlib.Path(__file__).resolve().parent.parent
    lists = releases()
    if given.version is None:
        for file in sorted((here / "tool").glob("*.pin")):
            print(f"{file.stem}: {pinned(file)}")
        print(f"newest stable: {newest(lists)}")
        return
    lines = pin(lists, given.version)
    files = [folder / "tool" / f"{given.pin}.pin" for folder in given.folder or [here]]
    for file in files:
        if not file.is_file():
            sys.exit(f"No pin to move: {file}")
    for file in files:
        was = pinned(file)
        # What the file says about itself stays.
        about = [line for line in file.read_text(encoding="utf-8").splitlines() if line.startswith("#")]
        file.write_text("\n".join([*about, *lines, ""]), encoding="utf-8", newline="\n")
        print(f"{file}: {was} -> {given.version}")


if __name__ == "__main__":
    main()
