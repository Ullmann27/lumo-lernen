import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import 'lumo_news_issue.dart';
import 'lumo_news_local_archive.dart';

const _newsRoot = 'assets/lumo_news/';

class LumoNewsScreen extends StatefulWidget {
  const LumoNewsScreen({super.key, this.loadCatalog, this.archiveDirectory});
  final Future<String> Function()? loadCatalog;
  final Future<Directory?> Function()? archiveDirectory;

  @override
  State<LumoNewsScreen> createState() => _LumoNewsScreenState();
}

class _LumoNewsScreenState extends State<LumoNewsScreen> {
  Future<List<LumoNewsIssue>>? _issues;
  AssetBundle? _bundle;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bundle = DefaultAssetBundle.of(context);
    if (_bundle != bundle || _issues == null) {
      _bundle = bundle;
      _load();
    }
  }

  void _load() {
    final directory = widget.archiveDirectory ?? lumoNewsPrivateArchiveDirectory;
    final bundled = (widget.loadCatalog?.call() ??
            _bundle!.loadString('${_newsRoot}catalog.json'))
        .then(LumoNewsIssue.parse);
    _issues = bundled;
    // Never hold up the built-in archive while the optional local disk is
    // being read or validated. Ignore results from a superseded load.
    unawaited(bundled.then<void>((issues) async {
      final merged = await loadLumoNewsArchive(issues, directory: directory);
      if (mounted && identical(_issues, bundled) && !identical(merged, issues)) {
        setState(() {
          _issues = Future.value(merged);
        });
      }
    }, onError: (Object _, StackTrace __) {
      // The FutureBuilder handles asset catalog failures.
    }));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xff081d4b),
        appBar: AppBar(
          title: const Text('LUMO News'),
          foregroundColor: Colors.white,
          backgroundColor: const Color(0xff102f71),
        ),
        body: FutureBuilder<List<LumoNewsIssue>>(
          future: _issues,
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(
                child: FilledButton(
                  onPressed: () => setState(_load),
                  child: const Text('Archiv erneut öffnen'),
                ),
              );
            }
            final issues = snap.data;
            if (issues == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    Text(
                      'Forscherclub',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tiere, Weltall und Neues aus der Forschung. Jede Ausgabe bleibt im Archiv.',
                      style: TextStyle(color: Color(0xffc7e9ff)),
                    ),
                    const SizedBox(height: 16),
                    if (issues.isEmpty)
                      const Text(
                        'Hier kommen die ersten Hefte.',
                        style: TextStyle(color: Colors.white),
                      ),
                    for (var i = 0; i < issues.length; i++) ...[
                      if (i == 0 || i == 1)
                        Padding(
                          padding: const EdgeInsets.only(top: 6, bottom: 8),
                          child: Text(
                            i == 0 ? 'Neueste Ausgabe' : 'Archiv',
                            style: const TextStyle(
                              color: Color(0xff7be5ff),
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                        ),
                      _IssueTile(issue: issues[i]),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      );
}

ImageProvider _pageImage(LumoNewsIssue issue, int page) {
  final paths = issue.localPagePaths;
  return paths == null
      ? AssetImage(issue.pageAsset(page))
      : FileImage(File(paths[page]));
}

class _IssueTile extends StatelessWidget {
  const _IssueTile({required this.issue});
  final LumoNewsIssue issue;

  @override
  Widget build(BuildContext context) => Card(
        color: const Color(0xff123773),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('lumo-news-issue-${issue.number}'),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
                builder: (_) => LumoNewsReader(issue: issue)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Image(
                    image: _pageImage(issue, 0),
                    width: 68,
                    height: 96,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, __, ___) => const SizedBox(
                      width: 68,
                      height: 96,
                      child:
                          Icon(Icons.auto_stories_rounded, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        issue.label,
                        style: const TextStyle(
                          color: Color(0xff7be5ff),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        issue.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${issue.dateLabel} · ${issue.pages.length} Seiten',
                        style: const TextStyle(color: Color(0xffc7e9ff)),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white),
              ],
            ),
          ),
        ),
      );
}

class LumoNewsReader extends StatefulWidget {
  const LumoNewsReader({super.key, required this.issue});
  final LumoNewsIssue issue;
  @override
  State<LumoNewsReader> createState() => _LumoNewsReaderState();
}

class _LumoNewsReaderState extends State<LumoNewsReader> {
  final _pages = PageController();
  var _current = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _jump(int page) {
    if (_pages.hasClients) _pages.jumpToPage(page);
  }

  @override
  Widget build(BuildContext context) {
    final issue = widget.issue;
    return Scaffold(
      backgroundColor: const Color(0xff081d4b),
      appBar: AppBar(
        title: Text('LUMO News · ${issue.label}'),
        foregroundColor: Colors.white,
        backgroundColor: const Color(0xff102f71),
        actions: [
          IconButton(
            tooltip: 'Seite vergrößern',
            icon: const Icon(Icons.zoom_in_rounded),
            onPressed: () {
              final page = _current;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    backgroundColor: const Color(0xff081d4b),
                    appBar: AppBar(
                      title: Text('Seite ${page + 1}'),
                      foregroundColor: Colors.white,
                      backgroundColor: const Color(0xff102f71),
                    ),
                    body: Center(
                      child: InteractiveViewer(
                        minScale: 1,
                        maxScale: 4,
                        child: Image(
                          image: _pageImage(issue, page),
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              issue.pages[page],
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Lesetext der Seite',
            icon: const Icon(Icons.text_snippet_outlined),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => AlertDialog(
                title: Text('Seite ${_current + 1} · Lesetext'),
                content: SingleChildScrollView(
                  child: SelectableText(issue.pages[_current]),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: issue.pages.length,
                onPageChanged: (page) => setState(() => _current = page),
                itemBuilder: (_, page) => LayoutBuilder(
                  builder: (context, box) {
                    final px = ((box.maxHeight *
                                .706 *
                                MediaQuery.devicePixelRatioOf(context))
                            .round()
                            .clamp(360, 1050))
                        .toInt();
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Image(
                          image: ResizeImage.resizeIfNeeded(
                              px, null, _pageImage(issue, page)),
                          fit: BoxFit.contain,
                          semanticLabel:
                              'Magazinseite ${page + 1}. Lesetext über die obere Schaltfläche öffnen.',
                          errorBuilder: (_, __, ___) => SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              issue.pages[page],
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: 'Vorige Seite',
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: Colors.white,
                    disabledColor: Colors.white38,
                    onPressed: _current == 0 ? null : () => _jump(_current - 1),
                  ),
                  Flexible(
                    child: Text(
                      'Seite ${_current + 1} von ${issue.pages.length}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Nächste Seite',
                    icon: const Icon(Icons.arrow_forward_rounded),
                    color: Colors.white,
                    disabledColor: Colors.white38,
                    onPressed: _current + 1 >= issue.pages.length
                        ? null
                        : () => _jump(_current + 1),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
