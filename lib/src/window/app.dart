import 'package:fluent_ui/fluent_ui.dart';

import '../../theme.dart';
import '../../window_frame.dart';
import '../glass/look.dart';

/// The root of an app: the theme in both kinds of light, the window's own
/// frame in the colour of the page, and glass where the system has it.
///
/// ```dart
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await Glass.prepare(); // does nothing but on a Mac
///   runApp(PaperApp(title: 'Folio', channel: 'folio/window', home: Shell()));
/// }
/// ```
class PaperApp extends StatelessWidget {
  final String title;

  /// The method channel the app's runner listens on for `setDark`. Without
  /// one the title bar stays as the system has it.
  final String? channel;

  /// What the person chose. Flutter's own three values are the choice, and
  /// `ThemeMode.name` is what to keep of it.
  final ThemeMode themeMode;

  /// Another look for what floats than this system's: for a test.
  final GlassLook? look;
  final Widget home;
  const PaperApp({
    super.key,
    required this.title,
    this.channel,
    this.themeMode = ThemeMode.system,
    this.look,
    required this.home,
  });

  @override
  Widget build(BuildContext context) => GlassScope(
    look: look,
    child: FluentApp(
      title: title,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      builder: (context, child) {
        final page = child ?? const SizedBox.shrink();
        return channel == null
            ? page
            : WindowFrameTheme(channel: channel!, child: page);
      },
      home: home,
    ),
  );
}
