import Cocoa
import FlutterMacOS

/// How one pane of glass looks, as `glass.dart` asks for it.
struct GlassLook {
  var radius: CGFloat = 16
  /// Room round the pane inside its view, for the shadow and the light at
  /// its edge: Flutter cuts a hosted view off at its bounds.
  var margin: CGFloat = 0
  var tint: NSColor?
  var dark = false
  var clear = false

  init(_ arguments: Any?) {
    guard let of = arguments as? [String: Any] else { return }
    func number(_ key: String) -> CGFloat? {
      (of[key] as? NSNumber).map { CGFloat($0.doubleValue) }
    }
    radius = number("radius") ?? radius
    margin = number("margin") ?? margin
    dark = of["dark"] as? Bool ?? dark
    clear = of["clear"] as? Bool ?? clear
    if let argb = (of["tint"] as? NSNumber)?.int64Value {
      func part(_ shift: Int64) -> CGFloat {
        CGFloat((argb >> shift) & 0xff) / 255
      }
      tint = NSColor(
        srgbRed: part(16), green: part(8), blue: part(0), alpha: part(24))
    }
  }
}

/// A pane of glass. It only draws: the controls on it are Flutter's, painted
/// over it, and every click goes to them.
final class GlassHost: NSView {
  /// Whether this Mac draws Liquid Glass (macOS 26 and later), and this app
  /// was built with a kit that knows it (Xcode 26 and later).
  static var liquid: Bool {
    #if compiler(>=6.2)
      if #available(macOS 26.0, *) { return true }
    #endif
    return false
  }

  private var look: GlassLook
  private let pane: NSView

  init(_ look: GlassLook) {
    self.look = look
    #if compiler(>=6.2)
      if #available(macOS 26.0, *) {
        let glass = NSGlassEffectView()
        glass.contentView = NSView()
        pane = glass
      } else {
        pane = NSView()
      }
    #else
      pane = NSView()
    #endif
    super.init(frame: .zero)
    addSubview(pane)
    take(look)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("made in code only") }

  override var isFlipped: Bool { true }
  override func hitTest(_ point: NSPoint) -> NSView? { nil }

  func take(_ look: GlassLook) {
    self.look = look
    // The app's theme can differ from the system's.
    appearance = NSAppearance(named: look.dark ? .darkAqua : .aqua)
    #if compiler(>=6.2)
      if #available(macOS 26.0, *), let glass = pane as? NSGlassEffectView {
        glass.cornerRadius = look.radius
        glass.tintColor = look.tint
        glass.style = look.clear ? .clear : .regular
      }
    #endif
    needsLayout = true
  }

  override func layout() {
    super.layout()
    pane.frame = bounds.insetBy(dx: look.margin, dy: look.margin)
  }
}

final class GlassFactory: NSObject, FlutterPlatformViewFactory {
  final class Pane { weak var view: GlassHost? }

  /// The panes on screen, by the number Flutter knows them by.
  static var panes: [Int64: Pane] = [:]

  func create(
    withViewIdentifier viewId: Int64, arguments args: Any?
  ) -> NSView {
    Self.panes = Self.panes.filter { $0.value.view != nil }
    let view = GlassHost(GlassLook(args))
    let pane = Pane()
    pane.view = view
    Self.panes[viewId] = pane
    return view
  }

  func createArgsCodec() -> (FlutterMessageCodec & NSObjectProtocol)? {
    FlutterStandardMessageCodec.sharedInstance()
  }
}
