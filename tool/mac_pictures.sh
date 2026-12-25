#!/usr/bin/env bash
# On a Mac: builds the example, opens it in each of its states, tries the
# parts of the head that lie under the title bar, and takes a picture of
# every state into the folder named. It fails if a click there does not
# arrive.
#
#   tool/mac_pictures.sh <folder>
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
out="${1:?name a folder for the pictures}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
cd "$root/example"
flutter build macos --release
app="$root/example/build/macos/Build/Products/Release/paper_clay_example.app/Contents/MacOS/paper_clay_example"
swiftc -O -o "$out/pointer" "$root/tool/mac_pointer.swift"
"$out/pointer" screen 1440 900

pid=
start() {
  "$app" "$@" >>"$out/app.log" 2>&1 &
  pid=$!
  for _ in $(seq 1 40); do
    "$out/pointer" window "$pid" >/dev/null 2>&1 && break
    sleep 0.5
  done
  osascript -e "tell application \"System Events\" to set frontmost of (first process whose unix id is $pid) to true" >/dev/null 2>&1 || true
  sleep 2
}
stop() {
  kill "$pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null || true
}
shot() {
  local id
  id="$("$out/pointer" window "$pid" | cut -d' ' -f1)"
  screencapture -x -o -l"$id" "$out/$1.png"
  echo "took $1"
}
# arrived <how many by now> <where>
arrived() {
  local all
  all="$(grep -c '^chose Edit' "$out/app.log" || true)"
  [ "$all" -eq "$1" ] || { echo "A click under the title bar did not arrive $2." >&2; exit 1; }
  echo "a click under the title bar arrived $2"
}

for theme in light dark; do
  flag=(); [ "$theme" = dark ] && flag=(--dark)
  start ${flag[@]+"${flag[@]}"}; shot "$theme"; stop
  start ${flag[@]+"${flag[@]}"} --down=300; shot "$theme-down"; stop
  start ${flag[@]+"${flag[@]}"} --swatches; shot "$theme-swatches"; stop
  start ${flag[@]+"${flag[@]}"} --dialog --down=300; shot "$theme-dialog"; stop
  start ${flag[@]+"${flag[@]}"} --frosted --down=300; shot "$theme-frosted"; stop
done
start --solid --down=300; shot light-solid; stop

# The head: these are under the title bar, where the system would keep every
# click to itself.
start --down=300
before="$("$out/pointer" window "$pid")"
"$out/pointer" click "$pid" 395 26; sleep 0.5; shot clicked-edit
arrived 1 'in a window'
"$out/pointer" click "$pid" 485 26; sleep 0.8; shot clicked-menu
"$out/pointer" click "$pid" 485 80; sleep 0.8; shot chose-from-menu
"$out/pointer" drag "$pid" 800 40 860 90; sleep 0.8
after="$("$out/pointer" window "$pid")"
echo "window before the drag: $before"
echo "window after the drag:  $after"
"$out/pointer" click "$pid" 1195 26; sleep 0.5; shot clicked-save
stop

# In full screen the window's buttons are gone and the bar starts at the edge.
start --down=300
osascript -e 'tell application "System Events" to keystroke "f" using {control down, command down}' || true
sleep 3; shot full-screen
"$out/pointer" click "$pid" 395 26; sleep 0.5; shot full-screen-clicked
arrived 2 'in full screen'
"$out/pointer" click "$pid" 485 26; sleep 0.8; shot full-screen-menu
"$out/pointer" click "$pid" 1000 600; sleep 0.5
osascript -e 'tell application "System Events" to keystroke "f" using {control down, command down}' || true
sleep 3; shot back-in-a-window
stop

# How long the frames take while the pages go by, on each kind of pane.
for material in liquid frosted paper; do
  start "--$material" --scroll; sleep 5; stop
done
start --alone --scroll; sleep 5; stop
grep scrolled "$out/app.log" || true

# As the person asked the system for it, where this Mac lets a script do so.
for wish in reduceTransparency increaseContrast; do
  if defaults write com.apple.universalaccess "$wish" -bool true 2>/dev/null; then
    start --down=300; shot "light-$wish"; stop
    defaults write com.apple.universalaccess "$wish" -bool false
  else
    echo "this Mac does not let a script set $wish"
  fi
done
