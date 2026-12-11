import 'package:flutter/material.dart';

/// „Lumos Hilfe“: ein beschriftetes Feld für alle Hilfen einer Aufgabe.
///
/// Die Reihenfolge ist bei jeder Aufgabe gleich, damit ein Kind sie nur einmal
/// lernen muss: zuerst die Lernwege von der kleinen zur großen Hilfe, darunter
/// Lernmaterial zum Anfassen, dann Lumos Stimme und zuletzt aufklappbar die
/// weiteren Hilfen. Jede Hilfe bleibt erreichbar; nichts liegt mehr hinter
/// einer unbeschrifteten Blätter-Leiste.
class LearningHelpChoices extends StatefulWidget {
  const LearningHelpChoices({
    super.key,
    this.ways = const [],
    this.featured = const [],
    this.voice = const [],
    this.more = const [],
    this.openMore = false,
  });

  /// Lernwege als gleich große Kacheln, in fester Reihenfolge.
  final List<Widget> ways;

  /// Lernmaterial mit eigener Vorschau, über die ganze Breite.
  final List<Widget> featured;

  /// Lumos Stimme: wiederholen, langsamer, stoppen.
  final List<Widget> voice;

  /// Weitere Hilfen, hinter „Mehr Hilfen“.
  final List<Widget> more;

  /// Öffnet „Mehr Hilfen“ von selbst, sobald eine Hilfe läuft.
  final bool openMore;

  @override
  State<LearningHelpChoices> createState() => _LearningHelpChoicesState();
}

class _LearningHelpChoicesState extends State<LearningHelpChoices> {
  final GlobalKey _moreArea = GlobalKey();
  late bool _open = widget.openMore;

  @override
  void didUpdateWidget(LearningHelpChoices oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.openMore && !oldWidget.openMore) _open = true;
  }

  void _toggle() {
    setState(() => _open = !_open);
    if (!_open) return;
    // Das Kind soll sehen, was aufgegangen ist.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _moreArea.currentContext;
      if (!mounted || target == null) return;
      Scrollable.ensureVisible(target,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
    });
  }

  Widget _grid(double width, double scale) {
    final ways = widget.ways;
    final columns = width >= 600
        ? 3
        : (width >= 300 && scale <= 1.3)
            ? 2
            : 1;
    final rows = <Widget>[];
    for (var start = 0; start < ways.length; start += columns) {
      final end = (start + columns).clamp(0, ways.length);
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 8));
      rows.add(IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = start; i < end; i++) ...[
            if (i > start) const SizedBox(width: 8),
            Expanded(child: ways[i]),
          ],
        ]),
      ));
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }

  @override
  Widget build(BuildContext context) {
    final more = Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: widget.more,
    );
    final onlyMore =
        widget.ways.isEmpty && widget.featured.isEmpty && widget.voice.isEmpty;
    if (onlyMore) return more;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    return Container(
      key: const ValueKey('lumo-help-panel'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xE6102F5E), Color(0xE60A2148)],
        ),
        border: Border.all(color: const Color(0x8053DDFD), width: 1.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
              child: Row(children: [
                const Icon(Icons.support_rounded,
                    size: 20, color: Color(0xFFFFD675)),
                const SizedBox(width: 8),
                Flexible(
                  child: Text.rich(
                    TextSpan(children: [
                      const TextSpan(text: 'Lumos Hilfe'),
                      if (widget.ways.length > 1)
                        const TextSpan(
                          text: '  ·  Such dir aus, was dir hilft',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFBFE9F6)),
                        ),
                    ]),
                    key: const ValueKey('lumo-help-title'),
                    style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white),
                  ),
                ),
              ]),
            ),
          ),
          if (widget.ways.isNotEmpty)
            LayoutBuilder(
                builder: (context, constraints) =>
                    _grid(constraints.maxWidth, scale)),
          for (final card in widget.featured) ...[
            const SizedBox(height: 8),
            card,
          ],
          if (widget.voice.isNotEmpty || widget.more.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 4,
              children: [
                ...widget.voice,
                if (widget.more.isNotEmpty)
                  Tooltip(
                    message: 'Weitere Lernwege',
                    child: TextButton.icon(
                      key: const ValueKey('learning-more-help'),
                      onPressed: _toggle,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: const Color(0xFFFFD675),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      icon: Icon(_open
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded),
                      label: Text(_open ? 'Weniger Hilfen' : 'Mehr Hilfen'),
                    ),
                  ),
              ],
            ),
          ],
          if (widget.more.isNotEmpty)
            // Zugeklappt bleiben die Hilfen im Baum, sind aber nicht
            // antippbar, nicht fokussierbar und für Vorlesehilfen still.
            ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: _open ? 1 : 0,
                child: ExcludeFocus(
                  excluding: !_open,
                  child: ExcludeSemantics(
                    excluding: !_open,
                    child: IgnorePointer(
                      ignoring: !_open,
                      child: Padding(
                        key: _moreArea,
                        padding: const EdgeInsets.only(top: 4, bottom: 2),
                        child: SizedBox(width: double.infinity, child: more),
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
}
