// Schreibt die Server-Kopie des geprüften Tafel-Medienkatalogs.
// dart run tool/lumo_board/export_media_catalog.dart
import 'dart:convert';
import 'dart:io';

import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_media_catalog.dart';

void main() {
  final json = const JsonEncoder.withIndent('  ')
      .convert(LumoBoardMediaCatalog.core.toJson());
  File('assets/lumo_board/media_catalog.json').writeAsStringSync('$json\n');
  stdout.writeln('assets/lumo_board/media_catalog.json geschrieben');
}
