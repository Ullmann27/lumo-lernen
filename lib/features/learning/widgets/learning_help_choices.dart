import 'package:flutter/material.dart';

/// Each page holds related ways to work on the current exercise. The scroll
/// view also lets focus and assistive navigation bring a control into view.
class LearningHelpChoices extends StatefulWidget {
  const LearningHelpChoices({super.key, required this.pages});
  final List<Widget> pages;

  @override
  State<LearningHelpChoices> createState() => _LearningHelpChoicesState();
}

class _LearningHelpChoicesState extends State<LearningHelpChoices> {
  final ScrollController _scroll = ScrollController();
  int _page = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth - 96;
      return Row(children: [
        SizedBox(
            width: 48,
            child: IconButton(
              tooltip: 'Vorheriger Lernweg',
              onPressed:
                  _page == 0 ? null : () => _scroll.jumpTo((_page - 1) * width),
              icon: const Icon(Icons.chevron_left_rounded),
            )),
        Expanded(
            child: NotificationListener<ScrollNotification>(
          onNotification: (event) {
            if (event.depth == 0 && width > 0) {
              final page = (event.metrics.pixels / width)
                  .round()
                  .clamp(0, widget.pages.length - 1);
              if (page != _page) setState(() => _page = page);
            }
            return false;
          },
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            physics: const PageScrollPhysics(),
            child: Row(children: [
              for (final page in widget.pages)
                SizedBox(width: width, child: Center(child: page)),
            ]),
          ),
        )),
        SizedBox(
            width: 48,
            child: IconButton(
              key: const ValueKey('learning-more-help'),
              tooltip: 'Weitere Lernwege',
              onPressed: _page >= widget.pages.length - 1
                  ? null
                  : () => _scroll.jumpTo((_page + 1) * width),
              icon: const Icon(Icons.chevron_right_rounded),
            )),
      ]);
    });
  }
}
