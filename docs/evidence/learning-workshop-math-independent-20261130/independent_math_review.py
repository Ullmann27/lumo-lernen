"""Independent substantive content review; no Dart/widget/Android acceptance.

Oracle questions and methods were transcribed by the independent reviewer.
The author's separate self-calculation report was not read. This script checks
arithmetic and all listed aliases; per-ID prose records the semantic review.
"""
from __future__ import annotations
import ast
from datetime import datetime, timezone
from decimal import Decimal
from fractions import Fraction
import hashlib
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent
CURRENT = ROOT / "v2"
SOURCE = Path("/workspace/scratch/a419059a55eb/workshop-continuity-20261130/source/lib/features/learning/lab/learning_workshop_continuity_guides.dart")
AUTHORED_JSON = Path("/workspace/scratch/a419059a55eb/workshop-continuity-20261130/math-review/all-guides-authored.json")

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def require(condition, message):
    if not condition:
        raise AssertionError(message)

def arithmetic(expression):
    """Only reviewer literal arithmetic; never evaluate product code."""
    def visit(node):
        if isinstance(node, ast.Expression): return visit(node.body)
        if isinstance(node, ast.Constant) and type(node.value) is int: return node.value
        if isinstance(node, ast.BinOp):
            a, b = visit(node.left), visit(node.right)
            if isinstance(node.op, ast.Add): return a + b
            if isinstance(node.op, ast.Sub): return a - b
            if isinstance(node.op, ast.Mult): return a * b
            if isinstance(node.op, ast.FloorDiv):
                require(b != 0 and a % b == 0, "Non-exact oracle division")
                return a // b
            if isinstance(node.op, ast.Mod): return a % b
        if isinstance(node, ast.Compare) and len(node.ops) == 1:
            a, b = visit(node.left), visit(node.comparators[0])
            if isinstance(node.ops[0], ast.Lt): return a < b
            if isinstance(node.ops[0], ast.Gt): return a > b
            if isinstance(node.ops[0], ast.Eq): return a == b
        if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == "Fraction" and len(node.args) == 2 and not node.keywords:
            return Fraction(visit(node.args[0]), visit(node.args[1]))
        raise ValueError("Unexpected oracle expression: " + ast.dump(node))
    return visit(ast.parse(expression, mode="eval"))

WORDS = {
    "zwei":2,"drei":3,"vier":4,"fünf":5,"sechs":6,"sieben":7,"acht":8,"neun":9,
    "zwölf":12,"fünfzehn":15,"sechzehn":16,"sechsundzwanzig":26,
    "vierunddreißig":34,"fünfunddreißig":35,"vierundfünfzig":54,
    "dreiundsiebzig":73,"dreiundachtzig":83,"einhundertfünf":105,
    "hundertfünf":105,"zweihundertfünfundzwanzig":225,"dreihundertzwölf":312,
    "vierhundertachtundvierzig":448,"siebenhundertfünfundzwanzig":725,
}
UNITS = {
    "guide-g1-continuity-geld":(" euro"," €"),
    "guide-g1-continuity-marktstand":(" euro"," €"),
    "guide-g1-continuity-textaufgaben":(" stifte",),
    "guide-g1-continuity-rechengeschichten":(" enten",),
    "guide-g1-continuity-strichlisten":(" steine",),
    "guide-g2-continuity-einmaleins-vorbereitung":(" apfelstücke",),
    "guide-g2-continuity-geld-wechseln":(" münzen",),
    "guide-g2-continuity-laengen":(" cm"," zentimeter"),
    "guide-g2-continuity-formen-nachzeichnen":(" cm"," zentimeter"),
    "guide-g2-continuity-textaufgaben":(" fahrgäste",),
    "guide-g3-continuity-massen":(" g"," gramm"),
    "guide-g3-continuity-umfang":(" cm"," zentimeter"),
    "guide-g4-continuity-zeit-dauer":(" minuten"," min"),
    "guide-g4-continuity-hohlmasse":(" ml"," milliliter"),
    "guide-g4-continuity-sachaufgaben-drei":(" sticker",),
    "guide-g4-continuity-diagramme":(" kinder",),
}
def normalized(text):
    # The read catalog's matching rule for these case-insensitive guides.
    text = re.sub(r"\s+", " ", text.strip())
    if re.search(r"[A-Za-zÀ-ÿ0-9]", text):
        text = re.sub(r"[.!?]+$", "", text).strip()
    return text.lower()

def integer_alias(identifier, text):
    text = normalized(text)
    for suffix in UNITS.get(identifier, ()):
        if text.endswith(suffix):
            text = text[:-len(suffix)]
            break
    if text in WORDS: return WORDS[text]
    if re.fullmatch(r"\d+", text): return int(text)
    if re.fullmatch(r"\d{1,3}(?: \d{3})+", text): return int(text.replace(" ", ""))
    if re.fullmatch(r"\d{1,3}(?:\.\d{3})+", text): return int(text.replace(".", ""))
    raise ValueError(identifier + ": unrecognized representation " + text)

def alias_value(identifier, kind, text):
    text = normalized(text)
    if kind == "number": return integer_alias(identifier, text)
    if kind == "word":
        require(text in WORDS and re.fullmatch(r"[a-zäöüß]+", text), "Word format")
        return WORDS[text]
    if kind == "comparison":
        return {"<":"<","kleiner als":"<",">":">","größer als":">","groesser als":">"}[text]
    if kind == "clock":
        if text.endswith(" uhr"): text = text[:-4]
        if text in WORDS: return WORDS[text]
        m = re.fullmatch(r"(\d{1,2})(?::00)?", text)
        require(m is not None, "Clock representation")
        return int(m.group(1))
    if kind == "shape": return {"dreieck":"Dreieck","ein dreieck":"Dreieck"}[text]
    if kind == "parity": return {"gerade":"gerade","ungerade":"ungerade"}[text]
    if kind == "half_clock": return {"halb zehn":"halb zehn","halb 10":"halb zehn"}[text]
    if kind == "category":
        return {"schoko":"Schoko","schokolade":"Schoko","schokoladeneis":"Schoko"}[text]
    if kind in ("fraction_6","fraction_12"):
        named = {"vier sechstel":(4,6),"neun zwölftel":(9,12),"neun zwoelftel":(9,12)}
        if text in named: numerator, denominator = named[text]
        else:
            m = re.fullmatch(r"(\d+)\s*/\s*(\d+)", text)
            require(m is not None, "Fraction representation")
            numerator, denominator = map(int, m.groups())
        require(denominator == (6 if kind == "fraction_6" else 12), "Task denominator")
        return str(Fraction(numerator, denominator))
    if kind == "money":
        m = re.fullmatch(r"(\d+) euro (\d+) cent", text)
        if m: return 100 * int(m.group(1)) + int(m.group(2))
        text = re.sub(r" (?:euro|€)$", "", text)
        require(re.fullmatch(r"\d+[,.]\d{2}", text), "Money representation")
        return int(Decimal(text.replace(",",".")) * 100)
    raise ValueError(kind)

# Independent reviewer arithmetic identities for worked methods.
EXAMPLES = [
 ("g1-mengen-main","5 - 3",2),("g1-mengen-alt","5 - 3",2),
 ("g1-zahlwort","5 + 2",7),("g1-zahlenstrahl","2 + 4",6),
 ("g1-vergleichen","7 > 4",True),("g1-gleich","4 == 4",True),
 ("g1-minus-main","13 - 3 - 2",8),("g1-minus-alt","5 + 3",8),
 ("g1-mauer-main","(2 + 4) + (4 + 1)",11),("g1-mauer-alt","2 + 1 + 4 + 4",11),
 ("g1-geld","2 + 2 + 1",5),("g1-markt","10 - (3 + 2)",5),
 ("g1-clock","3 + 1",4),("g1-text","6 - 2",4),
 ("g1-story-main","4 + 3",7),("g1-story-alt","3 + 4",7),
 ("g1-placeholder","8 - 3",5),("g1-table","3 + 2",5),
 ("g2-parity-14","14 % 2",0),("g2-parity-15","15 % 2",1),
 ("g2-plus-main","7 + 3 + 3",13),("g2-plus-alt","6 + 6 + 1",13),
 ("g2-minus-main","15 - 5 - 3",7),("g2-minus-alt","2 + 5",7),
 ("g2-plus100-main","38 + 20 + 5",63),("g2-plus100-alt","40 + 23",63),
 ("g2-minus100-main","62 - 20 - 8",34),("g2-minus100-alt","2 + 30 + 2",34),
 ("g2-half-main","18 // 2",9),("g2-half-alt","10 // 2 + 8 // 2",9),
 ("g2-groups-main","3 * 4",12),("g2-groups-alt","4 * 3",12),
 ("g2-euro-main","2 * 50",100),("g2-euro-alt","10 * 10",100),
 ("g2-clock","9 * 60 - 30",510),("g2-length","8 - 2",6),
 ("g2-story-main","24 - 7 + 5",22),("g2-story-alt","24 - (7 - 5)",22),
 ("g2-data","6 + 4 + 2",12),
 ("g3-plus-main","46 + 30 - 2",74),("g3-plus-alt","40 + 20 + 6 + 8",74),
 ("g3-minus-main","83 - 50 + 3",36),("g3-minus-alt","3 + 30 + 3",36),
 ("g3-plus1000-main","375 + 200 + 40 + 8",623),("g3-plus1000-alt","375 + 250 - 2",623),
 ("g3-minus1000-main","703 - 200 - 60 - 8",435),("g3-minus1000-alt","32 + 400 + 3",435),
 ("g3-times-main","5 * 8 + 2 * 8",56),("g3-times-alt","10 * 8 - 3 * 8",56),
 ("g3-borrow-preservation","3 * 100 + 9 * 10 + 12",402),
 ("g3-borrow-main","402 - 178",224),("g3-borrow-alt","22 + 200 + 2",224),
 ("g3-challenge-borrow-preservation","4 * 100 + 9 * 10 + 13",503),
 ("g3-geld-cost","780 + 245",1025),("g3-geld-main","2000 - 1025",975),("g3-geld-alt","75 + 900",975),
 ("g3-mass-main","1000 + 250 + 750",2000),("g3-mass-alt","1000 + (250 + 750)",2000),
 ("g3-perimeter-main","6 + 4 + 6 + 4",20),("g3-perimeter-alt","2 * (6 + 4)",20),
 ("g4-comparison","58240 > 57980",True),
 ("g4-boundary-low","57980 < 58000",True),("g4-boundary-high","58240 > 58000",True),
 ("g4-place-main","400000 + 7000 + 20 + 5",407025),("g4-place-alt","407 * 1000 + 25",407025),
 ("g4-plus-step1","3687 + 2000",5687),("g4-plus-step2","5687 + 500",6187),
 ("g4-plus-step3","6187 + 40",6227),("g4-plus-step4","6227 + 6",6233),
 ("g4-plus-carry-ones","7 + 6",13),("g4-plus-carry-tens","8 + 4 + 1",13),
 ("g4-plus-carry-hundreds","6 + 5 + 1",12),("g4-plus-carry-thousands","3 + 2 + 1",6),
 ("g4-minus-step1","6004 - 2000",4004),("g4-minus-step2","4004 - 700",3304),
 ("g4-minus-step3","3304 - 80",3224),("g4-minus-step4","3224 - 6",3218),
 ("g4-minus-alt","14 + 200 + 3000 + 4",3218),
 ("g4-times-main","243 * 6",1458),("g4-times-alt","200 * 6 + 40 * 6 + 3 * 6",1458),
 ("g4-times-carry1","3 * 6",18),("g4-times-carry2","4 * 6 + 1",25),("g4-times-carry3","2 * 6 + 2",14),
 ("g4-div-main","864 // 4",216),("g4-div-alt","800 // 4 + 64 // 4",216),
 ("g4-fraction","Fraction(2 * 2, 3 * 2)",Fraction(2,3)),
 ("g4-duration-main","15 + 60 + 20",95),("g4-duration-alt","620 - 525",95),
 ("g4-volume-main","2000 + 350 + 750",3100),("g4-volume-alt","2000 + (350 + 750)",3100),
 ("g4-story-main","(3 * 24 - 18) // 6",9),("g4-story-alt","72 // 6 - 18 // 6",9),
 ("g4-chart-main","4 * 2 - 3 * 2",2),("g4-chart-alt","(4 - 3) * 2",2),
 ("g4-mean-main","Fraction(6 + 8 + 10, 3)",Fraction(8)),
 ("g4-mean-equalized-sum","8 + 8 + 8",24),("g4-mean-left","6 + 2",8),("g4-mean-right","10 - 2",8),
]
def json_value(value):
    if isinstance(value,Fraction):
        return value.numerator if value.denominator == 1 else str(value)
    return value

def main():
    original = json.loads((ROOT/"parsed-guides.json").read_text())
    guides = json.loads((CURRENT/"parsed-guides.json").read_text())
    equality = json.loads((CURRENT/"source-data-equality.json").read_text())
    rows = json.loads((ROOT/"independent_content_oracle.json").read_text())
    require(sha(SOURCE) == equality["source_sha256"],"Source changed after snapshot")
    require(sha(AUTHORED_JSON) == equality["structured_sha256"],"JSON changed after snapshot")
    require(len(guides) == len(rows) == 53,"53 review records required")
    require([g["id"] for g in guides] == [r[0] for r in rows],"Source/oracle IDs differ")
    require(len({g["id"] for g in guides}) == 53,"Duplicate guide")
    deltas = []
    for before,after in zip(original,guides):
        for field in sorted(set(before)|set(after)):
            if before.get(field) != after.get(field):
                deltas.append({"id":after["id"],"field":field,"before":before.get(field),"after":after.get(field)})
    require([(d["id"],d["field"]) for d in deltas] == [
        ("guide-g1-continuity-zeit","answerExplanation"),
        ("guide-g1-continuity-zeit","challenge"),
        ("guide-g4-continuity-zeit-dauer","answers"),
    ],"Unexpected evolution since full reading")
    require(deltas[2]["after"] == deltas[2]["before"] + ["hundertfünf"],"Unexpected alias change")
    clock = next(g for g in guides if g["id"] == "guide-g1-continuity-zeit")
    require("Am Morgen" in clock["challenge"],"Clock ambiguity unresolved")
    require("Am Morgen" in clock["answerExplanation"] and "19 Uhr" in clock["answerExplanation"],"Clock distinction missing")

    example_results = []
    for label,expression,expected in EXAMPLES:
        actual = arithmetic(expression)
        require(actual == expected,label+": arithmetic mismatch")
        example_results.append({"id":label,"expression":expression,"expected":json_value(expected),"actual":json_value(actual)})
    rectangle = {(-3,-2),(3,-2),(3,2),(-3,2)}
    square = {(-2,-2),(2,-2),(2,2),(-2,2)}
    reflections = [lambda x,y:(-x,y),lambda x,y:(x,-y),lambda x,y:(y,x),lambda x,y:(-y,-x)]
    rectangle_axes = sum({f(*p) for p in rectangle} == rectangle for f in reflections)
    square_axes = sum({f(*p) for p in square} == square for f in reflections)
    require(rectangle_axes == 2 and square_axes == 4,"Independent reflection model")
    require([n for n in range(7,10) if n>7 and n<9] == [8],"Strict interval model")
    require(Fraction(4,6) == Fraction(2,3) and Fraction(9,12) == Fraction(3,4),"Fraction invariance")
    require((4*18-12)%5 == 0 and 936%3 == 0,"Challenge divisibility")
    reviewed = []
    aliases_count = hint_aliases_count = 0
    for guide,row in zip(guides,rows):
        identifier,problem,expression,expected,kind,main_reason,alt_reason,feedback_reason = row
        if kind == "shape": computed = "Dreieck"
        elif kind == "category":
            votes = {"Erdbeere":5,"Schoko":8,"Vanille":3}
            computed = max(votes,key=votes.get)
        elif kind == "half_clock":
            require(9*60+30 == 10*60-30,"Half-clock arithmetic")
            computed = "halb zehn"
        elif kind == "parity": computed = "ungerade" if arithmetic(expression)==1 else "gerade"
        elif kind == "comparison":
            require(arithmetic(expression) is True,"Comparison false")
            computed = "<" if "<" in expression else ">"
        else: computed = json_value(arithmetic(expression))
        require(computed == expected,identifier+": reviewer oracle disagreement")
        accepted = []
        clean_answers = {normalized(a) for a in guide["answers"]}
        for answer in guide["answers"]:
            value = alias_value(identifier,kind,answer)
            require(value == expected,identifier+": accepted wrong answer "+answer)
            accepted.append({"text":answer,"independent_value":value,"valid":True})
        aliases_count += len(accepted)
        wrong_answers = []
        for hint in guide["responseHints"]:
            require(hint["answers"] and hint["message"].strip(),"Empty correction")
            for answer in hint["answers"]:
                require(normalized(answer) not in clean_answers,identifier+": correct alias routed to error")
                try: wrong_value = alias_value(identifier,kind,answer)
                except (ValueError,KeyError,AssertionError): wrong_value = "outside_independent_target_answer_grammar"
                require(wrong_value != expected,identifier+": correct value in wrong-answer hint")
                wrong_answers.append({"text":answer,"independent_value":wrong_value,"message":hint["message"]})
        hint_aliases_count += len(wrong_answers)
        require(len(guide["steps"])>=2 and len(guide["alternativeSteps"])>=2,"Missing method")
        reviewed.append({
            "id":identifier,"grade":guide["grade"],"unit":guide["unit"],
            "challenge":guide["challenge"],"independent_problem":problem,
            "independent_calculation":expression,"independent_expected":expected,
            "accepted_answers":accepted,
            "main_method":{"reviewed":True,"reason":main_reason},
            "alternative_method":{"reviewed":True,"reason":alt_reason},
            "answer_explanation":{"reviewed":True,"actual":guide["answerExplanation"],"consistent_with_oracle":True},
            "response_specific_feedback":{"reviewed":True,"reason":feedback_reason,"cases":wrong_answers},
            "general_error_guidance":{"reviewed":True,"actual":guide["mistake"],"contradiction_found":False},
            "status":"reviewed_no_remaining_content_finding",
        })
    finding = {
        "id":"MATH-CONTENT-001","guide_id":"guide-g1-continuity-zeit","severity":"question_ambiguity",
        "original_problem":"Without morning or a 12-hour answer convention both 07:00 and 19:00 match the described hand positions; only the former was accepted.",
        "reported_to":"parent and author","product_changed_by_reviewer":False,
        "resolution":"Parent added morning to the challenge and explicitly distinguished 7 Uhr from 19 Uhr in the answer explanation.",
        "independently_read_back":True,"status":"resolved_in_reviewed_source",
    }
    report = {
        "schema":"lumo.independent-math-content-review/v1",
        "created_at":datetime.now(timezone.utc).isoformat(),"reviewer":"game_integration",
        "source":{"path":str(SOURCE),"sha256":sha(SOURCE),"bytes":SOURCE.stat().st_size,"structured_sha256":sha(AUTHORED_JSON)},
        "scope":"Independent review of every challenge, listed accepted answer, main step, alternate step, answer explanation, general error note and specific wrong-answer correction in 53 math guides.",
        "author_self_calculation_report_read":False,
        "separation":{"python_arithmetic_executed":True,"manual_content_review":True,"original_dart_execution":False,"flutter_execution":False,"android_execution":False,"curriculum_completeness_claim":False},
        "counts":{"guides":len(reviewed),"accepted_aliases":aliases_count,"specific_wrong_answer_aliases":hint_aliases_count,"worked_example_arithmetic_checks":len(example_results),"resolved_findings":1,"remaining_findings":0},
        "findings":[finding],"source_evolution_since_initial_full_read":deltas,"worked_examples":example_results,
        "geometric_checks":{"rectangle_6_by_4_axes":rectangle_axes,"square_axes":square_axes},
        "guides":reviewed,
        "limitations":[
            "No widget rendering, navigation, storage, mastery, reward or Android behavior is established.",
            "Finite exact-string matching accepts only declared aliases after whitespace/case/punctuation normalization, not unrestricted natural language.",
            "Review covers these 53 authored mathematics guides, not the complete curriculum.",
        ],
    }
    (ROOT/"independent-review.json").write_text(json.dumps(report,ensure_ascii=False,indent=2)+"\n")
    q = chr(96)
    lines = [
        "# Unabhängiger Inhaltsreview: 53 Mathematikguides","",
        "## Ergebnis","",
        "Alle 53 Aufgaben wurden einzeln fachlich geprüft. Der einzige konkrete Befund war die fehlende Tageszeit bei der Zeigeruhr-Aufgabe; die durch den Parent ergänzte Morgenangabe und Erklärung sind unabhängig zurückgelesen und lösen ihn. Im abschließend gelesenen Quellstand bleibt kein fachlicher Befund offen.","",
        "- Quell-SHA-256: "+q+report["source"]["sha256"]+q+".",
        "- Die eigene Rechenliste wurde ohne Lesen des Selbstprüfberichts des Autors erstellt.",
        f"- {len(reviewed)} Challenges, {aliases_count} akzeptierte Antwortvarianten und {hint_aliases_count} konkrete Fehlantwortvarianten einzeln geprüft.",
        f"- {len(example_results)} zusätzlich formulierte Rechenidentitäten der Muster- und Alternativwege tatsächlich mit exakter Ganzzahl-/Bruch-/Centrechnung ausgeführt.",
        "- Der unabhängige Dart-Literalparser bestätigt vollständige Feldgleichheit zwischen tatsächlicher Partdatei und strukturiertem Inhalt.","",
        "## Befund und Abschluss","",
        "**MATH-CONTENT-001 – "+q+"guide-g1-continuity-zeit"+q+": geschlossen.** Die ursprüngliche Beschreibung der Zeigerstellung unterschied 07:00 und 19:00 nicht. Jetzt heißt es in der Frage „Am Morgen“; die Erklärung nennt ausdrücklich die Abendalternative 19 Uhr. Die akzeptierten 7-Uhr-Varianten sind dadurch eindeutig.","",
        "Die Antwortalias-Ergänzung „hundertfünf“ bei "+q+"guide-g4-continuity-zeit-dauer"+q+" ist richtig. Der semantische Vergleich zur ursprünglich vollständig gelesenen Fassung zeigt ausschließlich diese Alias-Ergänzung sowie die beiden Uhrtextänderungen.","",
        "## Einzelbewertungen","",
        "Geldwerte werden in der unabhängigen Oracle in Cent gerechnet. Brüche werden auf ihren Wert und zusätzlich auf die ausdrücklich verlangte Nennerform geprüft.","",
    ]
    for item in reviewed:
        lines += [
            "### "+item["id"],"",
            "**Aufgabe:** "+item["challenge"],"",
            "**Eigene Berechnung:** "+q+item["independent_calculation"]+q+" → **"+str(item["independent_expected"])+"**.","",
            "**Akzeptierte Varianten:** "+", ".join(q+a["text"]+q for a in item["accepted_answers"])+". Alle auf Bedeutung, Einheit und verlangte Form geprüft.","",
            "**Hauptweg:** "+item["main_method"]["reason"],"",
            "**Alternative:** "+item["alternative_method"]["reason"],"",
            "**Konkrete Fehlantwortkorrektur:** "+item["response_specific_feedback"]["reason"],"",
        ]
    lines += [
        "## Grenzen","",
        "Dies ist ein fachlicher Inhaltsreview mit ausgeführter unabhängiger Python-Rechenprüfung. Er ist keine Flutter-, Widget-, Android- oder vollständige Produktabnahme. UI-/Integrationsprüfungen werden vom Parent getrennt ausgeführt. Der Reviewer hat keine Produktdatei verändert.","",
    ]
    (ROOT/"INDEPENDENT_MATH_REVIEW.md").write_text("\n".join(lines))
    print(json.dumps({"source_sha256":report["source"]["sha256"],"counts":report["counts"],"findings":[{"id":finding["id"],"status":finding["status"]}],"report":str(ROOT/"independent-review.json")},ensure_ascii=False))

if __name__ == "__main__":
    main()
