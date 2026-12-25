import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../theme.dart';
import 'head.dart';

const glassChannel = 'paper_clay/glass';

const glassSays = MethodChannel(glassChannel);

/// What the things that float are made of.
enum GlassMaterial {
  /// Nothing floats: the app is laid out as on Windows and Linux.
  none,

  /// They float as plain paper: the person asked the system for less
  /// transparency.
  solid,

  /// Paper one can nearly see through, drawn by Flutter: a Mac before
  /// macOS 26.
  frosted,

  /// Apple's Liquid Glass.
  liquid,
}

/// How much paper is in the glass: the more there is to read on it, the more
/// it holds back what lies under it.
enum GlassWeight {
  /// A few controls over the work.
  thin,

  /// A sidebar, a bar with words in it.
  regular,

  /// A menu, a dialog: what is read from top to bottom.
  thick,
}

/// What the system offers and the window needs.
@immutable
class GlassLook {
  final GlassMaterial material;

  /// The person asked the system for more contrast.
  final bool contrast;

  /// How high the strip at the head of the window is where its three buttons
  /// are, and how far from the left they reach. Both nought where the system
  /// keeps them out of the content: in full screen, and on every other
  /// system.
  final double bar, lights;

  const GlassLook(
    this.material, {
    this.contrast = false,
    this.bar = 0,
    this.lights = 0,
  });

  /// As it is without glass.
  static const none = GlassLook(GlassMaterial.none);

  /// Whether anything floats.
  bool get floats => material != GlassMaterial.none;

  @override
  bool operator ==(Object other) =>
      other is GlassLook &&
      other.material == material &&
      other.contrast == contrast &&
      other.bar == bar &&
      other.lights == lights;

  @override
  int get hashCode => Object.hash(material, contrast, bar, lights);
}

/// The Mac's side of it.
abstract final class Glass {
  /// What the system says now. It changes when the person changes their mind
  /// in System Settings, and when the window goes to full screen.
  static final ValueNotifier<GlassLook> look = ValueNotifier(GlassLook.none);

  /// Asks the system once, before the first frame. Off a Mac there is
  /// nothing to ask, and in a test there is no one.
  static Future<void> prepare() async {
    if (defaultTargetPlatform != TargetPlatform.macOS || kIsWeb) return;
    glassSays.setMethodCallHandler((call) async {
      if (call.method == 'look') look.value = lookOf(call.arguments);
    });
    try {
      look.value = lookOf(await glassSays.invokeMethod<Object?>('look'));
    } on MissingPluginException {
      // Built without the Mac half: paper, as everywhere else.
    }
  }

  @visibleForTesting
  static GlassLook lookOf(Object? said) {
    if (said is! Map) return GlassLook.none;
    double number(String key) => (said[key] as num?)?.toDouble() ?? 0;
    final material = said['liquid'] == true
        // It turns nearly solid by itself where the person wants that.
        ? GlassMaterial.liquid
        : said['solid'] == true
        ? GlassMaterial.solid
        : GlassMaterial.frosted;
    return GlassLook(
      material,
      contrast: said['contrast'] == true,
      bar: number('bar'),
      lights: number('lights'),
    );
  }

  /// Moves the window with the pointer that is down.
  static void drag() => _say('drag');

  /// What a double click on a title bar does.
  static void zoom() => _say('zoom');

  static void _say(String method) =>
      unawaited(glassSays.invokeMethod<void>(method).catchError((Object _) {}));
}

/// Lets the paper_clay pieces under it float on glass where the system has
/// it. Put it over the whole app.
class GlassScope extends StatelessWidget {
  /// Another look than the system's: for a test, or a picture.
  final GlassLook? look;
  final Widget child;
  const GlassScope({super.key, this.look, required this.child});

  @override
  Widget build(BuildContext context) => look != null
      ? _GlassLook(look: look!, child: child)
      : ValueListenableBuilder(
          valueListenable: Glass.look,
          builder: (context, look, child) =>
              _GlassLook(look: look, child: child!),
          child: child,
        );
}

class _GlassLook extends InheritedWidget {
  final GlassLook look;
  const _GlassLook({required this.look, required super.child});
  @override
  bool updateShouldNotify(_GlassLook old) => old.look != look;
}

extension GlassTokens on BuildContext {
  /// The look in force here: [GlassLook.none] without a [GlassScope].
  GlassLook get glass =>
      dependOnInheritedWidgetOfExactType<_GlassLook>()?.look ?? GlassLook.none;

  /// Whether this stands on a pane: then it needs no surface of its own.
  bool get onGlass => dependOnInheritedWidgetOfExactType<OnPane>() != null;

  /// Whether that pane is one of a [PaperBar], and round.
  bool get onGlassBar =>
      dependOnInheritedWidgetOfExactType<OnPane>()?.bar ?? false;

  /// A step below what this stands on: a chosen row, the bed of a segmented
  /// control. Opaque on paper, a veil on glass.
  Color get well =>
      onGlass ? _veil(this) : res.solidBackgroundFillColorSecondary;

  /// A step above it: a key cap, the segment that is chosen.
  Color get plate => onGlass ? card.withValues(alpha: dark ? .5 : .72) : card;
}

Color _veil(BuildContext context) =>
    Color(context.dark ? 0x1ffffaf0 : 0x171f1e1b);

/// Says that what is under it stands on a pane.
class OnPane extends InheritedWidget {
  final bool bar;
  const OnPane({super.key, this.bar = false, required super.child});
  @override
  bool updateShouldNotify(OnPane old) => old.bar != bar;
}
