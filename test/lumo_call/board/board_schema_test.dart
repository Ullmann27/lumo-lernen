import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_schema.dart';

Map<String, Object?> env(List<Object?> actions, {int seq = 1, String turn = 't-1'}) =>
    {'schema': 'lumo.board.v1', 'turnId': turn, 'seq': seq, 'actions': actions};

Map<String, Object?> write(String id, [String text = '8 + 7 = ?']) => {
      'type': 'write',
      'id': id,
      'content': {'kind': 'math', 'text': text}
    };

void main() {
  final v = LumoBoardValidator();

  LumoBoardIssueCode? envelopeCode(Object? json, {int? lastSeq, Set<String> seen = const {}, bool ended = false}) {
    final r = v.parse(json, lastSeq: lastSeq, seenTurns: seen, sessionEnded: ended);
    expect(r.envelope, isNull);
    expect(r.status, LumoBoardBatchStatus.rejected);
    return r.issues.single.code;
  }

  LumoBoardIssueCode actionCode(Map<String, Object?> action, {Set<String> known = const {'eq'}}) {
    final r = v.parse(env([write('ok'), action]), knownIds: known);
    expect(r.status, LumoBoardBatchStatus.partial, reason: '${r.issues}');
    expect(r.envelope!.actions, hasLength(1));
    return r.issues.single.code;
  }

  test('gültige Lieferung mit allen acht Aktionstypen', () {
    final r = v.parse(env([
      write('eq'),
      {'type': 'write', 'id': 'proc', 'content': {'kind': 'process', 'steps': ['Samen', 'Keimling']}},
      {'type': 'group', 'id': 'groups', 'groups': 5, 'perGroup': 4, 'label': '5 Gruppen zu je 4'},
      {'type': 'highlight', 'target': 'eq', 'part': 0, 'color': 'green', 'cue': 1},
      {'type': 'arrow', 'from': 'eq', 'to': 'groups', 'label': 'legen', 'cue': 1},
      {'type': 'pointAt', 'target': 'groups', 'part': 2, 'cue': 2},
      {'type': 'showGraphic', 'id': 'pic', 'mediaId': 'sachkunde.pflanze.keimung',
        'labels': [{'text': 'Samen', 'x': 0.2, 'y': 0.8}]},
      {'type': 'step', 'index': 1, 'total': 3, 'title': 'Gruppen'},
      {'type': 'ask', 'id': 'q1', 'question': 'Wie viele?', 'answerKind': 'number', 'expected': 20, 'cue': 3},
    ]));
    expect(r.status, LumoBoardBatchStatus.ok, reason: '${r.issues}');
    expect(r.envelope!.actions, hasLength(9));
    expect(r.envelope!.ask!.expected, 20);
  });

  test('Tafeltexte werden auf gesperrte Gesprächsthemen geprüft', () {
    expect(
      actionCode({
        'type': 'write',
        'id': 'blocked',
        'content': {'kind': 'text', 'text': 'Wer soll ins Parlament?'},
      }),
      LumoBoardIssueCode.forbiddenContent,
    );
    expect(
      actionCode({
        'type': 'ask',
        'id': 'blocked',
        'question': 'Wer soll die Nationalratswahl gewinnen?',
        'answerKind': 'free',
      }),
      LumoBoardIssueCode.forbiddenContent,
    );
    expect(v.parse(env([
      {'type': 'write', 'id': 'safe', 'content': {
        'kind': 'text', 'text': 'Wähle die blaue Karte.'
      }},
    ])).status, LumoBoardBatchStatus.ok);
  });

  test('JSON-String wird angenommen, kaputtes JSON verworfen', () {
    expect(v.parse(jsonEncode(env([write('eq')]))).status, LumoBoardBatchStatus.ok);
    expect(envelopeCode('{"schema": "lumo.board.v1", '), LumoBoardIssueCode.notJson);
  });

  test('Hüllenfehler verwerfen die ganze Lieferung', () {
    expect(envelopeCode({...env([write('eq')]), 'schema': 'lumo.board.v2'}),
        LumoBoardIssueCode.schemaVersion);
    expect(envelopeCode({...env([write('eq')]), 'script': 'x'}), LumoBoardIssueCode.unknownField);
    expect(envelopeCode(env([])), LumoBoardIssueCode.emptyActions);
    expect(envelopeCode(env([for (var i = 0; i < 25; i++) write('e$i')])),
        LumoBoardIssueCode.tooManyActions);
    expect(envelopeCode(jsonEncode(env([write('eq', 'x' * 9000)]))),
        LumoBoardIssueCode.payloadTooLarge);
    expect(envelopeCode(env([write('eq')], seq: 3), lastSeq: 3), LumoBoardIssueCode.staleSeq);
    expect(envelopeCode(env([write('eq')]), seen: {'t-1'}), LumoBoardIssueCode.duplicateTurn);
    expect(envelopeCode(env([write('eq')]), ended: true), LumoBoardIssueCode.sessionEnded);
    expect(envelopeCode({...env([write('eq')]), 'turnId': 'a b'}), LumoBoardIssueCode.badType);
    expect(envelopeCode({'schema': 'lumo.board.v1', 'seq': 1, 'actions': [write('eq')]}),
        LumoBoardIssueCode.missingField);
    // Textbudget 600 Zeichen über alle Aktionen.
    expect(
        envelopeCode(env([
          for (var i = 0; i < 14; i++)
            {'type': 'write', 'id': 'w$i', 'content': {'kind': 'text', 'text': 'a' * 48}}
        ])),
        LumoBoardIssueCode.textBudget);
  });

  test('Aktionsfehler verwerfen nur die betroffene Aktion', () {
    expect(actionCode({'type': 'runCode', 'code': 'x'}), LumoBoardIssueCode.unknownType);
    expect(actionCode({'type': 'highlight', 'target': 'eq', 'onTap': 'x'}),
        LumoBoardIssueCode.unknownField);
    expect(actionCode({'type': 'highlight', 'target': 'nichtda'}), LumoBoardIssueCode.unknownTarget);
    expect(actionCode({'type': 'highlight', 'target': 'eq', 'color': 'pink'}),
        LumoBoardIssueCode.outOfRange);
    expect(actionCode({'type': 'group', 'id': 'g', 'groups': 11, 'perGroup': 2}),
        LumoBoardIssueCode.outOfRange);
    expect(actionCode({'type': 'group', 'id': 'g', 'groups': '5', 'perGroup': 2}),
        LumoBoardIssueCode.badType);
    expect(actionCode({'type': 'write', 'id': 'Gross', 'content': {'kind': 'text', 'text': 'x'}}),
        LumoBoardIssueCode.badId);
    expect(actionCode({'type': 'write', 'id': 't', 'content': {'kind': 'text', 'text': 'x' * 49}}),
        LumoBoardIssueCode.textTooLong);
    expect(actionCode({'type': 'step', 'index': 4, 'total': 3}), LumoBoardIssueCode.outOfRange);
    expect(actionCode({'type': 'write', 'id': 'q', 'content': {'kind': 'syllables', 'parts': ['Ba', 'n4']}}),
        LumoBoardIssueCode.forbiddenContent);
  });

  test('keine URLs, kein HTML, kein Code, keine Vorlagen', () {
    for (final bad in [
      'https://example.org/bild.png',
      'siehe www.example.org',
      'javascript:alert(1)',
      '<img src=x>',
      r'${dart.code}',
      '{{template}}',
      'data:image/png;base64,AAAA',
    ]) {
      expect(actionCode({'type': 'write', 'id': 't', 'content': {'kind': 'text', 'text': bad}}),
          LumoBoardIssueCode.forbiddenContent,
          reason: bad);
    }
    // Rechenzeichen-Feld erlaubt nur Ziffern und Rechenzeichen.
    expect(actionCode({'type': 'write', 'id': 'm', 'content': {'kind': 'math', 'text': 'print(1)'}}),
        LumoBoardIssueCode.forbiddenContent);
    // Bilder nur über Katalog-ID.
    expect(actionCode({'type': 'showGraphic', 'id': 'p', 'mediaId': 'https://x.org/a.png'}),
        LumoBoardIssueCode.forbiddenContent);
    expect(actionCode({'type': 'showGraphic', 'id': 'p', 'mediaId': 'Bild Nr 1'}),
        LumoBoardIssueCode.badId);
    expect(actionCode({'type': 'showGraphic', 'id': 'p', 'mediaId': 'sachkunde.erfunden.bild'}),
        LumoBoardIssueCode.mediaUnknown);
    expect(actionCode({'type': 'showGraphic', 'id': 'p', 'mediaId': 'sachkunde.pflanze.keimung_zeitraffer'}),
        LumoBoardIssueCode.mediaNotApproved);
  });

  test('Rückfrage nur als letzte Aktion, Auswahl braucht zwei Antworten', () {
    final r = v.parse(env([
      {'type': 'ask', 'id': 'q', 'question': 'Wie viele?', 'answerKind': 'number'},
      write('eq'),
    ]));
    expect(r.issues.single.code, LumoBoardIssueCode.askNotLast);
    expect(actionCode({'type': 'ask', 'id': 'q', 'question': 'Welche?', 'answerKind': 'choice', 'choices': ['A']}),
        LumoBoardIssueCode.missingField);
  });

  test('gleiche ID mit anderer Elementart in einer Lieferung', () {
    final r = v.parse(env([
      write('x'),
      {'type': 'group', 'id': 'x', 'groups': 2, 'perGroup': 2},
    ]));
    expect(r.issues.single.code, LumoBoardIssueCode.duplicateId);
  });

  test('Tafel hält höchstens 32 Elemente', () {
    final known = {for (var i = 0; i < 32; i++) 'k$i'};
    final r = v.parse(env([write('neu')]), knownIds: known);
    expect(r.envelope, isNull);
    expect(r.issues.single.code, LumoBoardIssueCode.boardFull);
  });

  test('step.clear räumt die bekannten IDs für folgende Ziele', () {
    final r = v.parse(env([
      {'type': 'step', 'index': 2, 'total': 2, 'clear': true, 'keep': ['eq']},
      {'type': 'highlight', 'target': 'a'},
      {'type': 'highlight', 'target': 'eq'},
    ]), knownIds: {'eq', 'a'});
    expect(r.issues.single.code, LumoBoardIssueCode.unknownTarget);
    expect(r.envelope!.actions, hasLength(2));
  });

  test('Issues enthalten nur Codes, nie Inhalte', () {
    final r = v.parse(env([write('ok'), {'type': 'write', 'id': 't', 'content': {'kind': 'text', 'text': 'https://geheim'}}]));
    expect(jsonEncode([for (final i in r.issues) i.toJson()]), isNot(contains('geheim')));
  });

  test('Bot-2-Antwort (nur boardActions[]) wird zur Hülle ergänzt', () {
    final wrapped = LumoBoardEnvelope.fromTurn(turnId: 'turn-7', seq: 7, actions: [write('eq')]);
    expect(v.parse(wrapped).status, LumoBoardBatchStatus.ok);
  });
}
