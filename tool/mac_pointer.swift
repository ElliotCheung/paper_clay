// The hand and the eye of tool/mac_pictures.sh: finds a program's window,
// clicks and drags in it. Points are from the window's top left corner.
//
//   mac_pointer window <pid>              id x y width height
//   mac_pointer click <pid> <x> <y>
//   mac_pointer drag <pid> <x> <y> <to x> <to y>
//   mac_pointer scroll <pid> <x> <y> <lines>
//   mac_pointer screen <width> <height>   the sharpest mode of that size, or
//                                         the largest there is
import Cocoa

let words = CommandLine.arguments.dropFirst().map { String($0) }

if words.first == "screen", words.count == 3 {
  let screen = CGMainDisplayID()
  let all = [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary
  let modes = CGDisplayCopyAllDisplayModes(screen, all) as? [CGDisplayMode] ?? []
  func say(_ m: CGDisplayMode) -> String {
    "\(m.width)x\(m.height) (\(m.pixelWidth)x\(m.pixelHeight))"
  }
  print("screen modes:", Set(modes.map(say)).sorted().joined(separator: ", "))
  let usable = modes.filter { $0.isUsableForDesktopGUI() }
  let asked = usable.filter { "\($0.width)" == words[1] && "\($0.height)" == words[2] }
  let best = asked.max { $0.pixelWidth < $1.pixelWidth }
    ?? usable.max { $0.width * $0.height < $1.width * $1.height }
  // For the session: a mode set the short way goes back when this ends.
  var change: CGDisplayConfigRef?
  if let best, CGBeginDisplayConfiguration(&change) == .success {
    CGConfigureDisplayWithDisplayMode(change, screen, best, nil)
    let done = CGCompleteDisplayConfiguration(change, .forSession)
    print("screen now:", say(best), done == .success ? "" : "refused \(done.rawValue)")
  }
  exit(0)
}
guard words.count >= 2, let pid = Int32(words[1]) else { exit(2) }

func window() -> (id: Int, frame: CGRect)? {
  let list =
    CGWindowListCopyWindowInfo(
      [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
    as? [[String: Any]] ?? []
  // The largest: in full screen a program has a second one, for the title bar
  // that waits above the screen.
  var largest: (id: Int, frame: CGRect)?
  for one in list
  where one[kCGWindowOwnerPID as String] as? Int32 == pid
    && one[kCGWindowLayer as String] as? Int == 0
  {
    guard let id = one[kCGWindowNumber as String] as? Int,
      let box = one[kCGWindowBounds as String] as? NSDictionary,
      let frame = CGRect(dictionaryRepresentation: box), frame.width > 200
    else { continue }
    let area = largest.map { $0.frame.width * $0.frame.height } ?? 0
    if frame.width * frame.height > area { largest = (id, frame) }
  }
  return largest
}

guard let found = window() else {
  FileHandle.standardError.write("no window for \(pid)\n".data(using: .utf8)!)
  exit(1)
}

func at(_ i: Int) -> CGPoint {
  CGPoint(
    x: found.frame.minX + CGFloat(Double(words[i])!),
    y: found.frame.minY + CGFloat(Double(words[i + 1])!))
}
func send(_ type: CGEventType, _ point: CGPoint) {
  CGEvent(
    mouseEventSource: nil, mouseType: type, mouseCursorPosition: point,
    mouseButton: .left)?.post(tap: .cghidEventTap)
  usleep(60_000)
}

switch words[0] {
case "window":
  let f = found.frame
  print(found.id, Int(f.minX), Int(f.minY), Int(f.width), Int(f.height))
case "click":
  send(.mouseMoved, at(2))
  send(.leftMouseDown, at(2))
  send(.leftMouseUp, at(2))
case "drag":
  let from = at(2), to = at(4)
  send(.mouseMoved, from)
  send(.leftMouseDown, from)
  for step in 1...12 {
    let part = CGFloat(step) / 12
    send(
      .leftMouseDragged,
      CGPoint(
        x: from.x + (to.x - from.x) * part, y: from.y + (to.y - from.y) * part))
  }
  send(.leftMouseUp, to)
case "scroll":
  send(.mouseMoved, at(2))
  CGEvent(
    scrollWheelEvent2Source: nil, units: .line, wheelCount: 1,
    wheel1: Int32(words[4])!, wheel2: 0, wheel3: 0)?.post(tap: .cghidEventTap)
default: exit(2)
}
