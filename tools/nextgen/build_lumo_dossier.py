#!/usr/bin/env python3
"""Build the complete LUMO production dossier from versioned reports and real captures."""
from __future__ import annotations
import argparse
from html import escape
from pathlib import Path
import re
import textwrap
from reportlab.lib import colors
from reportlab.lib.enums import TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (
    BaseDocTemplate, Frame, Image, KeepTogether, PageBreak, PageTemplate,
    Paragraph, Spacer, Table, TableStyle,
)
from reportlab.platypus.tableofcontents import TableOfContents

NAVY = colors.HexColor("#092641")
TEAL = colors.HexColor("#087f8c")
INK = colors.HexColor("#20354a")
MUTED = colors.HexColor("#546779")
PALE = colors.HexColor("#edf5f8")
GOLD = colors.HexColor("#f6bc42")
PAGE_W, PAGE_H = A4
LEFT, RIGHT, TOP, BOTTOM = 43, 43, 49, 46
CONTENT_W = PAGE_W - LEFT - RIGHT

def register_fonts() -> None:
    root = Path("/usr/share/fonts/truetype/open-sans")
    for name, file in [
        ("Lumo", "OpenSans-Regular.ttf"),
        ("Lumo-Bold", "OpenSans-Bold.ttf"),
        ("Lumo-Italic", "OpenSans-Italic.ttf"),
        ("Lumo-BoldItalic", "OpenSans-BoldItalic.ttf"),
    ]:
        pdfmetrics.registerFont(TTFont(name, str(root/file)))
    pdfmetrics.registerFontFamily("Lumo", normal="Lumo", bold="Lumo-Bold",
                                 italic="Lumo-Italic", boldItalic="Lumo-BoldItalic")

def make_styles():
    s = getSampleStyleSheet()
    s.add(ParagraphStyle("LBody", fontName="Lumo", fontSize=9.2, leading=13.4,
                        textColor=INK, spaceAfter=7, splitLongWords=True))
    s.add(ParagraphStyle("LH1", fontName="Lumo-Bold", fontSize=21, leading=26,
                        textColor=NAVY, spaceBefore=8, spaceAfter=16,
                        keepWithNext=True))
    s.add(ParagraphStyle("LH2", fontName="Lumo-Bold", fontSize=13.6, leading=18,
                        textColor=TEAL, spaceBefore=14, spaceAfter=7,
                        keepWithNext=True))
    s.add(ParagraphStyle("LH3", fontName="Lumo-Bold", fontSize=10.8, leading=15,
                        textColor=NAVY, spaceBefore=10, spaceAfter=6,
                        keepWithNext=True))
    s.add(ParagraphStyle("LCell", fontName="Lumo", fontSize=7.6, leading=10.3,
                        textColor=INK, spaceAfter=1, splitLongWords=True))
    s.add(ParagraphStyle("LCellHead", parent=s["LCell"], fontName="Lumo-Bold",
                        textColor=colors.white))
    s.add(ParagraphStyle("LCaption", fontName="Lumo", fontSize=8.2, leading=11.6,
                        textColor=MUTED, spaceAfter=8))
    s.add(ParagraphStyle("LCode", fontName="Lumo", fontSize=7.2, leading=10.1,
                        textColor=INK, leftIndent=9, rightIndent=9,
                        backColor=PALE, spaceAfter=8, splitLongWords=True))
    s.add(ParagraphStyle("LCover", fontName="Lumo-Bold", fontSize=34, leading=40,
                        textColor=NAVY, spaceAfter=22))
    s.add(ParagraphStyle("LCoverSub", fontName="Lumo", fontSize=16, leading=23,
                        textColor=TEAL, spaceAfter=18))
    s.add(ParagraphStyle("LToc0", fontName="Lumo-Bold", fontSize=10.5, leading=15,
                        textColor=NAVY, leftIndent=0, firstLineIndent=0, spaceBefore=7))
    s.add(ParagraphStyle("LToc1", fontName="Lumo", fontSize=8.6, leading=12,
                        textColor=INK, leftIndent=12, firstLineIndent=0, spaceBefore=1))
    return s

def inline(raw: str) -> str:
    raw = raw.replace("\u2011", "-").replace("\u2013", "-").replace("\u2014", "-")
    raw = raw.replace("\u2192", " -> ").replace("\u2194", " <-> ")
    stash: list[str] = []
    def preserve(value: str) -> str:
        stash.append(value)
        return f"ZXHTMLTOKEN{len(stash)-1}ZX"
    raw = re.sub(r"\\?\[([^\]]+)\]\((https?://[^\s)]+)\)",
                 lambda m: preserve('<link href="'+escape(m.group(2), quote=True)+'" color="#087f8c">'+escape(m.group(1))+"</link>"), raw)
    raw = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", lambda m: m.group(1)+" ("+m.group(2)+")", raw)
    raw = escape(raw)
    raw = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", raw)
    raw = re.sub(r"`([^`]+)`", r'<font color="#075e70">\1</font>', raw)
    for index, value in enumerate(stash):
        raw = raw.replace(f"ZXHTMLTOKEN{index}ZX", value)
    return raw

class Dossier(BaseDocTemplate):
    def __init__(self, filename: str, styles):
        super().__init__(filename, pagesize=A4, leftMargin=LEFT, rightMargin=RIGHT,
                         topMargin=TOP, bottomMargin=BOTTOM,
                         title="LUMO Next Generation - Gesamtrefresh und Produktionsdossier",
                         author="LUMO Projektarbeit für Heinz Ullmann",
                         pageCompression=1, allowSplitting=1)
        self.styles = styles
        self.heading_count = 0
        frame = Frame(LEFT, BOTTOM, CONTENT_W, PAGE_H-TOP-BOTTOM, id="content",
                      leftPadding=0, rightPadding=0, topPadding=0, bottomPadding=0)
        self.addPageTemplates(PageTemplate(id="Main", frames=frame, onPage=self.page_chrome))

    def beforeDocument(self):
        self.heading_count = 0

    def page_chrome(self, canvas, doc):
        canvas.saveState()
        canvas.setFillColor(TEAL)
        canvas.rect(0, PAGE_H-9, PAGE_W, 9, fill=1, stroke=0)
        canvas.setFont("Lumo-Bold", 8)
        canvas.setFillColor(NAVY)
        canvas.drawString(LEFT, PAGE_H-30, "LUMO  /  NEXT GENERATION")
        canvas.setFont("Lumo", 7.3)
        canvas.setFillColor(MUTED)
        canvas.drawRightString(PAGE_W-RIGHT, PAGE_H-30, "29. NOVEMBER 2026")
        canvas.setStrokeColor(colors.HexColor("#d7e3e9"))
        canvas.line(LEFT, 34, PAGE_W-RIGHT, 34)
        canvas.setFont("Lumo", 7)
        canvas.drawString(LEFT, 21, "Implementierung, Nachweise und beauftragte Serienproduktion")
        canvas.drawRightString(PAGE_W-RIGHT, 21, str(doc.page))
        canvas.restoreState()

    def afterFlowable(self, flowable):
        if isinstance(flowable, Paragraph) and flowable.style.name in ("LH1", "LH2"):
            level = 0 if flowable.style.name == "LH1" else 1
            title = flowable.getPlainText()
            key = f"heading-{self.heading_count}"
            self.heading_count += 1
            self.canv.bookmarkPage(key)
            self.canv.addOutlineEntry(title, key, level, closed=(level==1))
            self.notify("TOCEntry", (level, title, self.page, key))

def table_widths(headers: list[str]) -> list[float]:
    count = len(headers)
    if headers == ["Suite", "Tests", "Ergebnis", "Protokoll"]:
        return [CONTENT_W * value for value in [.30, .08, .12, .50]]
    if headers[1:] == ["Klasse 1", "Klasse 2", "Klasse 3", "Klasse 4"]:
        return [CONTENT_W * value for value in [.18, .205, .205, .205, .205]]
    if count == 5 and headers[-1] == "Verbleibender Abschlussauftrag":
        return [CONTENT_W * value for value in [.06, .18, .18, .29, .29]]
    if count == 5 and headers[-1] == "Priorität nach Abgleich":
        return [CONTENT_W * value for value in [.06, .21, .25, .32, .16]]
    if count == 5 and headers[0] == "Design-ID":
        return [CONTENT_W * value for value in [.20, .14, .22, .24, .20]]
    if count == 2: return [CONTENT_W*.28, CONTENT_W*.72]
    if count == 3: return [CONTENT_W*.23, CONTENT_W*.33, CONTENT_W*.44]
    if count == 4: return [CONTENT_W*.12, CONTENT_W*.24, CONTENT_W*.34, CONTENT_W*.30]
    if count == 5: return [CONTENT_W*.08, CONTENT_W*.18, CONTENT_W*.34, CONTENT_W*.27, CONTENT_W*.13]
    return [CONTENT_W/count]*count

def markdown(text: str, styles) -> list:
    result: list = []
    lines = text.splitlines()
    index = 0
    while index < len(lines):
        line = lines[index].strip()
        if not line or re.fullmatch(r"[-*_]{3,}", line):
            index += 1
            continue
        if line.startswith("```"):
            code = []
            index += 1
            while index < len(lines) and not lines[index].strip().startswith("```"):
                code.extend(textwrap.wrap(lines[index], width=100,
                                          break_long_words=True, replace_whitespace=False) or [" "])
                index += 1
            result.append(Paragraph("<br/>".join(escape(v).replace("  ", "&#160;&#160;") for v in code), styles["LCode"]))
            index += 1
            continue
        if line.startswith("|"):
            rows = []
            while index < len(lines) and lines[index].strip().startswith("|"):
                row = lines[index].strip().strip("|").split("|")
                if not all(re.fullmatch(r"\s*:?-+:?\s*", value) for value in row):
                    rows.append([value.strip() for value in row])
                index += 1
            count = max(len(row) for row in rows)
            cells = [[Paragraph(inline(cell), styles["LCellHead" if ri==0 else "LCell"])
                      for cell in row+[""]*(count-len(row))] for ri,row in enumerate(rows)]
            t = Table(cells, colWidths=table_widths(rows[0]+[""]*(count-len(rows[0]))), repeatRows=1, hAlign="LEFT",
                      spaceBefore=5, spaceAfter=11)
            t.setStyle(TableStyle([
                ("BACKGROUND", (0,0), (-1,0), NAVY),
                ("ROWBACKGROUNDS", (0,1), (-1,-1), [colors.white, PALE]),
                ("VALIGN", (0,0), (-1,-1), "TOP"),
                ("LEFTPADDING", (0,0), (-1,-1), 6),
                ("RIGHTPADDING", (0,0), (-1,-1), 6),
                ("TOPPADDING", (0,0), (-1,-1), 5),
                ("BOTTOMPADDING", (0,0), (-1,-1), 5),
                ("LINEBELOW", (0,0), (-1,0), .8, TEAL),
                ("LINEBELOW", (0,1), (-1,-1), .25, colors.HexColor("#d4e1e7")),
            ]))
            result.append(t)
            continue
        heading = re.match(r"^(#{1,6})\s+(.*)", line)
        if heading:
            level = len(heading.group(1))
            result.append(Paragraph(inline(heading.group(2)), styles["LH1" if level==1 else "LH2" if level==2 else "LH3"]))
            index += 1
            continue
        if re.match(r"^[-*]\s+", line) or re.match(r"^\d+[.)]\s+", line):
            result.append(Paragraph(inline(line), styles["LBody"]))
            index += 1
            continue
        group = [line]
        index += 1
        while index < len(lines):
            other = lines[index].strip()
            if not other or other.startswith(("#", "|", "```", "- ", "* ")) or re.match(r"^\d+[.)]\s+", other):
                break
            group.append(other)
            index += 1
        result.append(Paragraph(inline(" ".join(group)), styles["LBody"]))
    return result

def figure(path: Path, caption: str, styles, max_height: float = 565) -> list:
    if not path.exists():
        raise FileNotFoundError(f"Evidence image missing: {path}")
    width, height = ImageReader(str(path)).getSize()
    ratio = min(CONTENT_W/width, max_height/height)
    return [Image(str(path), width=width*ratio, height=height*ratio),
            Spacer(1, 9), Paragraph(inline(caption), styles["LCaption"])]

def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--workspace", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    register_fonts()
    styles = make_styles()
    flutter = args.workspace/"lumo-lernen/docs/nextgen_refresh_20261129"
    godot = args.workspace/"lumo-godot/docs/nextgen_refresh_20261129"
    evidence = args.workspace/"deliverables/renderer_evidence"
    if not evidence.is_dir():
        evidence = args.workspace/"renderer_evidence"
    story: list = [
        Spacer(1, 36),
        Paragraph("LUMO<br/>NEXT GENERATION", styles["LCover"]),
        Paragraph("Gesamtrefresh, geprüfte Umsetzung<br/>und vollständiger Produktionsplan", styles["LCoverSub"]),
        Paragraph("Lernen · Lernwerkstatt · Baby Lumo · Kart · Spielwelt", styles["LBody"]),
        Spacer(1, 12),
        Paragraph("Dieses Dossier enthält die vollständigen Fachkonzepte und Aufgabenpakete sowie die tatsächlich implementierten Erweiterungen. Jede Abnahme bleibt an ihren Quellstand gebunden. Produktionspläne und Pilotmodelle werden als solche gekennzeichnet.", styles["LBody"]),
        Spacer(1, 18),
    ]
    hero = godot/"evidence/sternenretter-source-preview.png"
    story += figure(hero, "Eigene Blender-Produktion: Sternenretter, drei reale LODs. Produktionspilot; noch kein auswählbares Rennfahrzeug.", styles, 260)
    story.append(PageBreak())
    story.append(Paragraph("Inhalt", styles["LH1"]))
    toc = TableOfContents()
    toc.levelStyles = [styles["LToc0"], styles["LToc1"]]
    story.append(toc)
    story.append(PageBreak())
    files = [
        flutter/"VALIDATION.md",
        flutter/"ANDROID_TOUR_2102_DIAGNOSIS.md",
        flutter/"IMPORT_CLEANUP_2104.md",
        flutter/"MASTERPLAN.md",
        flutter/"LEARNING_WORKSHOP.md",
        flutter/"WORKSHOP_INTERACTIVE_MODELS.md",
        flutter/"AUDIO_RECOVERY_WIP.md",
        flutter/"BABY_LUMO_AUDIO_UX_REVIEW.md",
        godot/"KART_GAMES_PRODUCTION.md",
        godot/"FLEET_MATERIAL_INVENTORY.md",
        godot/"FLEET_LOD_REVIEW.md",
        args.workspace/"lumo-godot/art/nextgen_refresh_20261129/README.md",
        godot/"STERNENRETTER_PILOT.md",
        godot/"PILOT_QA_REVIEW.md",
        godot/"evidence/renderer-status.md",
        flutter/"DELIVERY_COVERAGE.md",
    ]
    for path in files:
        if not path.exists():
            raise FileNotFoundError(f"Complete report section missing: {path}")
        story += markdown(path.read_text(), styles)
        story.append(PageBreak())
    story.append(Paragraph("Originale Bildnachweise", styles["LH1"]))
    story.append(Paragraph("Die folgenden Abbildungen stammen aus dem Flutter-Widgetbaum, aus tatsächlichen Godot-Rendererläufen oder aus der gekennzeichneten Blender-Produktion. Keine Abbildung behauptet eine physische Fold7-Aufnahme.", styles["LBody"]))
    figure_items = [
        (flutter/"evidence/workshop-phone.png", "Suchbarer Lernwerkstatt-Einstieg auf logischer Telefonfläche."),
        (flutter/"evidence/workshop-fold-open-guide.png", "Eine verfasste lokale Erklärstation auf breiter Fläche; vorhandene Folgeübungen bleiben verknüpft."),
        (flutter/"evidence/workshop-model-clock-phone.png", "Interaktive Uhr: Minutenwahl, mitwandernder Stundenzeiger und Digitalanzeige teilen denselben Zeitwert."),
        (flutter/"evidence/workshop-model-division-fold.png", "Echte Verteilhandlung: zwölf Steine in drei Gruppen zu je vier."),
        (flutter/"evidence/baby-phone.png", "Originaler Baby Lumo im aktuellen Gesprächseinstieg; technischer Elternbereich ist eingeklappt."),
        (flutter/"evidence/baby-fold.png", "Breite Begleiteransicht mit den tatsächlich vorhandenen Profil-/Gesprächsoptionen."),
        (evidence/"material/captures/comet_before.png", "Comet-Außenhülle, ursprüngliches Material. Kamera und Licht entsprechen dem folgenden Vergleichsbild."),
        (evidence/"material/captures/comet_factory_finish.png", "Comet-Außenhülle mit geprüftem Materialadapter. Streifen und Farben erhalten; die Abbildung umfasst noch keine vollständige PBR-Neuproduktion."),
        (evidence/"garage-final/after/garage-kart-1280x720.png", "Vollständige vorhandene 3D-Garage auf dem final geprüften Quellenstand."),
        (evidence/"garage-final/after/werkstatt-412x915.png", "Tuning-Werkstatt nach korrigierter logischer Skalierung der Wertebalken."),
        (evidence/"fleet-before/captures/boru_rally_lod0_front_three_quarter.png", "Vollständiger Flottenaudit: Boru Rally vor der LOD-Korrektur, ursprüngliche Nahansicht auf a67345d7."),
        (evidence/"fleet-before/captures/boru_rally_lod1_front_three_quarter.png", "Derselbe Produktionsstand und Fahrer: LOD1 wechselt sichtbar auf eine andere Karosserie. Vergrößerte Diagnoseansicht aus dem echten Renderer."),
        (evidence/"sternenretter-final/captures/sternenretter_lod0.png", "Tatsächlicher Godot-Import des geometrisch korrigierten Sternenretter-Piloten."),
        (evidence/"sternenretter-final/captures/sternenretter_lod2.png", "Derselbe Pilot in seiner fernsten, tatsächlich reduzierten Detailstufe."),
    ]
    for index, (path, caption) in enumerate(figure_items):
        if index:
            story.append(PageBreak())
        story += figure(path, caption, styles)
    story.append(PageBreak())
    story.append(Paragraph("Fortsetzung und reproduzierbare Lieferung", styles["LH1"]))
    handoff = args.workspace/"lumo-lernen/docs/44_integration/SESSION_HANDOFF.md"
    story += markdown(handoff.read_text().replace("# LUMO NextGen – Sitzungsübergabe", "## Sitzungsübergabe"), styles)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    doc = Dossier(str(args.output), styles)
    doc.multiBuild(story)
    print(f"Created {args.output} ({args.output.stat().st_size} bytes)")

if __name__ == "__main__":
    main()
