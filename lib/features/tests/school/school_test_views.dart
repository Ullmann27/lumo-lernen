import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/school_exercise_generator.dart' show Curriculum;
import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_design_system.dart';
import '../../../widgets/design/lumo_motion.dart';
import '../../../widgets/fox/lumo_character.dart';
import '../iq/iq_style.dart';
import '../iq/iq_widgets.dart';
import 'school_test_builder.dart';
import 'school_test_catalog.dart';
import 'school_test_feedback.dart';
import 'school_test_result.dart';

/// Farbe und Symbol eines Schulfachs.
({Color color, IconData icon}) schoolSubjectStyle(SchoolTestSubject subject) =>
    switch (subject) {
      SchoolTestSubject.mathematik => (
          color: const Color(0xFFFFA63D),
          icon: Icons.calculate_rounded
        ),
      SchoolTestSubject.deutsch => (
          color: const Color(0xFFB79BFF),
          icon: Icons.menu_book_rounded
        ),
      SchoolTestSubject.sachunterricht => (
          color: const Color(0xFF5EE6B8),
          icon: Icons.public_rounded
        ),
    };

const _months = [
  'Jänner', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', //
  'August', 'September', 'Oktober', 'November', 'Dezember',
];

/// Datum wie in Österreich üblich: 3. Jänner 2027.
String schoolDateLabel(DateTime d) => '${d.day}. ${_months[d.month - 1]} ${d.year}';

const _green = Color(0xFF5EE6B8);
const _amber = Color(0xFFFFC94A);

/// Kopfzeile der Testseiten: Zurück, „Aufgabe 3 von 15“ und ein Balken mit
/// einem Abschnitt je Themenbereich.
class SchoolTestHeader extends StatelessWidget {
  const SchoolTestHeader({
    super.key,
    required this.paper,
    required this.index,
    required this.onBack,
  });

  final SchoolTestPaper paper;

  /// Nummer der aktuellen Aufgabe ab 0; gleich der Zahl der erledigten.
  final int index;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final total = paper.items.length;
    final reduced = LumoMotion.reduced(context);
    var start = 0;
    final segments = <Widget>[];
    for (final area in paper.definition.areas) {
      final done = ((index - start) / area.count).clamp(0.0, 1.0).toDouble();
      if (segments.isNotEmpty) segments.add(const SizedBox(width: 4));
      segments.add(Expanded(
        flex: area.count,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: done),
            duration: reduced ? Duration.zero : const Duration(milliseconds: 350),
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 9,
              backgroundColor: const Color(0x55FFFFFF),
              color: LumoVisualTokens.cyanBright,
            ),
          ),
        ),
      ));
      start += area.count;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
      child: Row(
        children: [
          IqRoundButton(
            key: const ValueKey('school-test-back'),
            icon: Icons.arrow_back_rounded,
            label: 'Zurück',
            onPressed: onBack,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Aufgabe ${(index + 1).clamp(1, total)} von $total',
                    key: const ValueKey('school-test-progress'),
                    maxLines: 1,
                    style: iqText(17, weight: FontWeight.w900, shadows: iqScrim),
                  ),
                ),
                const SizedBox(height: 7),
                ExcludeSemantics(child: Row(children: segments)),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Startseite eines Tests: was geprüft wird und wie der Test abläuft.
class SchoolTestIntroView extends StatelessWidget {
  const SchoolTestIntroView({
    super.key,
    required this.test,
    required this.onStart,
    required this.onBack,
    this.reduceMotion = false,
  });

  final SchoolTestDefinition test;
  final VoidCallback onStart;
  final VoidCallback onBack;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final style = schoolSubjectStyle(test.subject);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
          child: Row(children: [
            IqRoundButton(
              key: const ValueKey('school-test-back'),
              icon: Icons.arrow_back_rounded,
              label: 'Zurück',
              onPressed: onBack,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                '${test.subject.label} · ${test.grade}. Klasse',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: iqText(15, color: const Color(0xFFDCE8F8), shadows: iqScrim),
              ),
            ),
          ]),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(test.kind,
                                  style: iqText(15,
                                      color: style.color, shadows: iqScrim)),
                              Text(
                                test.title,
                                style: iqText(32,
                                    weight: FontWeight.w900,
                                    height: 1.1,
                                    shadows: iqScrim),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                test.description,
                                style: iqText(17,
                                    weight: FontWeight.w700,
                                    height: 1.3,
                                    shadows: iqScrim),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ExcludeSemantics(
                          child: LumoCharacter(
                            pose: LumoDesignFoxPose.teacherStick,
                            size: 104,
                            reduceMotion: reduceMotion,
                            idleHops: false,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    IqPanel(
                      accent: style.color,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _Rule(
                              icon: Icons.format_list_numbered_rounded,
                              text: 'Du löst eine Aufgabe nach der anderen.'),
                          _Rule(
                              icon: Icons.description_outlined,
                              text: '${test.total} Aufgaben, etwa ${test.minutes} Minuten.'),
                          const _Rule(
                              icon: Icons.self_improvement_rounded,
                              text: 'Du arbeitest allein, wie in der Schule. '
                                  'Lumo hilft diesmal nicht.'),
                          const _Rule(
                              icon: Icons.favorite_rounded,
                              text: 'Nimm dir Zeit. Am Ende sagt dir Lumo, '
                                  'was schon gut klappt.',
                              last: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    IqPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Das kommt dran',
                              style: iqText(17, weight: FontWeight.w900)),
                          const SizedBox(height: 8),
                          for (final area in test.areas)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(children: [
                                Icon(Icons.circle, size: 9, color: style.color),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(area.title,
                                      style: iqText(16.5, weight: FontWeight.w800)),
                                ),
                                Text(
                                  area.count == 1
                                      ? '1 Aufgabe'
                                      : '${area.count} Aufgaben',
                                  style: iqText(14,
                                      weight: FontWeight.w700,
                                      color: LumoVisualTokens.muted),
                                ),
                              ]),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IqBottomBar(
          child: IqPrimaryButton(
            key: const ValueKey('school-test-start'),
            label: 'Test beginnen',
            icon: Icons.play_arrow_rounded,
            onPressed: onStart,
          ),
        ),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({required this.icon, required this.text, this.last = false});

  final IconData icon;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: last ? 0 : 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: LumoVisualTokens.cyanBright, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text,
                  style: iqText(16.5, weight: FontWeight.w700, height: 1.3)),
            ),
          ],
        ),
      );
}

/// Eine Testaufgabe: Themenbereich, Lesetext, Frage, Antwortkarten, „Weiter“.
///
/// Ruhig wie ein Arbeitsblatt: keine Hilfe, kein Hilfsbild und kein
/// „richtig/falsch“ zwischendurch. Die Auswahl lässt sich bis „Weiter“ ändern.
class SchoolQuestionView extends StatefulWidget {
  const SchoolQuestionView({
    super.key,
    required this.paper,
    required this.index,
    required this.onSubmit,
    required this.onBack,
    this.haptics = true,
  });

  final SchoolTestPaper paper;
  final int index;
  final void Function(String answer, int durationMs) onSubmit;
  final VoidCallback onBack;
  final bool haptics;

  @override
  State<SchoolQuestionView> createState() => _SchoolQuestionViewState();
}

class _SchoolQuestionViewState extends State<SchoolQuestionView> {
  final Stopwatch _clock = Stopwatch()..start();
  String? _choice;
  bool _submitted = false;

  SchoolTestItem get _item => widget.paper.items[widget.index];
  bool get _isLast => widget.index + 1 >= widget.paper.items.length;

  void _pick(String choice) {
    if (_submitted || _choice == choice) return;
    if (widget.haptics) HapticFeedback.selectionClick();
    setState(() => _choice = choice);
  }

  void _submit() {
    final choice = _choice;
    if (choice == null || _submitted) return;
    _submitted = true;
    if (widget.haptics) HapticFeedback.lightImpact();
    widget.onSubmit(choice, _clock.elapsedMilliseconds);
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final passage = item.passage;
    final choices = item.task.choices;
    final style = schoolSubjectStyle(widget.paper.definition.subject);
    // Kurze Antworten (Zahlen, einzelne Wörter) stehen als große Kacheln
    // nebeneinander, Sätze untereinander.
    final short = choices.every((choice) => choice.runes.length <= 12);
    return Column(
      children: [
        SchoolTestHeader(
            paper: widget.paper, index: widget.index, onBack: widget.onBack),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IqChip(
                        label: item.area.title,
                        icon: style.icon,
                        color: style.color,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (passage.isNotEmpty) ...[
                      IqPanel(
                        accent: style.color,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(Icons.auto_stories_rounded,
                                  color: style.color, size: 20),
                              const SizedBox(width: 8),
                              Text('Lies genau',
                                  style: iqText(14, color: style.color)),
                            ]),
                            const SizedBox(height: 8),
                            Text(
                              passage,
                              key: const ValueKey('school-test-passage'),
                              style: iqText(21,
                                  weight: FontWeight.w700, height: 1.45),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    IqPanel(
                      strong: true,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 22),
                      child: Semantics(
                        header: true,
                        child: Text(
                          item.question,
                          key: const ValueKey('school-test-question'),
                          textAlign: passage.isEmpty && item.question.length < 40
                              ? TextAlign.center
                              : TextAlign.start,
                          style: iqText(
                            item.question.length < 24 ? 34 : 23,
                            weight: FontWeight.w900,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (short)
                      LayoutBuilder(builder: (context, box) {
                        const gap = 10.0;
                        final columns = choices.length == 3 && box.maxWidth >= 420
                            ? 3
                            : 2;
                        final width =
                            (box.maxWidth - gap * (columns - 1)) / columns;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (var i = 0; i < choices.length; i++)
                              SizedBox(
                                width: width,
                                child: _ChoiceCard(
                                  index: i,
                                  text: choices[i],
                                  selected: _choice == choices[i],
                                  tall: true,
                                  onTap: () => _pick(choices[i]),
                                ),
                              ),
                          ],
                        );
                      })
                    else
                      for (var i = 0; i < choices.length; i++)
                        Padding(
                          padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                          child: _ChoiceCard(
                            index: i,
                            text: choices[i],
                            selected: _choice == choices[i],
                            tall: false,
                            onTap: () => _pick(choices[i]),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IqBottomBar(
          child: IqPrimaryButton(
            key: const ValueKey('school-test-next'),
            label: _choice == null
                ? 'Wähle eine Antwort'
                : _isLast
                    ? 'Test abgeben'
                    : 'Weiter',
            icon: _isLast ? Icons.check_rounded : Icons.arrow_forward_rounded,
            onPressed: _choice == null ? null : _submit,
          ),
        ),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.index,
    required this.text,
    required this.selected,
    required this.tall,
    required this.onTap,
  });

  final int index;
  final String text;
  final bool selected;
  final bool tall;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final letter = String.fromCharCode(65 + index);
    final reduced = LumoMotion.reduced(context);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Antwort $letter: $text',
      excludeSemantics: true,
      onTap: onTap,
      child: LumoPressable(
        radius: 20,
        glowColor: _amber,
        child: GestureDetector(
          key: ValueKey('school-test-choice-$index'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: reduced ? Duration.zero : const Duration(milliseconds: 180),
            constraints: BoxConstraints(minHeight: tall ? 76 : 60),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: selected ? const Color(0xF21C4C8F) : const Color(0xE60B2B58),
              border: Border.all(
                color: selected ? _amber : const Color(0x66A9D8FF),
                width: selected ? 3 : 1.2,
              ),
              boxShadow: selected ? iqGlow(_amber, alpha: .45) : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? _amber : const Color(0x33FFFFFF),
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded,
                          color: LumoVisualTokens.night, size: 22)
                      : Text(letter,
                          style: iqText(16, weight: FontWeight.w900)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: iqText(tall ? 24 : 19,
                        weight: FontWeight.w900, height: 1.25),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rückmeldung für das Kind: keine Note, sondern in kurzen Sätzen, was gut
/// war, was noch geübt wird und wie es weitergeht – mit direktem Weg zum
/// passenden Üben.
class SchoolChildResultView extends StatelessWidget {
  const SchoolChildResultView({
    super.key,
    required this.result,
    required this.onDone,
    required this.onPractice,
    this.onReview,
    this.onReadAloud,
    this.onRetrySave,
    this.saveFailed = false,
    this.reduceMotion = false,
  });

  final SchoolTestResult result;
  final VoidCallback onDone;

  /// Öffnet das Üben für Lernbereich und Thema.
  final void Function(String subject, String unit) onPractice;

  /// Öffnet den Rückblick (null: nichts anzuschauen).
  final VoidCallback? onReview;

  /// Liest die Rückmeldung vor (null: Stimme ist ausgeschaltet).
  final ValueChanged<String>? onReadAloud;
  final VoidCallback? onRetrySave;
  final bool saveFailed;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final feedback = SchoolChildFeedback.from(result);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ExcludeSemantics(
                          child: LumoCharacter(
                            pose: result.percent >= 65
                                ? LumoDesignFoxPose.thumbWink
                                : LumoDesignFoxPose.armsOpen,
                            size: 96,
                            reduceMotion: reduceMotion,
                            idleHops: false,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                feedback.headline,
                                key: const ValueKey('school-result-headline'),
                                style: iqText(27,
                                    weight: FontWeight.w900,
                                    height: 1.15,
                                    shadows: iqScrim),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                feedback.summary,
                                key: const ValueKey('school-result-summary'),
                                style: iqText(17,
                                    weight: FontWeight.w700,
                                    height: 1.3,
                                    shadows: iqScrim),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (onReadAloud != null) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          key: const ValueKey('school-result-read'),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: LumoVisualTokens.white,
                            backgroundColor: const Color(0xAA0B2B58),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(99)),
                            textStyle: iqText(16, weight: FontWeight.w900),
                          ),
                          onPressed: () => onReadAloud!(feedback.spoken),
                          icon: const Icon(Icons.volume_up_rounded),
                          label: const Text('Vorlesen'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _FeedbackPanel(
                      key: const ValueKey('school-result-strengths'),
                      title: 'Das konntest du gut',
                      icon: Icons.star_rounded,
                      color: _green,
                      children: [
                        for (final line in feedback.strengths) _Line(line),
                      ],
                    ),
                    if (feedback.practice.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _FeedbackPanel(
                        key: const ValueKey('school-result-practice'),
                        title: 'Das üben wir noch',
                        icon: Icons.fitness_center_rounded,
                        color: _amber,
                        children: [
                          for (final hint in feedback.practice) ...[
                            _Line(hint.sentence),
                            if (hint.subject != null && hint.unit != null)
                              Padding(
                                padding:
                                    const EdgeInsets.only(left: 2, bottom: 8),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: _PracticeButton(
                                    key: ValueKey(
                                        'school-result-practice-${hint.unit}'),
                                    label: 'Üben: ${hint.unitLabel}',
                                    onTap: () =>
                                        onPractice(hint.subject!, hint.unit!),
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    _FeedbackPanel(
                      key: const ValueKey('school-result-next'),
                      title: 'So geht es weiter',
                      icon: Icons.flag_rounded,
                      color: LumoVisualTokens.cyanBright,
                      children: [_Line(feedback.nextStep)],
                    ),
                    if (onReview != null) ...[
                      const SizedBox(height: 12),
                      IqPrimaryButton(
                        key: const ValueKey('school-result-review'),
                        label: 'Aufgaben noch einmal ansehen',
                        icon: Icons.visibility_rounded,
                        outlined: true,
                        height: 52,
                        fontSize: 16,
                        onPressed: onReview,
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (saveFailed)
                      IqPanel(
                        accent: _amber,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Das Ergebnis konnte noch nicht gespeichert '
                              'werden. Deine Rückmeldung stimmt trotzdem.',
                              style: iqText(15, weight: FontWeight.w700, height: 1.3),
                            ),
                            if (onRetrySave != null) ...[
                              const SizedBox(height: 10),
                              IqPrimaryButton(
                                key: const ValueKey('school-result-retry-save'),
                                label: 'Noch einmal speichern',
                                icon: Icons.save_rounded,
                                outlined: true,
                                height: 50,
                                fontSize: 16,
                                onPressed: onRetrySave,
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      Text(
                        'Deine Eltern sehen das Ergebnis im Elternbereich.',
                        textAlign: TextAlign.center,
                        style: iqText(13.5,
                            weight: FontWeight.w700,
                            color: const Color(0xFFDCE8F8),
                            shadows: iqScrim),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IqBottomBar(
          child: IqPrimaryButton(
            key: const ValueKey('school-result-done'),
            label: 'Fertig',
            icon: Icons.check_rounded,
            onPressed: onDone,
          ),
        ),
      ],
    );
  }
}

class _FeedbackPanel extends StatelessWidget {
  const _FeedbackPanel({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.children,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IqPanel(
        accent: color,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title,
                      style: iqText(20, weight: FontWeight.w900, color: color)),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      );
}

class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: iqText(17.5, weight: FontWeight.w700, height: 1.35)),
      );
}

class _PracticeButton extends StatelessWidget {
  const _PracticeButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          backgroundColor: _amber,
          foregroundColor: LumoVisualTokens.night,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
          textStyle: iqText(16, weight: FontWeight.w900),
        ),
        onPressed: onTap,
        icon: const Icon(Icons.play_arrow_rounded),
        label: Text(label, overflow: TextOverflow.ellipsis),
      );
}

/// Rückblick: jede Aufgabe mit der eigenen und der richtigen Antwort.
/// Erst nach dem Test – so lernt das Kind aus den Fehlern, ohne Note.
class SchoolReviewView extends StatelessWidget {
  const SchoolReviewView({super.key, required this.result, required this.onBack});

  final SchoolTestResult result;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    // Erst die Aufgaben, die noch nicht geklappt haben.
    final items = [
      ...result.items.where((item) => !item.correct),
      ...result.items.where((item) => item.correct),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
          child: Row(children: [
            IqRoundButton(
              key: const ValueKey('school-review-back'),
              icon: Icons.arrow_back_rounded,
              label: 'Zurück',
              onPressed: onBack,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text('Noch einmal ansehen',
                  style: iqText(20, weight: FontWeight.w900, shadows: iqScrim)),
            ),
          ]),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: IqPanel(
                    accent: item.correct ? _green : _amber,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Icon(
                            item.correct
                                ? Icons.check_circle_rounded
                                : Icons.lightbulb_rounded,
                            color: item.correct ? _green : _amber,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.correct
                                  ? 'Richtig gelöst'
                                  : 'Schau noch einmal: ${Curriculum.prettifyUnit(item.unit)}',
                              style: iqText(14,
                                  color: item.correct ? _green : _amber),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Text(item.prompt,
                            style: iqText(17, weight: FontWeight.w800, height: 1.3)),
                        const SizedBox(height: 8),
                        if (!item.correct)
                          Text('Deine Antwort: ${item.given}',
                              style: iqText(15.5,
                                  weight: FontWeight.w700,
                                  color: LumoVisualTokens.muted)),
                        Text('Richtig ist: ${item.expected}',
                            style: iqText(16.5, weight: FontWeight.w900)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
