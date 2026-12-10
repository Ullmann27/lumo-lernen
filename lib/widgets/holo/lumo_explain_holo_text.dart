part of 'lumo_explain_holo.dart';

// Wort-, Satz- und Kartenbilder. Sie bestehen aus Widgets, damit lange Texte
// sauber umbrechen und mit der Schriftgröße des Geräts mitwachsen.

const _roleColors = {
  WordRole.gap: LumoHolo.gold,
  WordRole.stem: LumoHolo.cyan,
  WordRole.ending: LumoHolo.violet,
  WordRole.sound: LumoHolo.mint,
  WordRole.capital: LumoHolo.gold,
  WordRole.syllable: LumoHolo.rose,
};

Widget _glassChip(String text, Color color,
        {bool strong = false, double size = 15, bool dashed = false}) =>
    Container(
      constraints: const BoxConstraints(minHeight: 34, minWidth: 34),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(strong ? .26 : .12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: color.withOpacity(dashed ? .95 : .8),
          width: dashed || strong ? 1.8 : 1.2,
        ),
        boxShadow: strong
            ? [BoxShadow(color: color.withOpacity(.3), blurRadius: 10)]
            : null,
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: dashed ? color : Colors.white,
          fontSize: size,
          height: 1.15,
          fontWeight: strong || dashed ? FontWeight.w900 : FontWeight.w700,
        ),
      ),
    );

Widget _note(String text, Color color) => Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: color,
        fontSize: 12.5,
        height: 1.25,
        fontWeight: FontWeight.w700,
      ),
    );

class _WordPicture extends StatelessWidget {
  const _WordPicture(this.model, this.accent);
  final WordModel model;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final letters = model.word.characters.toList();
    WordMark? markAt(int index) {
      for (final mark in model.marks) {
        if (index >= mark.start && index < mark.end) return mark;
      }
      return null;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < letters.length; i++)
                if (letters[i] == ' ')
                  const SizedBox(width: 12)
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: Builder(builder: (context) {
                      final mark = markAt(i);
                      final color =
                          mark == null ? accent : _roleColors[mark.role]!;
                      final gap = mark?.role == WordRole.gap;
                      return Container(
                        width: 30,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: color.withOpacity(mark == null ? .08 : .24),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: color.withOpacity(mark == null ? .45 : 1),
                            width: mark == null ? 1 : 2,
                          ),
                        ),
                        child: Text(
                          gap && (letters[i] == '_' || letters[i] == '…')
                              ? '?'
                              : letters[i],
                          style: TextStyle(
                            color: gap ? LumoHolo.gold : Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      );
                    }),
                  ),
            ],
          ),
        ),
        if (model.chips.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final chip in model.chips) _glassChip(chip, LumoHolo.violet),
            ],
          ),
        ],
        if (model.caption.isNotEmpty) ...[
          const SizedBox(height: 8),
          _note(model.caption, accent),
        ],
      ],
    );
  }
}

class _SentencePicture extends StatelessWidget {
  const _SentencePicture(this.model, this.accent);
  final SentenceModel model;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    // Markierte Ausschnitte in Textreihenfolge finden, ohne Überlappung.
    final hits = <(int, int)>[];
    for (final part in model.focus) {
      if (part.isEmpty) continue;
      var from = 0;
      while (true) {
        final at = model.text.indexOf(part, from);
        if (at < 0) break;
        final end = at + part.length;
        if (!hits.any((h) => at < h.$2 && end > h.$1)) hits.add((at, end));
        from = end;
      }
    }
    hits.sort((a, b) => a.$1.compareTo(b.$1));
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final (start, end) in hits) {
      if (start > cursor) {
        spans.add(TextSpan(text: model.text.substring(cursor, start)));
      }
      spans.add(TextSpan(
        text: model.text.substring(start, end),
        style: TextStyle(
          color: LumoHolo.gold,
          fontWeight: FontWeight.w900,
          backgroundColor: LumoHolo.gold.withOpacity(.16),
        ),
      ));
      cursor = end;
    }
    if (cursor < model.text.length) {
      spans.add(TextSpan(text: model.text.substring(cursor)));
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (model.question.isNotEmpty) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: _glassChip(model.question, accent, strong: true, size: 13.5),
          ),
          const SizedBox(height: 8),
        ],
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: accent.withOpacity(.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withOpacity(.4)),
          ),
          child: Text.rich(
            TextSpan(children: spans),
            maxLines: 9,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _CardsPicture extends StatelessWidget {
  const _CardsPicture(this.model, this.accent);
  final CardsModel model;
  final Color accent;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (model.lens.isNotEmpty)
            _glassChip(model.lens, LumoHolo.gold, strong: true, size: 16),
          if (model.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            _note(model.note, accent),
          ],
          if (model.cards.isNotEmpty) ...[
            const SizedBox(height: 4),
            Icon(Icons.keyboard_arrow_down_rounded,
                color: accent.withOpacity(.8), size: 20),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < model.cards.length; i++)
                  _glassChip(
                      model.cards[i], _groupColors[(i + 2) % _groupColors.length],
                      size: 14),
              ],
            ),
          ],
        ],
      );
}

class _SequencePicture extends StatelessWidget {
  const _SequencePicture(this.model, this.accent);
  final SequenceModel model;
  final Color accent;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        runSpacing: 8,
        children: [
          for (var i = 0; i < model.items.length; i++) ...[
            if (i > 0 && model.connector.isNotEmpty)
              Text(
                model.connector,
                style: TextStyle(
                  color: accent,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            if (i == model.gapIndex)
              _glassChip(
                  model.items[i].trim().isEmpty ? '?' : model.items[i],
                  LumoHolo.gold,
                  dashed: true,
                  size: 17)
            else
              _glassChip(model.items[i], accent, size: 15),
          ],
        ],
      );
}
