/// The pieces the apps are laid out with: a named sidebar, a start box,
/// the evidence panel beside the work, one search over everything, settings
/// as a dialog and a short message with Undo. It names no icon of any app
/// and takes them all as arguments.
///
/// It holds the names it had in 0.7.0 and gets no more. What came since is in
/// `pieces.dart` and `window.dart`, which hold these too.
library;

export 'src/kit/ask_box.dart' show AskBox, ResumeRow;
export 'src/kit/base.dart' show KitTokens;
export 'src/kit/messages.dart'
    show PlainError, Toast, dismissMessage, showMessage, showProblem, showToast;
export 'src/kit/panels.dart' show EvidencePanel, FloatingBar, SplitWithPanel;
export 'src/kit/search.dart' show PaletteItem, showCommandPalette;
export 'src/kit/settings.dart'
    show SettingRow, SettingsPane, showSettingsDialog;
export 'src/kit/shortcuts.dart' show Kbd, ShortcutScope;
export 'src/kit/sidebar.dart'
    show
        AppSidebar,
        NewRow,
        SideItem,
        SideLabel,
        SideRow,
        SidebarToggle,
        sidebarWidth;
export 'src/kit/small.dart' show CountBadge, Dot, Segmented;
