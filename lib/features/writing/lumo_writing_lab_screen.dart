import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_design_system.dart';
import '../../widgets/lumo/lumo.dart';
import '../learning_modules/wort_diktat/wort_diktat_screen.dart';
import 'lumo_writing_coach_screen.dart';
import 'writing_feature_flags.dart';
import 'writing_lab_tasks.dart';

const _titleStyle = TextStyle(
    fontFamily: 'Nunito', fontWeight: FontWeight.w900, color: Colors.white);
const _copyStyle = TextStyle(color: Color(0xFFDCEFFF), height: 1.4);
const _blue = Color(0xFF123463);
const _panel = Color(0xFF102B52);

typedef _LabCardData = ({
  String title,
  String detail,
  String badge,
  IconData icon,
  Color accent,
});

const _topics = <WritingLabTopic, _LabCardData>{
  WritingLabTopic.capitalization: (
    title: 'Groß oder klein?',
    detail: 'Wörter im Satz prüfen und Regeln entdecken.',
    badge: 'RECHTSCHREIBUNG',
    icon: Icons.text_fields_rounded,
    accent: Color(0xFF77DEFF),
  ),
  WritingLabTopic.commas: (
    title: 'Beistriche setzen',
    detail: 'Tippe die Stellen an, an denen ein Beistrich fehlt.',
    badge: 'SATZZEICHEN',
    icon: Icons.format_quote_rounded,
    accent: Color(0xFFFFC670),
  ),
  WritingLabTopic.grammar: (
    title: 'Satz-Detektiv',
    detail: 'Spüre Tunwörter, Eigenschaftswörter und Satzteile auf.',
    badge: 'GRAMMATIK',
    icon: Icons.search_rounded,
    accent: Color(0xFF9FE8C5),
  ),
};

class LumoWritingLabScreen extends StatelessWidget {
  const LumoWritingLabScreen({super.key, required this.appState});
  final LumoAppState appState;

  @override
  Widget build(BuildContext context) => _LabShell(
        title: 'Schreiblabor',
        children: [
          _LabPanel(
            accent: LumoVisualTokens.cyan,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipOval(
                  child: Image.asset(LumoDesignFoxPose.avatar.assetPath,
                      width: 58,
                      height: 58,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true)),
              const SizedBox(width: 14),
              const Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('LUMO SPRACHWERKSTATT',
                        style: TextStyle(
                            color: Color(0xFF8DE5FF),
                            fontSize: 11,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w900)),
                    SizedBox(height: 5),
                    Text('Buchstaben formen.\nSätze knacken.',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            height: 1.08,
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w900)),
                    SizedBox(height: 9),
                    Text(
                        'Such dir eine Mission aus. Lumo zeigt dir den nächsten Schritt.',
                        style: _copyStyle),
                  ])),
            ]),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(builder: (context, box) {
            final cards = <(_LabCardData, VoidCallback)>[
              (
                (
                  title: 'Buchstaben schreiben',
                  detail: 'Vormachen, nachspuren und selbst schreiben.',
                  badge: 'FREIHANDSTUDIO',
                  icon: Icons.draw_rounded,
                  accent: const Color(0xFF8DE5FF),
                ),
                () => _open(context, LumoWritingCoachScreen(appState: appState))
              ),
              for (final topic in _topics.entries)
                (
                  topic.value,
                  () => _open(context, _LabExercise(topic: topic.key))
                ),
              if (WritingFeatureFlags.enableWordMode)
                (
                  (
                    title: 'Wortdiktat',
                    detail: 'Hör genau hin und schreibe Wort für Wort.',
                    badge: 'HÖREN UND SCHREIBEN',
                    icon: Icons.headphones_rounded,
                    accent: const Color(0xFFB7B6FF),
                  ),
                  () => _open(context, WortDiktatScreen(appState: appState))
                ),
            ];
            final two = box.maxWidth >= 600 &&
                MediaQuery.textScalerOf(context).scale(1) <= 1.3;
            final width = two ? (box.maxWidth - 12) / 2 : box.maxWidth;
            return Wrap(runSpacing: 12, spacing: 12, children: [
              for (final (data, open) in cards)
                SizedBox(
                    width: width, child: _LabMission(data: data, onTap: open)),
            ]);
          }),
        ],
      );

  static void _open(BuildContext context, Widget page) {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
  }
}

class _LabExercise extends StatefulWidget {
  const _LabExercise({required this.topic});
  final WritingLabTopic topic;
  @override
  State<_LabExercise> createState() => _LabExerciseState();
}

class _LabExerciseState extends State<_LabExercise> {
  final Set<int> _selected = {};
  bool? _test;
  bool _checked = false;
  bool _hint = false;
  bool _noComma = false;
  bool _didMiss = false;
  bool _complete = false;
  int _index = 0;
  int _firstTry = 0;
  List<WritingLabTask> get _cards => writingLabTasks[widget.topic]!;
  WritingLabTask get _card => _cards[_index];
  bool get _right => _card.matches(_selected);

  void _start(bool test) => setState(() {
        _test = test;
        _index = 0;
        _firstTry = 0;
        _complete = false;
        _resetCard();
      });

  void _resetCard() {
    _selected.clear();
    _checked = _hint = _noComma = _didMiss = false;
  }

  void _select(int i) {
    if (_checked && (_test == true || _right)) return;
    setState(() {
      _checked = false;
      _noComma = false;
      if (_card.isComma) {
        if (!_selected.add(i)) _selected.remove(i);
        _noComma = _selected.isEmpty;
      } else {
        _selected
          ..clear()
          ..add(i);
      }
    });
  }

  void _check() {
    if (_checked || (_selected.isEmpty && !_noComma)) return;
    setState(() {
      _checked = true;
      if (_right && !_didMiss && !_hint) _firstTry++;
      if (!_right) _didMiss = true;
    });
  }

  void _advance() {
    if (!_checked || !(_test == true || _right)) return;
    setState(() {
      if (_index == _cards.length - 1) {
        _complete = true;
      } else {
        _index++;
        _resetCard();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final mission = _topics[widget.topic]!;
    return _LabShell(title: mission.title, children: [
      if (_test == null)
        _LabPanel(
            accent: mission.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Heading(mission.detail),
                const SizedBox(height: 8),
                const Text(
                    'Beim Üben hilft Lumo. Im Test zählt dein erster Versuch.',
                    style: _copyStyle),
                const SizedBox(height: 14),
                Wrap(spacing: 10, runSpacing: 8, children: [
                  FilledButton.icon(
                      onPressed: () => _start(false),
                      icon: const Icon(Icons.lightbulb_outline),
                      label: const Text('Üben')),
                  OutlinedButton.icon(
                      onPressed: () => _start(true),
                      icon: const Icon(Icons.flag_rounded),
                      label: const Text('Test')),
                ]),
              ],
            ))
      else if (_complete)
        _LabPanel(
            accent: mission.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Heading('Mission geschafft!'),
                const SizedBox(height: 8),
                Text(
                    '$_firstTry von ${_cards.length} beim ersten Versuch ohne Denkfrage.',
                    style: _copyStyle),
                const SizedBox(height: 12),
                FilledButton(
                    onPressed: () => setState(() => _test = null),
                    child: const Text('Modus wählen')),
              ],
            ))
      else ...[
        Text(
            '${_test == true ? 'TEST' : 'ÜBUNG'} · ${_index + 1} / ${_cards.length}',
            style: _titleStyle.copyWith(
                color: mission.accent, letterSpacing: 1.5)),
        const SizedBox(height: 8),
        ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: (_index + 1) / _cards.length,
              minHeight: 6,
              color: mission.accent,
              backgroundColor: _blue,
            )),
        const SizedBox(height: 16),
        _LabPanel(
            accent: mission.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_card.isComma) ...[
                  const _Heading('Wo gehört ein Beistrich hin?'),
                  const SizedBox(height: 12),
                  for (var i = 0; i < _card.joins.length; i++)
                    Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text(_card.joins[i],
                                  style: _titleStyle.copyWith(fontSize: 21))),
                          if (i < _card.joins.length - 1)
                            Semantics(
                              label:
                                  'Beistrich nach ${_card.joins[i].split(' ').last}',
                              button: true,
                              selected: _selected.contains(i),
                              enabled: !(_checked && (_right || _test == true)),
                              excludeSemantics: true,
                              onTap: _checked && (_right || _test == true)
                                  ? null
                                  : () => _select(i),
                              child: OutlinedButton(
                                onPressed: _checked && (_right || _test == true)
                                    ? null
                                    : () => _select(i),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  backgroundColor:
                                      _selected.contains(i) ? _blue : null,
                                  disabledBackgroundColor:
                                      _selected.contains(i) ? _blue : null,
                                ),
                                child: Text(
                                  _selected.contains(i) ? ',' : '+',
                                  style: _titleStyle.copyWith(
                                    fontSize: _selected.contains(i) ? 29 : 20,
                                    height: 1.05,
                                    color: _selected.contains(i)
                                        ? mission.accent
                                        : const Color(0xFFDCEFFF),
                                  ),
                                ),
                              ),
                            ),
                        ]),
                  const SizedBox(height: 6),
                  FilterChip(
                      label: const Text('Kein Beistrich'),
                      selected: _noComma,
                      onSelected: _checked && (_right || _test == true)
                          ? null
                          : (value) => setState(() {
                                _noComma = value;
                                _selected.clear();
                                _checked = false;
                              })),
                ] else ...[
                  _Heading(_card.sentence),
                  const SizedBox(height: 14),
                  Wrap(spacing: 10, runSpacing: 6, children: [
                    for (var i = 0; i < _card.options.length; i++)
                      ChoiceChip(
                          label: Text(_card.options[i]),
                          selected: _selected.contains(i),
                          onSelected: _checked && (_right || _test == true)
                              ? null
                              : (_) => _select(i)),
                  ]),
                ],
              ],
            )),
        const SizedBox(height: 12),
        if (_hint || _checked)
          Semantics(
              liveRegion: true,
              child: _LabPanel(
                accent: _checked && _right
                    ? const Color(0xFF9FE8C5)
                    : mission.accent,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Heading(_checked
                          ? (_right ? 'Genau!' : 'Schauen wir genauer hin.')
                          : 'Lumos Denkfrage'),
                      const SizedBox(height: 6),
                      Text(_checked ? _card.feedback(_selected) : _card.hint,
                          style: _copyStyle),
                    ]),
              )),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (_checked && (_right || _test == true))
            FilledButton.icon(
                onPressed: _advance,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Weiter'))
          else ...[
            FilledButton.icon(
                onPressed: !_checked && (_selected.isNotEmpty || _noComma)
                    ? _check
                    : null,
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Prüfen')),
            if (_test == false && !_hint && !_checked)
              OutlinedButton.icon(
                  onPressed: () => setState(() => _hint = true),
                  icon: const Icon(Icons.lightbulb_outline),
                  label: const Text('Denkhilfe')),
          ],
        ]),
      ],
    ]);
  }
}

class _LabShell extends StatelessWidget {
  const _LabShell({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF8DE5FF),
            onPrimary: Color(0xFF07223C),
            surface: _panel,
            onSurface: Colors.white,
            outline: Color(0xFF90B2D3),
          ),
        ),
        child: Scaffold(
          backgroundColor: LumoVisualTokens.night,
          appBar: AppBar(
            backgroundColor: _panel,
            foregroundColor: Colors.white,
            title: Text(title, style: _titleStyle),
          ),
          body: LumoSceneBackground(
            scene: LumoScene.learning,
            dimmed: true,
            child: SafeArea(
                child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
              children: [
                Center(
                    child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children),
                ))
              ],
            )),
          ),
        ),
      );
}

class _LabPanel extends StatelessWidget {
  const _LabPanel({required this.accent, required this.child});
  final Color accent;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_blue, _panel]),
          border: Border.all(color: accent.withAlpha(130)),
          borderRadius: BorderRadius.circular(22),
        ),
        child: child,
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: _titleStyle.copyWith(fontSize: 20, height: 1.23));
}

class _LabMission extends StatelessWidget {
  const _LabMission({required this.data, required this.onTap});
  final _LabCardData data;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: _LabPanel(
              accent: data.accent,
              child: Row(
                children: [
                  Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: data.accent.withAlpha(26),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: data.accent.withAlpha(120)),
                      ),
                      child: Icon(data.icon, color: data.accent, size: 25)),
                  const SizedBox(width: 13),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(data.badge,
                            style: _titleStyle.copyWith(
                                color: data.accent,
                                fontSize: 10,
                                letterSpacing: 1.1)),
                        const SizedBox(height: 3),
                        Text(data.title,
                            style: _titleStyle.copyWith(fontSize: 18)),
                        const SizedBox(height: 3),
                        Text(data.detail, style: _copyStyle),
                      ])),
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right_rounded, color: data.accent),
                ],
              )),
        ),
      ));
}
