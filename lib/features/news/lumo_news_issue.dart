import 'dart:convert';

const _months = <String>[
  'Jänner',
  'Februar',
  'März',
  'April',
  'Mai',
  'Juni',
  'Juli',
  'August',
  'September',
  'Oktober',
  'November',
  'Dezember',
];

class LumoNewsIssue {
  const LumoNewsIssue(this.number, this.date, this.title, this.pages,
      {this.localPagePaths});
  final int number;
  final DateTime date;
  final String title;
  final List<String> pages;
  final List<String>? localPagePaths;

  String get label => 'Woche ${number.toString().padLeft(2, '0')}';
  String get dateLabel =>
      '${date.day}. ${_months[date.month - 1]} ${date.year}';
  String pageAsset(int zeroBasedPage) =>
      'assets/lumo_news/w${number.toString().padLeft(3, '0')}_p${(zeroBasedPage + 1).toString().padLeft(2, '0')}.jpg';

  static int compare(LumoNewsIssue a, LumoNewsIssue b) {
    final order = b.date.compareTo(a.date);
    return order == 0 ? b.number.compareTo(a.number) : order;
  }

  static List<LumoNewsIssue> parse(String json) {
    final catalog = jsonDecode(json);
    if (catalog is! Map ||
        catalog['schema'] != 1 ||
        catalog['issues'] is! List) {
      throw const FormatException('Unbekannter Ausgabenkatalog.');
    }
    final result = <LumoNewsIssue>[];
    final seen = <int>{};
    for (final item in catalog['issues'] as List) {
      if (item is! Map) throw const FormatException('Ausgabe fehlt.');
      final number = item['number'];
      final rawDate = item['date'];
      final issueTitle = item['title'];
      final pages = item['pages'];
      if (number is! int ||
          number < 1 ||
          number > 999 ||
          !seen.add(number) ||
          rawDate is! String ||
          !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(rawDate) ||
          issueTitle is! String ||
          issueTitle.trim().isEmpty ||
          pages is! List ||
          pages.isEmpty ||
          pages.length > 40 ||
          pages.any((p) => p is! String || p.trim().isEmpty)) {
        throw const FormatException('Ungültige LUMO-News-Ausgabe.');
      }
      final date = DateTime.tryParse(rawDate);
      if (date == null || date.toIso8601String().substring(0, 10) != rawDate) {
        throw const FormatException('Ungültiges Ausgabedatum.');
      }
      result.add(
        LumoNewsIssue(
          number,
          date,
          issueTitle,
          List<String>.unmodifiable(pages.cast<String>()),
        ),
      );
    }
    result.sort(compare);
    return List.unmodifiable(result);
  }
}
