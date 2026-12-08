// ════════════════════════════════════════════════════════════════════════
// LUMO JOURNAL — Magisches Tagebuch fuer eigene Geschichten
// ════════════════════════════════════════════════════════════════════════
// 2026-06-06 Iter 37: Heinz' Innovations-Plan Schritt 5 von 5. Tochter
// schreibt frei eigene Geschichten oder Tagebuch-Eintraege. Lumo liest
// (analysiert lokal: Wort-Anzahl, ausgewaehlte gute Woerter) und lobt
// ehrlich + motivierend. Persistenz lokal (SharedPreferences, max 50
// Eintraege).
//
// Pedagogik: freies Schreiben fuer K2-K4 fest verankert im AT-Lehrplan.
// Sicher: keine Cloud, keine Veroeffentlichung.
// ════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../app/app_theme.dart';
import '../../widgets/design/lumo_design_system.dart';
import 'journal_repository.dart';

class LumoJournalScreen extends StatefulWidget {
  const LumoJournalScreen({super.key, required this.appState});
  final LumoAppState appState;

  @override
  State<LumoJournalScreen> createState() => _LumoJournalScreenState();
}

class _LumoJournalScreenState extends State<LumoJournalScreen> {
  late final LumoAppState _app;
  late final int _generation;
  LearningProfileLease? _owner;
  JournalRepository? _repo;
  List<JournalEntry> _entries = const [];
  bool _writing = false;
  bool _loading = true;
  bool _saving = false;
  bool _profileChanged = false;
  String? _error;

  bool get _sameProfile => mounted &&
      !_profileChanged &&
      identical(_app, widget.appState) &&
      _app.profileGeneration == _generation &&
      !_app.resetting;

  bool get _current {
    final owner = _owner;
    return _sameProfile && owner != null &&
        _app.canUseLearningLease(owner) &&
        _app.school.cachedActiveStudentId ==
            (owner.logStudentId == 'self' ? null : owner.studentId);
  }

  @override
  void initState() {
    super.initState();
    _app = widget.appState;
    _generation = _app.profileGeneration;
    _app.addListener(_checkProfile);
    _open(_app.captureLearningProfile());
  }

  @override
  void didUpdateWidget(covariant LumoJournalScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _checkProfile();
  }

  @override
  void dispose() {
    _app.removeListener(_checkProfile);
    super.dispose();
  }

  void _checkProfile() {
    if (!mounted || _profileChanged) return;
    if (!_sameProfile || (_owner != null && !_current)) {
      setState(() {
        _profileChanged = true;
        _entries = const [];
        _owner = null;
        _repo = null;
        _writing = false;
        _loading = false;
        _saving = false;
      });
    }
  }

  Future<void> _open(Future<LearningProfileLease> captured) async {
    try {
      final owner = await captured;
      if (!_sameProfile) return;
      _owner = owner;
      if (!_current) {
        _checkProfile();
        return;
      }
      _repo = JournalRepository(
          schoolOwnerId: owner.logStudentId == 'self' ? null : owner.studentId);
      await _reload();
    } catch (_) {
      if (!_sameProfile) return;
      setState(() {
        _loading = false;
        _error = 'Dein Journal konnte nicht sicher geöffnet werden. '
            'Bitte öffne es erneut.';
      });
    }
  }

  Future<void> _reload() async {
    final owner = _owner;
    final repo = _repo;
    if (!_current || owner == null || repo == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await _app.runJournalStorage(
          owner, () => repo.load(isCurrent: () => _current));
      if (!_current) return;
      setState(() {
        _entries = entries;
        _loading = false;
      });
    } catch (_) {
      if (!_current) return;
      setState(() {
        _entries = const [];
        _loading = false;
        _error = 'Dein Journal konnte nicht sicher gelesen werden. '
            'Deine gespeicherten Texte bleiben erhalten.';
      });
    }
  }

  Future<void> _saveEntry(String title, String text) async {
    final owner = _owner;
    final repo = _repo;
    if (!_current || _saving || owner == null || repo == null) return;
    setState(() => _saving = true);
    try {
      await _app.runJournalStorage(owner, () => repo.add(
          title: title, text: text,
          isCurrent: () => _current && !_app.backupBusy));
      if (!_current) return;
      HapticFeedback.mediumImpact();
      setState(() => _writing = false);
      await _reload();
    } catch (_) {
      if (!_current || !mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Dein Text konnte nicht gespeichert werden. '
            'Bitte versuche es erneut.'),
      ));
    } finally {
      if (_current) setState(() => _saving = false);
    }
  }

  Widget _notice(String message) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 18)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Mein Lumo-Journal',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w900,
            fontSize: 20,
            color: Colors.white,
          ),
        ),
        actions: [
          if (_current && !_loading && _error == null && !_writing)
            IconButton(
              icon: const Icon(Icons.add_rounded, size: 28),
              onPressed: () => setState(() => _writing = true),
            ),
        ],
      ),
      body: LumoSceneBackground(
        scene: LumoScene.library,
        dimmed: true,
        child: SafeArea(
          child: !_sameProfile || (_owner != null && !_current)
              ? _notice('Das Kinderprofil hat gewechselt. '
                  'Bitte öffne das Journal erneut.')
              : _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white))
                  : _error != null
                      ? _notice(_error!)
                      : _writing
                          ? _Editor(
                              saving: _saving,
                              onSave: _saveEntry,
                              onCancel: () => setState(() => _writing = false),
                            )
                          : _EntriesList(
                              entries: _entries,
                              onNew: () => setState(() => _writing = true),
                            ),
        ),
      ),
    );
  }
}

// ── EDITOR ────────────────────────────────────────────────────────────

class _Editor extends StatefulWidget {
  const _Editor({required this.onSave, required this.onCancel,
      required this.saving});
  final bool saving;
  final void Function(String title, String text) onSave;
  final VoidCallback onCancel;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final _titleCtrl = TextEditingController();
  final _textCtrl = TextEditingController();
  bool _showPraise = false;
  _PraiseResult? _praise;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  void _evaluate() {
    setState(() {
      _praise = _LumoCritic.evaluate(_textCtrl.text);
      _showPraise = true;
    });
    HapticFeedback.mediumImpact();
  }

  /// Readable daylight paper, independent of the app's dark-night tokens.
  Widget _writingPaper() {
    return Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF7FAFF),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF74C7ED), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _titleCtrl,
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF102943),
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Titel deiner Geschichte ...',
                    hintStyle: TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF697F96),
                    ),
                    border: InputBorder.none,
                  ),
                ),
                const Divider(color: Color(0xFFE5E7EB)),
                TextField(
                  controller: _textCtrl,
                  maxLines: 12,
                  minLines: 8,
                  textInputAction: TextInputAction.newline,
                  keyboardType: TextInputType.multiline,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF27415F),
                    height: 1.5,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Schreib hier deine Geschichte oder '
                        'dein Tagebuch...\n\nEs war einmal...',
                    hintStyle: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF697F96),
                      height: 1.4,
                    ),
                    border: InputBorder.none,
                  ),
                  onChanged: (_) =>
                      setState(() => _showPraise = false),
                ),
              ],
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1024),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              // A Fold/tablet receives a reading desk with a proper
              // editorial sidebar. A phone keeps the familiar vertical flow.
              final isWide = constraints.maxWidth >= 720;
              return Flex(
                direction: isWide ? Axis.horizontal : Axis.vertical,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: isWide ? 230 : constraints.maxWidth,
                    child: _EditorHeader(),
                  ),
                  SizedBox(width: isWide ? 16 : 0, height: isWide ? 0 : 12),
                  if (isWide)
                    Expanded(child: _writingPaper())
                  else
                    SizedBox(
                      width: constraints.maxWidth,
                      child: _writingPaper(),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          if (_showPraise && _praise != null) ...[
            _PraiseCard(praise: _praise!),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: widget.saving ? null : widget.onCancel,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 13),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.4)),
                    ),
                    child: const Text(
                      'Abbrechen',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: _textCtrl.text.trim().isEmpty ? null : _evaluate,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 13),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _textCtrl.text.trim().isEmpty
                            ? const [
                                Color(0xFF9CA3AF),
                                Color(0xFF6B7280)
                              ]
                            : const [
                                Color(0xFF6366F1),
                                Color(0xFFA855F7)
                              ],
                      ),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.auto_awesome_rounded,
                            color: Colors.white, size: 16),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Lumo liest',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_praise?.canSave ?? false) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: widget.saving ? null : () => widget.onSave(
                  _titleCtrl.text, _textCtrl.text),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEA580C), Color(0xFFFB923C)],
                  ),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [
                    BoxShadow(
                      color:
                          const Color(0xFFEA580C).withOpacity(0.4),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.save_rounded,
                        color: Colors.white, size: 18),
                    SizedBox(width: 7),
                    Text(
                      'In Lumo-Journal speichern',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
          ),
        ),
      ),
    );
  }
}

class _EditorHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFA855F7), Color(0xFFEC4899)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/companion/lumo_think.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Center(
                  child: Text('🦊', style: TextStyle(fontSize: 26)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '✨ Schreib, was du möchtest',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Eine Geschichte, ein Tagebuch-Eintrag, oder was '
                  'dir heute eingefallen ist.',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFFCE7F3),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PraiseCard extends StatelessWidget {
  const _PraiseCard({required this.praise});
  final _PraiseResult praise;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCD34D), width: 1.4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                  color: const Color(0xFFFB923C), width: 1.6),
            ),
            child: ClipOval(
              child: Image.asset(
                praise.cheer
                    ? 'assets/companion/lumo_cheer.png'
                    : 'assets/companion/lumo_idle.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Center(
                  child: Text('🦊', style: TextStyle(fontSize: 26)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  praise.title,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF7C2D12),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  praise.message,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF92400E),
                    height: 1.35,
                  ),
                ),
                if (praise.tips.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final t in praise.tips) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFEA580C))),
                        Expanded(
                          child: Text(
                            t,
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF7C2D12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── ENTRIES LIST ──────────────────────────────────────────────────────

class _EntriesList extends StatelessWidget {
  const _EntriesList({required this.entries, required this.onNew});
  final List<JournalEntry> entries;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SizedBox(width: double.infinity, child: _Empty(onNew: onNew)),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: entries.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _ListHeader(count: entries.length, onNew: onNew),
          );
        }
        final e = entries[i - 1];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _EntryCard(entry: e),
        );
      },
    );
  }
}

class _ListHeader extends StatelessWidget {
  const _ListHeader({required this.count, required this.onNew});
  final int count;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFA855F7), Color(0xFFEC4899)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/companion/lumo_idle.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Center(
                  child: LumoFoxPose(pose: LumoDesignFoxPose.bookPoint, size: 60),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count Geschichten',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const Text(
                  'Tippe + um eine neue zu schreiben',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFCE7F3),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onNew});
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withOpacity(0.30)),
          ),
          child: Column(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/companion/lumo_think.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Center(
                      child: LumoFoxPose(pose: LumoDesignFoxPose.bookWelcome, size: 80),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Dein Journal ist noch leer',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Schreib deine erste Geschichte oder einen\n'
                'Tagebuch-Eintrag. Lumo wartet schon!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: onNew,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 22, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFEA580C), Color(0xFFFB923C)],
                    ),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit_rounded,
                          color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Jetzt schreiben',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});
  final JournalEntry entry;

  @override
  Widget build(BuildContext context) {
    final relative = _relativeDate(entry.createdAt);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        // 2026-06-06 FIX: Single-side Border + borderRadius rendert nicht.
        border: Border.all(color: const Color(0xFFA855F7), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: LumoColors.ink900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${entry.wordCount} Wörter',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF4338CA),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            entry.text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: LumoColors.ink600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            relative,
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: LumoColors.ink400,
            ),
          ),
        ],
      ),
    );
  }

  String _relativeDate(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Gerade eben';
    if (diff.inHours < 1) return 'vor ${diff.inMinutes} Minuten';
    if (diff.inDays < 1) return 'vor ${diff.inHours} Stunden';
    if (diff.inDays == 1) return 'Gestern';
    if (diff.inDays < 7) return 'vor ${diff.inDays} Tagen';
    return '${dt.day}.${dt.month}.${dt.year}';
  }
}

// ── LUMO-CRITIC: lokaler Lese-Feedback-Generator ──────────────────────

class _PraiseResult {
  const _PraiseResult({
    required this.title,
    required this.message,
    required this.tips,
    required this.canSave,
    required this.cheer,
  });
  final String title;
  final String message;
  final List<String> tips;
  final bool canSave;
  final bool cheer;
}

class _LumoCritic {
  /// Liefert ein freundliches, lehrreiches Feedback. Lokal, ohne Cloud,
  /// damit Privatsphaere geschuetzt ist. Bewertet rein quantitativ
  /// (Wort-Anzahl, Satz-Anzahl, ausgewaehlte gute Woerter), keine
  /// inhaltliche Zensur.
  static _PraiseResult evaluate(String text) {
    final trimmed = text.trim();
    final words = trimmed
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final sentences = trimmed
        .split(RegExp(r'[.!?]+'))
        .where((s) => s.trim().isNotEmpty)
        .toList();
    final wordCount = words.length;
    final sentenceCount = sentences.length;

    if (wordCount < 5) {
      return const _PraiseResult(
        title: 'Schreib noch ein bisschen mehr',
        message:
            'Das ist erst der Anfang. Schreib mindestens 5 Wörter, dann lese ich alles genau durch.',
        tips: [],
        canSave: false,
        cheer: false,
      );
    }

    final goodWords = _countGoodWords(words);
    final hasPunctuation =
        trimmed.contains(RegExp(r'[.!?]'));
    final hasCapital =
        trimmed.split('').any((c) => RegExp(r'[A-ZÄÖÜ]').hasMatch(c));

    final tips = <String>[];
    if (!hasCapital) {
      tips.add(
          'Tipp: Namenwörter (Tisch, Mama, Hund) schreibst du groß.');
    }
    if (!hasPunctuation) {
      tips.add('Tipp: Setze einen Punkt am Ende von jedem Satz.');
    }
    if (sentenceCount < 2 && wordCount > 30) {
      tips.add(
          'Tipp: Teile lange Texte in mehrere Sätze. Das liest sich leichter.');
    }

    String title;
    String message;
    bool cheer;
    if (wordCount >= 100) {
      title = '🌟 Spitzen-Geschichte!';
      message =
          'Wow, $wordCount Wörter! Das war richtig viel zu lesen. Du schreibst schon sehr flüssig!';
      cheer = true;
    } else if (wordCount >= 50) {
      title = '🦊 Schön gemacht!';
      message =
          'Ich habe deine $wordCount Wörter gelesen. Eine richtig schöne Geschichte!';
      cheer = true;
    } else if (wordCount >= 20) {
      title = '✨ Gut!';
      message =
          'Du hast $wordCount Wörter geschrieben. Schreib beim nächsten Mal noch ein paar Sätze dazu – dann wird die Geschichte noch reicher.';
      cheer = false;
    } else {
      title = 'Toller Anfang!';
      message =
          'Du hast $wordCount Wörter geschrieben. Schreib doch weiter: Was passiert als Nächstes?';
      cheer = false;
    }

    if (goodWords >= 3) {
      message = '$message Du verwendest auch tolle Wörter wie '
          'gut beschreibende Adjektive!';
    }

    return _PraiseResult(
      title: title,
      message: message,
      tips: tips,
      canSave: true,
      cheer: cheer,
    );
  }

  /// Liest die Woerter und zaehlt 'reiche' Adjektive/Verben als
  /// positive Signale.
  static int _countGoodWords(List<String> words) {
    const goodList = <String>{
      'wunderbar', 'magisch', 'leuchtend', 'glitzernd', 'goldig',
      'vorsichtig', 'mutig', 'tapfer', 'klug', 'staunend', 'aufgeregt',
      'gluecklich', 'leise', 'schnell', 'plötzlich', 'ploetzlich',
      'leuchten', 'fluestern', 'tanzen', 'staunen', 'huepfen',
      'entdecken', 'erforschen', 'klettern', 'singen', 'lachen',
    };
    var count = 0;
    for (final w in words) {
      final lw = w.toLowerCase().replaceAll(RegExp(r'[^a-zäöüß]'), '');
      if (goodList.contains(lw)) count++;
    }
    return count;
  }
}
