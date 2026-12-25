import Cocoa
import FlutterMacOS
import paper_clay

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let project = FlutterDartProject()
    let arguments = Array(CommandLine.arguments.dropFirst())
    project.dartEntrypointArguments = arguments
    let controller = FlutterViewController(project: project)
    contentViewController = controller
    setContentSize(NSSize(width: 1240, height: 780))
    center()
    if !arguments.contains("--paper") { PaperClayWindow.adopt(self) }
    // For now: who gets a press, for the pictures' log.
    NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
      let at = event.locationInWindow
      let frame = event.window?.contentView?.superview
      let hit = frame?.hitTest(at)
      print(
        "press", at, "in", event.window.map { type(of: $0) } as Any,
        event.window === self, "key", self.isKeyWindow,
        "full", self.styleMask.contains(.fullScreen),
        "hit", hit.map { type(of: $0) } as Any,
        "content", self.contentLayoutRect, self.frame)
      fflush(stdout)
      return event
    }
    RegisterGeneratedPlugins(registry: controller)
    super.awakeFromNib()
  }
}
