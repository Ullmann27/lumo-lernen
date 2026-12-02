"""Build the private family preview from both verified original V7 editions."""
from pathlib import Path
from tempfile import TemporaryDirectory
import hashlib
import json
import re
import sys

HERE = Path(__file__).resolve().parent
SITE = HERE.parents[1]
sys.path.insert(0, str(SITE / "src/v6"))
sys.path.insert(0, str(SITE / "src/v7"))
sys.path.insert(0, str(SITE / "src/v7/extensions"))
from restore_v6 import restore as restore_v6
from build_v7 import build as build_v7
from restore_visual_tutor import restore as restore_tutor


def section(source, start, end):
    return source[source.index(start):source.index(end, source.index(start) + len(start))]


def source(name):
    return (HERE / name).read_text(encoding="utf-8")


def build():
    with TemporaryDirectory() as temp:
        base = Path(temp) / "V6.html"
        canonical = Path(temp) / "V7.html"
        visual = Path(temp) / "V7(1).html"
        restore_v6(base)
        build_v7(base, canonical)
        restore_tutor(base, visual)
        if hashlib.sha256(canonical.read_bytes()).hexdigest() != "f252f774fca8d7b2531b743def29ca4250b424cd95caeea3542f15ea1f483dac":
            raise ValueError("Unexpected archival V7")
        v6 = base.read_text()
        v7 = canonical.read_text()
        tutor = visual.read_text()

    head = section(v7, "<!doctype", "</head>")
    head = re.sub(r'<meta name="(?:generator|description)"[^>]+>', '', head)
    shell = section(v6, '<body>', '<footer')
    assets = section(v6, '<script>const ASSET_MAP', 'const routes=')
    # Retain original exercises and event handlers in their own lexical scopes.
    demos = (
        section(v6, 'const A=k=>ASSET_MAP', 'const B={') +
        section(v6, 'const svg={', '/* ---------- Fächer:') +
        section(v6, 'const demos={', 'const subjectSection=') +
        section(v6, 'const reduce=()', 'window.__lumoV4=') +
        'return demos;'
    )
    compass = (
        section(v6, 'const entries=[\n', 'const quick=') +
        section(v6, 'const evidence=', 'const tutor=') +
        source('compass.js') +
        section(v6, 'function planData(', 'window.__lumoV6=') +
        'window.__lumoV6 = { tasks, makePlan: planData, guideCount: guideRows.length };'
    )
    compass = compass.replace("if(val('description').length<10)", "if(String(d.get('description') || '').trim().length<10)")
    compass = compass.replace("Website-Vorschau · App in aktiver Weiterentwicklung", "Interne Familienvorschau")
    visual_js = section(tutor, '/* V7 additions */', '\nrender();')
    # The original experiment and the canonical catalogue both used #wissenswelt.
    # Give the experiment its own deep link and action namespace.
    visual_js = visual_js.replace("const lab='wissenswelt'", "const lab='wissenslabor'")
    visual_js = visual_js.replace("data-v7-action", "data-lab-action").replace("v7Action:action", "labAction:action")
    visual_js = visual_js.replace("window.__lumoV7=", "window.__lumoVisualTutor=")
    visual_js = section(visual_js, '/* V7 additions */', "for(const r of ['start'") + section(visual_js, 'const dots=', 'decorate();\n})();') + 'decorate();\n})();'
    visual_js = visual_js.replace(section(visual_js, 'const labPromo=', 'const kartPromo='), '')
    visual_js = visual_js.replace("const shape=", "window.labKart = kartPromo;\nconst shape=")
    visual_css = section(tutor, '<style id="lumo-v7-css">', '</style>') + '</style>'
    # Namespace the extension's generic tile grid so the original catalogue keeps its grid.
    visual_css = visual_css.replace('.v7-grid', '.lab-grid')
    visual_js = visual_js.replace('class="v7-grid"', 'class="lab-grid"')
    catalog = section(v7, '/* LUMO V7 —', '\nrender();')
    catalog = section(catalog, '/* LUMO V7 —', 'const old=pages.start;') + catalog[catalog.index('// Session state:'):]
    catalog = catalog.replace(section(catalog, 'const newHome=', 'const header7='), '')
    catalog = catalog.replace('<h2>${t}</h2>', '<h1>${t}</h1>')
    catalog = catalog.replace('des aktuellen Fahrzeugkatalogs', 'aus dem archivierten Kart-Katalog')
    catalog = catalog.replace('aus dem Godot-Quellcode', 'der V7-Vorschau')
    caption = SITE / 'dist/medien/lumo.vtt'
    caption.parent.mkdir(parents=True, exist_ok=True)
    subtitle = source('lumo.vtt')
    if caption.exists() and caption.read_text(encoding='utf-8') != subtitle:
        raise ValueError('Captions in the media package differ from the versioned film transcript')
    if not caption.exists():
        caption.write_text(subtitle, encoding='utf-8')
    caption_text = json.dumps(subtitle, ensure_ascii=False).replace('<', '\\u003c')
    html = '\n'.join([
        head, visual_css, '<style>', source('familie.css'), '</style></head>',
        shell, source('footer.html'), assets, source('router.js'),
        'const subjectDemos = (() => {', demos, '})();',
        '(() => {', compass, '})();', visual_js, catalog,
        f'const localCaptions = {caption_text};', source('pages.js'),
        'render();\n</script></body></html>\n',
    ])
    out = SITE / 'dist/LUMO-Website-V7.html'
    out.parent.mkdir(exist_ok=True)
    out.write_text(html, encoding="utf-8")
    print(f"{out}: {out.stat().st_size} bytes, SHA256 {hashlib.sha256(out.read_bytes()).hexdigest()}")


if __name__ == "__main__":
    build()
