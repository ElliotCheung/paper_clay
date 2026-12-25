import Cocoa
import FlutterMacOS

/// A window whose content runs from edge to edge, under a title bar that is
/// not drawn. An app asks for it where it makes its window, before it shows:
///
///     PaperClayWindow.adopt(self)
public enum PaperClayWindow {
  public static func adopt(_ window: NSWindow) {
    GlassWindow.adopt(window)
  }
}

/// Keeps the title bar out of the way of what Flutter draws under it.
///
/// The window has an empty toolbar, because that is what gives it the
/// height, the round corners and the place of the three buttons that a Mac
/// window with controls at its head has. The toolbar would take every click
/// on what lies under it, so those are handed on to Flutter here.
final class GlassWindow: NSObject {
  static let changed = Notification.Name("paper_clay.window")
  private static var all: [ObjectIdentifier: GlassWindow] = [:]

  static func of(_ window: NSWindow?) -> GlassWindow? {
    window.flatMap { all[ObjectIdentifier($0)] }
  }

  static func adopt(_ window: NSWindow) {
    if of(window) != nil { return }
    all[ObjectIdentifier(window)] = GlassWindow(window)
  }

  private weak var window: NSWindow?
  private var monitor: Any?
  /// The press that was handed on, until its button is let go.
  private var press: NSEvent?
  private var full = false

  private init(_ window: NSWindow) {
    self.window = window
    super.init()
    window.styleMask.insert(.fullSizeContentView)
    window.titlebarAppearsTransparent = true
    window.titleVisibility = .hidden
    window.titlebarSeparatorStyle = .none
    window.toolbarStyle = .unified
    showBar(true)

    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(entersFull),
      name: NSWindow.willEnterFullScreenNotification, object: window)
    center.addObserver(
      self, selector: #selector(leavesFull),
      name: NSWindow.willExitFullScreenNotification, object: window)
    // Measured again once the window stands still.
    for settled in [
      NSWindow.didEnterFullScreenNotification,
      NSWindow.didExitFullScreenNotification,
    ] {
      center.addObserver(
        self, selector: #selector(settles), name: settled, object: window)
    }
    center.addObserver(
      self, selector: #selector(closes),
      name: NSWindow.willCloseNotification, object: window)
    monitor = NSEvent.addLocalMonitorForEvents(matching: [
      .leftMouseDown, .leftMouseDragged, .leftMouseUp,
      .rightMouseDown, .rightMouseDragged, .rightMouseUp, .scrollWheel,
    ]) { [weak self] event in
      guard let self else { return event }
      return self.handOn(event) ? nil : event
    }
  }

  private func showBar(_ shown: Bool) {
    guard let window else { return }
    if shown {
      let bar = NSToolbar(identifier: "paper_clay")
      bar.displayMode = .iconOnly
      bar.allowsUserCustomization = false
      window.toolbar = bar
    } else {
      window.toolbar = nil
    }
  }

  // In full screen the empty bar would lie over the head of the content.
  @objc private func entersFull() {
    full = true
    showBar(false)
    NotificationCenter.default.post(name: Self.changed, object: nil)
  }

  @objc private func leavesFull() {
    full = false
    showBar(true)
    NotificationCenter.default.post(name: Self.changed, object: nil)
  }

  @objc private func settles() {
    NotificationCenter.default.post(name: Self.changed, object: nil)
  }

  @objc private func closes() {
    guard let window else { return }
    if let monitor { NSEvent.removeMonitor(monitor) }
    monitor = nil
    NotificationCenter.default.removeObserver(self)
    Self.all[ObjectIdentifier(window)] = nil
  }

  /// How high the bar is, and how far from the left its three buttons reach.
  var bar: (height: Double, lights: Double) {
    guard let window, !full, let content = window.contentView else {
      return (0, 0)
    }
    let height = content.frame.height - window.contentLayoutRect.maxY
    let last = window.standardWindowButton(.zoomButton)
    let lights = last.map { $0.convert($0.bounds, to: nil).maxX } ?? 0
    return (Double(max(0, height)), Double(lights))
  }

  // -- Clicks ---------------------------------------------------------------

  private var flutter: FlutterViewController? {
    func find(_ controller: NSViewController?) -> FlutterViewController? {
      if let found = controller as? FlutterViewController { return found }
      for child in controller?.children ?? [] {
        if let found = find(child) { return found }
      }
      return nil
    }
    return find(window?.contentViewController)
  }

  /// Gives an event over the empty bar to Flutter. False leaves it to the
  /// system.
  private func handOn(_ event: NSEvent) -> Bool {
    guard let window, event.window === window, let flutter else {
      return false
    }
    switch event.type {
    case .leftMouseDragged where press != nil: flutter.mouseDragged(with: event)
    case .rightMouseDragged where press != nil:
      flutter.rightMouseDragged(with: event)
    case .leftMouseUp where press != nil:
      press = nil
      flutter.mouseUp(with: event)
    case .rightMouseUp where press != nil:
      press = nil
      flutter.rightMouseUp(with: event)
    case .leftMouseDown where lies(event, over: window):
      press = event
      flutter.mouseDown(with: event)
    case .rightMouseDown where lies(event, over: window):
      press = event
      flutter.rightMouseDown(with: event)
    case .scrollWheel where lies(event, over: window):
      flutter.scrollWheel(with: event)
    default: return false
    }
    return true
  }

  /// Whether [event] falls on the empty bar: not on its buttons, not while
  /// a sheet is up, and not on a window that a click has yet to bring
  /// forward.
  private func lies(_ event: NSEvent, over window: NSWindow) -> Bool {
    guard !full, window.isKeyWindow, window.attachedSheet == nil,
      let content = window.contentView, let frame = content.superview,
      event.locationInWindow.y >= window.contentLayoutRect.maxY,
      event.locationInWindow.y < content.frame.height - 3
    else { return false }
    guard let hit = frame.hitTest(event.locationInWindow) else { return false }
    return !hit.isDescendant(of: content) && !(hit is NSControl)
  }

  // -- Moving the window ----------------------------------------------------

  /// Moves the window with the pointer, from the press that was handed on.
  func drag() {
    guard let window, let press, press.type == .leftMouseDown else { return }
    self.press = nil
    // The system takes the pointer from here and keeps the button's release
    // to itself; Flutter is told of one, or it would wait for it.
    if let up = NSEvent.mouseEvent(
      with: .leftMouseUp, location: press.locationInWindow,
      modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
      windowNumber: window.windowNumber, context: nil, eventNumber: 0,
      clickCount: 1, pressure: 0)
    {
      flutter?.mouseUp(with: up)
    }
    window.performDrag(with: press)
  }

  /// Does what the person chose in System Settings for a double click on a
  /// title bar.
  static func titleBarWasDoubleClicked(_ window: NSWindow?) {
    switch UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") {
    case "None": break
    case "Minimize": window?.performMiniaturize(nil)
    default: window?.performZoom(nil)
    }
  }
}
