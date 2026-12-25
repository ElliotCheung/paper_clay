import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The keys of a command, as the system it runs on has them: Control, or
/// Command on a Mac. Write every one the Windows way and ask here.
///
/// ```dart
/// AppKeys.command(LogicalKeyboardKey.keyK)   // the key itself
/// AppKeys.name('Ctrl K')                     // on a key cap: ⌘ K
/// AppKeys.name('Search (Ctrl+K)')            // in a hint: Search (⌘K)
/// ```
abstract final class AppKeys {
  /// Whether this is a Mac's keyboard. A test may say so.
  static bool mac = defaultTargetPlatform == TargetPlatform.macOS;

  static SingleActivator command(
    LogicalKeyboardKey key, {
    bool shift = false,
    bool alt = false,
  }) => SingleActivator(key, control: !mac, meta: mac, shift: shift, alt: alt);

  /// [keys] as this system writes them. A `Kbd` does it by itself.
  static String name(String keys) =>
      mac ? keys.replaceAll('Ctrl+', '⌘').replaceAll('Ctrl', '⌘') : keys;
}
