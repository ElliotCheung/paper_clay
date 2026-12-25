import 'package:fluent_ui/fluent_ui.dart';

import '../kit/settings.dart';
import '../kit/small.dart';

/// The row in an app's settings where its owner chooses the light it is in.
class ThemeSetting extends StatelessWidget {
  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;
  final String description;

  /// The last row of its pane, which has no line under it.
  final bool last;
  const ThemeSetting({
    super.key,
    required this.value,
    required this.onChanged,
    this.description = 'System follows the setting of this computer',
    this.last = false,
  });

  @override
  Widget build(BuildContext context) => SettingRow(
    title: 'Theme',
    description: description,
    last: last,
    control: SizedBox(
      width: 240,
      child: Segmented<ThemeMode>(
        keyPrefix: 'theme',
        items: const [
          (ThemeMode.system, 'System'),
          (ThemeMode.light, 'Light'),
          (ThemeMode.dark, 'Dark'),
        ],
        selected: value,
        onChanged: onChanged,
      ),
    ),
  );
}
