#!/usr/bin/env python3
"""Small, offline content review. No Flutter, engine, network or app mutation.

The arithmetic ledger below was written separately from the lesson rendering.
It verifies the stated arithmetic and primary challenge answers. It does not
claim independent pedagogical approval, UI rendering or curriculum coverage.
"""
from __future__ import annotations

import ast
import argparse
import hashlib
import json
import operator
import re
from collections import Counter
from fractions import Fraction
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'source/lib/features/learning/lab'


def evaluate(expression):
    def visit(node):
        if isinstance(node, ast.Expression):
            return visit(node.body)
        if isinstance(node, ast.Constant) and type(node.value) is int:
            return Fraction(node.value)
        if isinstance(node, ast.Tuple):
            return tuple(visit(item) for item in node.elts)
        if isinstance(node, ast.BinOp):
            operations = {ast.Add: operator.add, ast.Sub: operator.sub,
                          ast.Mult: operator.mul, ast.Div: operator.truediv,
                          ast.Mod: operator.mod}
            operation = operations.get(type(node.op))
            if operation:
                return operation(visit(node.left), visit(node.right))
        raise ValueError(f'Unsupported review expression: {expression}')
    return visit(ast.parse(expression, mode='eval'))


def number(value):
    value = Fraction(value)
    if value.denominator != 1:
        raise ValueError(f'An integer answer was required, got {value}')
    return str(value.numerator)


def check(grade, slug, worked, challenge, mode='integer', note=''):
    return dict(id=f'guide-g{grade}-continuity-{slug}', worked=worked,
                challenge_expression=challenge, answer_mode=mode, note=note)


# Each tuple is (expression, expected value). Calculations use exact fractions;
# money is calculated in integer cents and durations in integer minutes.
LEDGER = [
    check(1, 'mengenvergleich', [('5-3', 2), ('3+2', 5)], '7-4'),
    check(1, 'zahlwort', [('5+2', 7)], '8', 'word',
          'Die Ziffer 8 wird als deutsches Zahlwort acht geschrieben.'),
    check(1, 'zahlenstrahl', [('2+4', 6), ('6-2', 4)], '3+5'),
    check(1, 'vergleichen', [('7-4', 3), ('4-4', 0)], '(6,9)', 'compare'),
    check(1, 'minus20', [('13-3', 10), ('10-2', 8), ('5+3', 8), ('8+5', 13)], '15-6'),
    check(1, 'zahlenmauer', [('2+4', 6), ('4+1', 5), ('6+5', 11), ('2+1+4+4', 11)], '(1+3)+(3+2)'),
    check(1, 'geld', [('2+2', 4), ('4+1', 5), ('1+1+1+1+1', 5)], '2+1+1'),
    check(1, 'marktstand', [('3+2', 5), ('10-5', 5), ('5+5', 10)], '10-(2+4)'),
    check(1, 'zeit', [('3+1', 4)], '7', note='Die Frage nennt den Morgen ausdrücklich: kurzer Zeiger 7, langer Zeiger 12 bedeutet 7:00 und nicht 19:00.'),
    check(1, 'formen', [], '3', 'shape', 'Geschlossener ebener Polygonrand mit genau drei Seiten und drei Ecken: Dreieck.'),
    check(1, 'formen-nachzeichnen', [], '3', note='Ein Dreieck hat drei gerade Seiten. Quadratbeispiel verlangt zusätzlich rechte Winkel.'),
    check(1, 'symmetrie', [('3+3', 6)], '2', note='Zwei Sterne links benötigen zwei Partner rechts; zusätzlich gelten gleiche Höhe und Achsabstand.'),
    check(1, 'textaufgaben', [('6-2', 4), ('2+4', 6)], '9-3'),
    check(1, 'rechengeschichten', [('4+3', 7), ('3+4', 7)], '5+2'),
    check(1, 'platzhalter', [('8-3', 5), ('5+3', 8)], '10-4'),
    check(1, 'zahlenraetsel', [('5+1', 6), ('7-1', 6)], '(7+1,9-1)', 'same-neighbor'),
    check(1, 'strichlisten', [('3+2', 5)], '4+3'),
    check(2, 'gerade-ungerade', [('14/2', 7), ('15%2', 1), ('10/2', 5)], '27%2', 'parity'),
    check(2, 'plus20', [('7+3', 10), ('10+3', 13), ('6+6+1', 13)], '8+7'),
    check(2, 'minus20', [('15-5', 10), ('10-3', 7), ('2+5', 7), ('7+8', 15)], '14-9'),
    check(2, 'plus100', [('38+20', 58), ('58+5', 63), ('38+2', 40), ('25-2', 23), ('40+23', 63)], '47+26'),
    check(2, 'minus100', [('62-20', 42), ('42-8', 34), ('2+30+2', 34), ('34+28', 62)], '71-36'),
    check(2, 'verdoppeln-halbieren', [('18/2', 9), ('9+9', 18), ('10/2+8/2', 9)], '16/2'),
    check(2, 'einmaleins-vorbereitung', [('4+4+4', 12), ('3*4', 12), ('3+3+3+3', 12), ('4*3', 12)], '5*3'),
    check(2, 'geld-wechseln', [('50+50', 100), ('10*10', 100)], '100/20'),
    check(2, 'uhr-abenteuer', [('8*60+30', 510), ('9*60-30', 510)], '9*60+30', 'half-hour'),
    check(2, 'laengen', [('8-2', 6)], '9-4'),
    check(2, 'formen-nachzeichnen', [('4-4', 0), ('2-2', 0)], '6', note='Im Rechteck sind gegenüberliegende Seiten gleich lang; obere und untere Seite haben 6 cm.'),
    check(2, 'textaufgaben', [('24-7', 17), ('17+5', 22), ('24-(7-5)', 22)], '18-5+3'),
    check(2, 'datenwerkstatt', [('6+4+2', 12)], '(5,8,3)', 'largest-ice'),
    check(3, 'plus100', [('46+30', 76), ('76-2', 74), ('40+20', 60), ('6+8', 14), ('60+14', 74)], '57+26'),
    check(3, 'minus100', [('83-50', 33), ('33+3', 36), ('3+30+3', 36)], '92-58'),
    check(3, 'plus1000', [('375+200', 575), ('575+40', 615), ('615+8', 623), ('375+250-2', 623)], '468+257'),
    check(3, 'minus1000', [('703-200', 503), ('503-60', 443), ('443-8', 435), ('32+400+3', 435)], '804-356'),
    check(3, 'einmaleins', [('5*8', 40), ('2*8', 16), ('40+16', 56), ('10*8-3*8', 56)], '6*9'),
    check(3, 'schriftlich-minus', [('3*100+10*10+2', 402), ('3*100+9*10+12', 402), ('12-8', 4), ('9-7', 2), ('3-1', 2), ('402-178', 224), ('22+200+2', 224), ('4*100+9*10+13', 503)], '503-278'),
    check(3, 'brueche-vorbereitung', [('3/4', Fraction(3,4))], '(4,6)', 'fraction-pair', 'Die Selbstfrage verlangt ausdrücklich Nenner 6; 2/3 wäre wertgleich, aber nicht die verlangte Darstellung.'),
    check(3, 'geld100', [('80+45', 125), ('780+245', 1025), ('2000-1025', 975), ('1100-1025', 75), ('2000-1100+75', 975)], '2000-(670+385)', 'cents'),
    check(3, 'massen', [('1000+250', 1250), ('1250+750', 2000), ('250+750', 1000)], '2*1000+300+850'),
    check(3, 'umfang', [('6+4+6+4', 20), ('2*(6+4)', 20)], '2*(8+5)'),
    check(4, 'vergleichen', [('58240-57980', 260), ('58240-58000', 240), ('58000-57980', 20)], '(64230,64032)', 'compare'),
    check(4, 'million', [('400000+7000+20+5', 407025), ('407*1000+25', 407025)], '6*100000+3*1000+4*10+2'),
    check(4, 'plus10000', [('3687+2000', 5687), ('5687+500', 6187), ('6187+40', 6227), ('6227+6', 6233), ('7+6', 13), ('8+4+1', 13), ('6+5+1', 12), ('3+2+1', 6)], '4758+1867'),
    check(4, 'minus10000', [('6004-2000', 4004), ('4004-700', 3304), ('3304-80', 3224), ('3224-6', 3218), ('14+200+3000+4', 3218)], '7003-4587'),
    check(4, 'schriftlich-mal', [('3*6', 18), ('4*6+1', 25), ('2*6+2', 14), ('200*6+40*6+3*6', 1458)], '326*4'),
    check(4, 'schriftlich-geteilt', [('8/4', 2), ('6-4', 2), ('2*10+4', 24), ('24/4', 6), ('800/4+64/4', 216), ('216*4', 864)], '936/3'),
    check(4, 'brueche-erweitern', [('2*2', 4), ('3*2', 6), ('2/3-4/6', 0), ('3/4-9/12', 0)], '(3*3,4*3)', 'fraction-pair'),
    check(4, 'zeit-dauer', [('9*60-(8*60+45)', 15), ('15+60+20', 95), ('8*60+45', 525), ('10*60+20', 620), ('620-525', 95)], '(16*60+5)-(14*60+20)'),
    check(4, 'hohlmasse', [('2*1000+350', 2350), ('2350+750', 3100), ('350+750', 1100), ('2000+1100', 3100)], '1000+600+850'),
    check(4, 'symmetrieachsen', [], '4', note='Ein Quadrat besitzt zwei Mittellinien und zwei Diagonalen. Das 6×4-Rechteck besitzt nur zwei Mittellinien.'),
    check(4, 'sachaufgaben-drei', [('3*24', 72), ('72-18', 54), ('54/6', 9), ('72/6', 12), ('18/6', 3), ('12-3', 9)], '(4*18-12)/5'),
    check(4, 'diagramme', [('4*2', 8), ('3*2', 6), ('2*2', 4), ('8-6', 2), ('(4-3)*2', 2)], '(4-2)*3'),
    check(4, 'mittelwert', [('6+8+10', 24), ('24/3', 8), ('6+2', 8), ('10-2', 8)], '(4+8+9)/3'),
]


def answer_for(entry):
    value = evaluate(entry['challenge_expression'])
    mode = entry['answer_mode']
    if mode == 'integer':
        return number(value)
    if mode == 'compare':
        left, right = value
        return '<' if left < right else '>' if left > right else '='
    if mode == 'same-neighbor':
        left, right = value
        assert left == right
        return number(left)
    if mode == 'word':
        return {8: 'acht'}[value]
    if mode == 'shape':
        assert value == 3
        return 'Dreieck'
    if mode == 'parity':
        return 'ungerade' if value == 1 else 'gerade'
    if mode == 'half-hour':
        assert value % 60 == 30
        next_hour = int(value // 60) + 1
        return 'halb ' + {10: 'zehn'}[next_hour]
    if mode == 'largest-ice':
        names = ['Erdbeere', 'Schoko', 'Vanille']
        assert len(set(value)) == len(value)
        return names[value.index(max(value))]
    if mode == 'fraction-pair':
        numerator, denominator = value
        assert denominator > 0
        return number(numerator) + '/' + number(denominator)
    if mode == 'cents':
        cents = int(number(value))
        return f'{cents // 100},{cents % 100:02d}'
    raise ValueError(mode)


def clean(value):
    return ' '.join(value.split()).lower()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    target = args.output
    if not target.is_absolute() or target.exists() or not target.parent.is_dir():
        parser.error('--output must name a fresh absolute file in an existing directory')
    guides = json.loads((ROOT / 'math-review/all-guides-authored.json').read_text())
    inventory = json.loads((ROOT / 'catalog-inventory-2f8-v1.json').read_text())
    dart = (SOURCE / 'learning_workshop_continuity_guides.dart').read_text()
    required = {(row['grade'], unit) for row in inventory['rows']
                if row['subject'] == 'Mathematik'
                for unit in row['units_without_authored_guide']}
    actual = {(guide['grade'], guide['unit']) for guide in guides}
    assert actual == required, (sorted(required-actual), sorted(actual-required))
    assert len(guides) == len(actual) == len(required) == 53
    assert Counter(guide['grade'] for guide in guides) == {1:17, 2:13, 3:10, 4:13}
    by_id = {guide['id']: guide for guide in guides}
    assert len(by_id) == len(guides)
    assert set(by_id) == {entry['id'] for entry in LEDGER}
    assert len(LEDGER) == 53
    original = (SOURCE / 'learning_workshop_guides.dart').read_bytes()
    assert hashlib.sha256(original).hexdigest() == '8a84bc1be2494e0f150cb4ec5d723b7a9e0a4cb514994fd9ec21f538d67003e2'
    assert dart.count('  WorkshopGuide(') == 53
    assert dart.count('WorkshopStep(') == 265
    assert dart.count('WorkshopResponseHint(') == 53
    assert len({clean(guide['challenge']) for guide in guides}) == 53
    old_challenges = [json.loads(value) for value in re.findall(
        r'challenge:\s*("(?:[^"\\]|\\.)*")', original.decode())]
    assert len(old_challenges) == 40
    assert {clean(value) for value in old_challenges}.isdisjoint(
        clean(guide['challenge']) for guide in guides)
    def assert_strings_transferred(value):
        if isinstance(value, str):
            literal = json.dumps(value, ensure_ascii=False).replace('$', '\\$')
            assert literal in dart, f'Missing authored string in Dart: {value}'
        elif isinstance(value, list):
            for item in value:
                assert_strings_transferred(item)
        elif isinstance(value, dict):
            for item in value.values():
                assert_strings_transferred(item)
    assert_strings_transferred(guides)
    for guide in guides:
        assert guide['subject'] == 'Mathematik'
        assert guide['id'].startswith(f"guide-g{guide['grade']}-continuity-")
        assert guide['id'].encode() not in original
        assert dart.count('id: ' + json.dumps(guide['id'], ensure_ascii=False)) == 1
        assert len(guide['steps']) == 3
        assert len(guide['alternativeSteps']) >= 2
        for step in guide['steps'] + guide['alternativeSteps']:
            assert step['title'].strip() and step['text'].strip() and step['model']
            assert all(label.strip() for label in step['model'])
        assert {s['text'] for s in guide['steps']}.isdisjoint(
            {s['text'] for s in guide['alternativeSteps']})
        answers = {clean(value) for value in guide['answers']}
        assert len(answers) == len(guide['answers']), f"Duplicate answer in {guide['id']}"
        assert all(answers)
        for hint in guide['responseHints']:
            assert hint['message'].strip() and hint['answers']
            assert answers.isdisjoint(clean(value) for value in hint['answers'])
        for field in ['title','goal','mistake','challenge','answerExplanation']:
            assert guide[field].strip()

    results = []
    calculation_count = 0
    for entry in LEDGER:
        for expression, expected in entry['worked']:
            assert evaluate(expression) == expected, (entry['id'], expression, expected)
            calculation_count += 1
        guide = by_id[entry['id']]
        expected_answer = answer_for(entry)
        assert expected_answer == guide['answers'][0], (entry['id'], expected_answer, guide['answers'][0])
        results.append(dict(id=entry['id'], grade=guide['grade'], unit=guide['unit'],
                            challenge=guide['challenge'], expected_answer=expected_answer,
                            accepted_answers=guide['answers'],
                            challenge_expression=entry['challenge_expression'],
                            answer_mode=entry['answer_mode'],
                            worked_calculations=[dict(expression=e, expected=str(v)) for e,v in entry['worked']],
                            concept_note=entry['note'], status='PASS'))

    # Independent finite geometry sanity checks for the lessons' four axes:
    square = {(-1,-1),(-1,1),(1,-1),(1,1)}
    rectangle = {(-3,-2),(-3,2),(3,-2),(3,2)}
    reflections = [lambda x,y:(-x,y), lambda x,y:(x,-y),
                   lambda x,y:(y,x), lambda x,y:(-y,-x)]
    assert sum({r(x,y) for x,y in square} == square for r in reflections) == 4
    assert sum({r(x,y) for x,y in rectangle} == rectangle for r in reflections) == 2

    report = dict(schema='lumo.workshop-math-content-review/v1',
                  status='PASS', host_base=inventory['host_commit'],
                  scope='Exact inventory coverage, source structure and separately authored arithmetic/content ledger; no Flutter/UI/engine run',
                  guide_count=53, grade_counts={'1':17,'2':13,'3':10,'4':13},
                  main_steps=159, alternative_steps=106,
                  challenge_oracles_checked=len(results), worked_calculations_checked=calculation_count,
                  geometry_set_checks=2,
                  existing_guides_sha256=hashlib.sha256(original).hexdigest(),
                  dart_source_sha256=hashlib.sha256(dart.encode()).hexdigest(),
                  dart_source_bytes=len(dart.encode()),
                  independent_agent_content_review='pending; coordinated by parent',
                  human_pedagogical_review='not performed',
                  curriculum_completeness_claimed=False, ui_acceptance_claimed=False,
                  lessons=results)
    with target.open('x') as output:
        output.write(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps({k:v for k,v in report.items() if k!='lessons'}, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
