/// What an assistant hands its owner: changes to go through one after
/// another, and what it took out of a document for them.
///
/// * [AgentReview] stands at the foot of the page while changes wait. The
///   page stays in view, so each is decided where it would be made, and not
///   in a list beside it.
/// * [AgentFinding] is one thing it found or made, a table or a text, with
///   what can be done with it.
/// * [FindingTable] is such a table. Each row can say where it was read, so
///   its owner checks a figure against the page in one press.
///
/// The marks and colours are those of `agent.dart`: gold is the assistant's
/// hand, and stays gold until its owner has decided.
///
/// The widgets only draw. The app says what was suggested or found, in its
/// own words, and does what a press asks for.
///
/// Import it by name. `paper_clay.dart` does not export it:
///
/// ```dart
/// import 'package:paper_clay/agent_work.dart';
/// ```
library;

import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';

import 'agent.dart';
import 'common.dart';
import 'src/glass/glass.dart';
import 'theme.dart';
import 'tokens.dart';

const _back = IconData(0xe138, fontFamily: iconFont);
const _next = IconData(0xe13a, fontFamily: iconFont);
const _close = IconData(0xe4f6, fontFamily: iconFont);
const _warning = IconData(0xe4e0, fontFamily: iconFont);

/// The changes an assistant suggests, one at a time, along the foot of the
/// page they are for.
///
/// It keeps its place while its owner goes through them: the buttons do not
/// move from one change to the next, so a run of them is decided with one
/// hand. Go on to the next by itself once one is decided, and take the bar
/// away after the last.
class AgentReview extends StatelessWidget {
  /// The change: "Change “teh” to “the”".
  final String title;

  /// Which one this is, from 1, and how many there are. The way back and on
  /// shows from two.
  final int at, of;

  /// Where it is: "Page 4".
  final String? where;

  /// Why, in the assistant's words.
  final String? reason;

  /// The change itself: a before and after.
  final Widget? child;

  /// The buttons that decide it, the one that accepts last.
  final List<Widget> actions;

  final VoidCallback? onBack, onNext;

  /// Puts the bar away; what waits goes on waiting.
  final VoidCallback? onClose;

  const AgentReview({
    super.key,
    required this.title,
    this.at = 1,
    this.of = 1,
    this.where,
    this.reason,
    this.child,
    this.actions = const [],
    this.onBack,
    this.onNext,
    this.onClose,
  });

  Widget _step(IconData icon, String words, VoidCallback? onPressed) => Tooltip(
    message: words,
    child: IconButton(
      icon: Icon(icon, size: 14, semanticLabel: words),
      onPressed: onPressed,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final under = [?where, ?reason].join(' · ');
    final said = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: AgentMark(size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.bodyStrong,
              ),
              if (child != null)
                Padding(padding: const EdgeInsets.only(top: 2), child: child),
              if (under.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    under,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.caption,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    return Semantics(
      container: true,
      label: of > 1 ? 'Suggestion $at of $of' : 'Suggestion',
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
        decoration: context.onGlass
            ? null
            : BoxDecoration(
                color: context.card,
                border: Border(top: BorderSide(color: context.stroke)),
                boxShadow: const [
                  BoxShadow(
                    color: liftShadow,
                    blurRadius: 4,
                    offset: Offset(0, -1),
                  ),
                ],
              ),
        child: SideOrBelow(
          indent: 28,
          children: [
            said,
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (of > 1) ...[
                  _step(_back, 'The one before', onBack),
                  Text('$at of $of', style: context.caption),
                  _step(_next, 'The next one', onNext),
                  const SizedBox(width: 2),
                ],
                ...actions,
                if (onClose != null)
                  _step(_close, 'Look at them later', onClose),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One thing an assistant took out of a document for its owner: what it is,
/// how much of it there is, a look at it, and what can be done with it.
///
/// It is the assistant's work until its owner uses it, so its mark is gold.
/// Nothing of it is written anywhere by itself: saving it is a button.
class AgentFinding extends StatelessWidget {
  /// What it is, in a few words: "Orders in March".
  final String title;

  /// How much, and from where: "12 rows · pages 3–5".
  final String? detail;

  /// What its owner should know before they rely on it: "2 rows were not
  /// found on the page they name". It stands out.
  final String? caution;

  /// A look at it: the first rows, the first lines, a picture.
  final Widget? child;

  /// What can be done with it, the one done most first.
  final List<Widget> actions;

  /// Opens all of it.
  final VoidCallback? onOpen;

  const AgentFinding({
    super.key,
    required this.title,
    this.detail,
    this.caution,
    this.child,
    this.actions = const [],
    this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final head = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: AgentMark(size: 15),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.small.copyWith(fontWeight: FontWeight.w600),
              ),
              if (detail != null) Text(detail!, style: context.caption),
            ],
          ),
        ),
      ],
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        head,
        if (child != null)
          Padding(padding: const EdgeInsets.only(top: 8), child: child),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        color: context.card,
        border: Border.all(color: context.stroke),
        borderRadius: Metrics.cardRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onOpen == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: body,
            )
          else
            Semantics(
              button: true,
              label: 'Open $title',
              child: HoverButton(
                onPressed: onOpen,
                builder: (context, states) => FocusBorder(
                  focused: states.isFocused,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    decoration: BoxDecoration(
                      color: states.isHovered ? context.subtle : null,
                      borderRadius: Metrics.cardRadius,
                    ),
                    child: body,
                  ),
                ),
              ),
            ),
          if (caution != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Hint(caution!, icon: _warning, tone: ChipTone.warn),
            ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Wrap(spacing: 6, runSpacing: 6, children: actions),
            ),
        ],
      ),
    );
  }
}

/// A table of what was found, for a person to check.
///
/// A column of figures is set to the right, so they stand under each other. A
/// row that says where it was read ([sources]) ends in that place, and a
/// press goes there; one that could not be found there again ([doubtful])
/// carries a warning, in words.
///
/// It lists only the rows in view, so it needs a bounded height, unless
/// [most] keeps it to a few.
class FindingTable extends StatelessWidget {
  final List<String> columns;
  final List<List<String>> rows;

  /// Where each row was read: "Page 4". Null for a row that does not say.
  final List<String?> sources;

  /// The rows that were not found where they say, by their number from 0.
  final Set<int> doubtful;

  /// A row's place was pressed.
  final ValueChanged<int>? onSource;

  /// A look at it: only so many rows, one line each, without their places,
  /// and how many more there are.
  final int? most;

  const FindingTable({
    super.key,
    this.columns = const [],
    required this.rows,
    this.sources = const [],
    this.doubtful = const {},
    this.onSource,
    this.most,
  });

  static final _figure = RegExp(
    r'^[(\-+\u2212\u00b1~<>≤≥]?\s*[$€£¥]?\s*[\d.,\s\u00a0]*\d[\d.,\s\u00a0]*\s*(%|[A-Za-zµ°]{0,3})\)?$',
  );

  int get _across =>
      rows.fold(columns.length, (most, r) => math.max(most, r.length));

  bool _figures(int column) {
    var any = false;
    for (final row in rows) {
      final cell = column < row.length ? row[column].trim() : '';
      if (cell.isEmpty || cell == '-' || cell == '\u2212' || cell == '–') {
        continue;
      }
      if (!_figure.hasMatch(cell)) return false;
      any = true;
    }
    return any;
  }

  /// How wide a column wants to be, and the least it can do with before a word
  /// or a figure breaks: by the letters in it, within reason.
  (double, double) _width(int column) {
    var longest = 0, word = 0;
    void look(String text) {
      longest = math.max(longest, text.length);
      for (final w in text.split(RegExp(r'\s+'))) {
        word = math.max(word, w.length);
      }
    }

    if (column < columns.length) look(columns[column]);
    for (final row in rows.take(200)) {
      if (column < row.length) look(row[column]);
    }
    if (_figures(column)) word = math.max(word, math.min(longest, 14));
    double wide(int letters) => letters * _letter + 16;
    return (wide(longest.clamp(3, 40)), wide(word.clamp(3, 18)));
  }

  static const _letter = 7.6, _place = 84.0;

  /// The columns in [room]: each has the least it needs, and what is left goes
  /// to those that want more.
  static List<double> _fit(List<(double, double)> wants, double room) {
    final least = [for (final (_, l) in wants) l];
    var left = room - least.fold(0.0, (a, b) => a + b);
    if (left <= 0) return least;
    final more = [for (final (w, l) in wants) math.max(0.0, w - l)];
    final asked = more.fold(0.0, (a, b) => a + b);
    if (asked > left) {
      return [for (final (i, l) in least.indexed) l + more[i] / asked * left];
    }
    left -= asked;
    final wide = [for (final (w, l) in wants) math.max(w, l)];
    final all = wide.fold(0.0, (a, b) => a + b);
    return [for (final w in wide) w + w / all * left];
  }

  @override
  Widget build(BuildContext context) {
    final all = _across;
    final figures = [for (var i = 0; i < all; i++) _figures(i)];
    final wants = [for (var i = 0; i < all; i++) _width(i)];
    // A look at it has no room for where each row is from.
    final places = most == null && sources.any((s) => s != null);
    final shown = math.min(rows.length, most ?? rows.length);
    Widget cells(
      List<double> widths,
      List<String> row,
      TextStyle style, {
      int lines = 6,
    }) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, width) in widths.indexed)
          SizedBox(
            width: width,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                i < row.length ? row[i] : '',
                maxLines: lines,
                overflow: TextOverflow.ellipsis,
                textAlign: figures[i] ? TextAlign.right : TextAlign.left,
                style: style.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
      ],
    );

    Widget row(BuildContext context, List<double> widths, int i) {
      final source = i < sources.length ? sources[i] : null;
      final doubt = doubtful.contains(i);
      final words = doubt
          ? 'Not found on ${source?.toLowerCase() ?? 'its page'}'
          : 'Show it on ${source?.toLowerCase()}';
      return Container(
        key: ValueKey('finding-row-$i'),
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.divider)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: cells(
                widths,
                rows[i],
                context.small,
                lines: most == null ? 6 : 1,
              ),
            ),
            if (places)
              SizedBox(
                width: _place,
                child: source == null
                    ? null
                    : Align(
                        alignment: Alignment.topRight,
                        child: Tooltip(
                          message: words,
                          child: HoverButton(
                            onPressed: onSource == null
                                ? null
                                : () => onSource!(i),
                            builder: (context, states) => FocusBorder(
                              focused: states.isFocused,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (doubt) ...[
                                      Icon(
                                        _warning,
                                        size: 12,
                                        color: context.warn,
                                        semanticLabel: words,
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    Flexible(
                                      child: Text(
                                        source,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.caption.copyWith(
                                          color: doubt
                                              ? context.warn
                                              : context.accent,
                                          decoration: states.isHovered
                                              ? TextDecoration.underline
                                              : null,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
          ],
        ),
      );
    }

    Widget? head(List<double> widths) => columns.any((c) => c.isNotEmpty)
        ? Container(
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: context.stroke)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: cells(
                    widths,
                    columns,
                    context.caption.copyWith(fontWeight: FontWeight.w600),
                    lines: most == null ? 3 : 1,
                  ),
                ),
                if (places) const SizedBox(width: _place),
              ],
            ),
          )
        : null;

    Widget table(double width) {
      final room = width - (places ? _place : 0);
      // A look at it shows the columns there is room for.
      var across = all;
      if (most != null) {
        var needs = 0.0;
        across = 0;
        for (final (_, least) in wants) {
          needs += least;
          if (needs > room && across > 0) break;
          across++;
        }
      }
      final widths = _fit(wants.sublist(0, across), room);
      final further = [
        if (rows.length > shown)
          '${rows.length - shown} more ${rows.length - shown == 1 ? 'row' : 'rows'}',
        if (all > across)
          '${all - across} more ${all - across == 1 ? 'column' : 'columns'}',
      ];
      return SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?head(widths),
            if (most != null) ...[
              for (var i = 0; i < shown; i++) row(context, widths, i),
              if (further.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 5, 8, 0),
                  child: Text(
                    'and ${further.join(', ')}',
                    style: context.caption,
                  ),
                ),
            ] else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: rows.length <= 40,
                  itemCount: rows.length,
                  itemBuilder: (context, i) => row(context, widths, i),
                ),
              ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, room) {
        final least = wants.fold(
          places ? _place : 0.0,
          (sum, want) => sum + want.$2,
        );
        final width = room.hasBoundedWidth ? room.maxWidth : least * 1.5;
        if (most != null || least <= width) return table(width);
        // Narrower than that and words break within themselves: it scrolls.
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            height: room.hasBoundedHeight ? null : 400,
            child: table(least),
          ),
        );
      },
    );
  }
}
