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
    RegisterGeneratedPlugins(registry: controller)
    super.awakeFromNib()
  }
}
