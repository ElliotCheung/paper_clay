// The hand and the eye of tool/mac_pictures.sh: finds a program's window,
// clicks and drags in it. Points are from the window's top left corner.
//
//   mac_pointer window <pid>              id x y width height
//   mac_pointer click <pid> <x> <y>
//   mac_pointer drag <pid> <x> <y> <to x> <to y>
//   mac_pointer scroll <pid> <x> <y> <lines>
import Cocoa

let words = CommandLine.arguments.dropFirst().map { String($0) }
guard words.count >= 2, let pid = Int32(words[1]) else { exit(2) }

func window() -> (id: Int, frame: CGRect)? {
  let list =
    CGWindowListCopyWindowInfo(
      [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
    as? [[String: Any]] ?? []
  for one in list
  where one[kCGWindowOwnerPID as String] as? Int32 == pid
    && one[kCGWindowLayer as String] as? Int == 0
  {
    guard let id = one[kCGWindowNumber as String] as? Int,
      let box = one[kCGWindowBounds as String] as? NSDictionary,
      let frame = CGRect(dictionaryRepresentation: box), frame.width > 200
    else { continue }
    return (id, frame)
  }
  return nil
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
