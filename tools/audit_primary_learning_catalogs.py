#!/usr/bin/env python3
"""Check the explicit primary learning catalogs (standard library only)."""
import argparse
from collections import Counter
from pathlib import Path
import re
import sys

ACTIVITIES = "lib/core/curriculum/primary_activity_catalog.dart"
SCIENCE = "lib/core/school_exercise_generator.dart"
ACTIVITY = re.compile(r"CurriculumActivity\(\s*id:\s*'([^']+)'\s*,\s*subject:\s*'([^']+)'\s*,\s*grade:\s*(\d+)\s*,")
QUESTION = re.compile(r"ScienceQuestion\(\s*grade:\s*(\d+)\s*,\s*unit:\s*'[^']+'\s*,\s*prompt:\s*'[^']+'\s*,\s*answer:\s*'([^']+)'\s*,\s*choices:\s*<String>\[([^]]+)\]")
SUBJECTS = (
    "Bewegung und Sport", "Deutsch", "Englisch", "Kunst und Gestaltung",
    "Musik", "Sachunterricht", "Technik und Design",
    "Verkehrs- und Mobilitätsbildung",
)

def check(activities, science):
    errors = []
    rows = ACTIVITY.findall(activities)
    identifiers = Counter(key for key, _, _ in rows)
    for key, count in sorted(identifiers.items()):
        if count > 1:
            errors.append(f"Duplicate activity ID: {key}")
    activity_coverage = Counter((subject, int(grade)) for _, subject, grade in rows)
    for subject in SUBJECTS:
        for grade in range(1, 5):
            if not activity_coverage[subject, grade]:
                errors.append(f"No {subject} activity for grade {grade}")

    questions = QUESTION.findall(science)
    expected_rows = len(re.findall(r"ScienceQuestion\(\s*grade:", science))
    if len(questions) != expected_rows:
        errors.append(f"Parsed {len(questions)} of {expected_rows} explicit science questions")
    science_coverage = Counter(int(grade) for grade, _, _ in questions)
    for grade, minimum in enumerate((24, 32, 40, 38), 1):
        if science_coverage[grade] < minimum:
            errors.append(f"Grade {grade} science coverage: {science_coverage[grade]} < {minimum}")
    for index, (_, answer, raw_choices) in enumerate(questions, 1):
        choices = re.findall(r"'([^']*)'", raw_choices)
        if choices.count(answer) != 1:
            errors.append(f"Science question {index}: expected one occurrence of the keyed answer")
    return errors, len(rows), len(questions)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    errors, activities, questions = check(
        (args.root / ACTIVITIES).read_text(encoding="utf-8"),
        (args.root / SCIENCE).read_text(encoding="utf-8"),
    )
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print(f"PASS: {activities} activities and {questions} explicit science questions")
    return 0


if __name__ == "__main__":
    sys.exit(main())
