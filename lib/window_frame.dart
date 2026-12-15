import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

/// The native window frame around the app.
///
/// The app paints solid surfaces of its own; the runner colours the title
/// bar to match them, and needs to know which brightness the app is in
/// because that can differ from the Windows setting. Each app's Windows
/// runner listens on its own method channel (for example `imprint/window`)
/// and answers `setDark` with a bool.
abstract final class WindowFrame {
  static MethodChannel? _channel;
  static bool? _dark;

  /// Names the method channel the app's runner listens on. [WindowFrameTheme]
  /// does this; call it yourself only when you tint without that widget.
  static void connect(String channel) {
    if (_channel?.name == channel) return;
    _channel = MethodChannel(channel);
    _dark = null;
  }

  /// Tints the title bar and frame to the app's theme. Does nothing until a
  /// channel is connected, and nothing when the brightness is unchanged.
  static Future<void> setDark(bool dark) async {
    final channel = _channel;
    if (channel == null || _dark == dark) return;
    _dark = dark;
    try {
      await channel.invokeMethod<void>('setDark', dark);
    } on MissingPluginException {
      // No runner (tests): nothing to tint.
    } on PlatformException {
      // Best effort: the frame keeps the system theme.
    }
  }
}

/// Tells the window frame the app's current brightness, over [channel].
class WindowFrameTheme extends StatefulWidget {
  /// The method channel the app's Windows runner listens on.
  final String channel;
  final Widget child;
  const WindowFrameTheme({
    super.key,
    required this.channel,
    required this.child,
  });
  @override
  State<WindowFrameTheme> createState() => _WindowFrameThemeState();
}

class _WindowFrameThemeState extends State<WindowFrameTheme> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tint();
  }

  @override
  void didUpdateWidget(WindowFrameTheme old) {
    super.didUpdateWidget(old);
    if (old.channel != widget.channel) _tint();
  }

  void _tint() {
    WindowFrame.connect(widget.channel);
    WindowFrame.setDark(FluentTheme.of(context).brightness == Brightness.dark);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
