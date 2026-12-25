import Cocoa
import FlutterMacOS

/// The Mac half of `glass.dart`: Apple's own glass behind Flutter's
/// controls, and a window whose content runs up under its title bar.
///
/// Nothing here runs by itself. An app that never asks for glass gets a
/// channel nobody calls.
public final class PaperClayPlugin: NSObject, FlutterPlugin {
  static let name = "paper_clay/glass"

  private let channel: FlutterMethodChannel
  private weak var view: NSView?
  private var watching = false

  private init(channel: FlutterMethodChannel, view: NSView?) {
    self.channel = channel
    self.view = view
    super.init()
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: name, binaryMessenger: registrar.messenger)
    let plugin = PaperClayPlugin(channel: channel, view: registrar.view)
    registrar.addMethodCallDelegate(plugin, channel: channel)
    registrar.register(GlassFactory(), withId: name)
  }

  public func handle(
    _ call: FlutterMethodCall, result: @escaping FlutterResult
  ) {
    let window = view?.window ?? NSApp.windows.first { $0.isVisible }
    switch call.method {
    case "look":
      watch()
      result(look(of: window))
    case "set":
      if let of = call.arguments as? [String: Any],
        let id = (of["id"] as? NSNumber)?.int64Value
      {
        GlassFactory.panes[id]?.view?.take(GlassLook(of))
      }
      result(nil)
    case "drag":
      GlassWindow.of(window)?.drag()
      result(nil)
    case "zoom":
      GlassWindow.titleBarWasDoubleClicked(window)
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// What the app has to know of the system and its window to draw the rest.
  private func look(of window: NSWindow?) -> [String: Any] {
    let system = NSWorkspace.shared
    var look: [String: Any] = [
      "liquid": GlassHost.liquid,
      "solid": system.accessibilityDisplayShouldReduceTransparency,
      "contrast": system.accessibilityDisplayShouldIncreaseContrast,
    ]
    if let bar = GlassWindow.of(window)?.bar {
      look["bar"] = bar.height
      look["lights"] = bar.lights
    }
    return look
  }

  /// Tells the app when any of that changes.
  private func watch() {
    if watching { return }
    watching = true
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(changed),
      name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
      object: nil)
    NotificationCenter.default.addObserver(
      self, selector: #selector(changed), name: GlassWindow.changed,
      object: nil)
  }

  @objc private func changed() {
    channel.invokeMethod("look", arguments: look(of: view?.window))
  }
}
