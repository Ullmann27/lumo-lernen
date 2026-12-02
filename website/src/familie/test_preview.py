"""Exercise the actual private media package and all family routes using local Chromium."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import hashlib
import json
from pathlib import Path
from threading import Thread
from urllib.parse import urlparse
from playwright.sync_api import sync_playwright

SITE = Path(__file__).resolve().parents[2]
DIST = SITE / "dist"
HTML = DIST / "LUMO-Website-V7.html"
SIZES = [(320, 740), (360, 800), (390, 844), (540, 720), (840, 960), (1360, 900)]
REJECT = ['[PFLICHT', 'Platzhalter', 'Zahlungspflichtig bestellen', 'CloudFront', 'jetzt kaufen', '.apk']


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def visit(page, route):
    page.evaluate('(route) => location.hash = route', route)
    page.wait_for_function('(route) => current === route', arg=route)


def all_routes(page):
    routes = page.evaluate('Object.keys(pages)')
    checked_links = 0
    for route in routes:
        visit(page, route)
        assert page.locator('main h1').count() == 1, route
        assert page.title().endswith('Interne Vorschau'), route
        assert page.evaluate('document.documentElement.scrollWidth <= innerWidth + 1'), route
        assert page.locator('#checkout-form,#withdraw-form,iframe,video[src],track[src]').count() == 0, route
        visible_text = page.locator('body').inner_text().lower()
        assert not any(word.lower() in visible_text for word in REJECT), route
        hrefs = page.locator('a[href]').evaluate_all('(links) => links.map(a=>a.getAttribute("href"))')
        for href in hrefs:
            assert href in ('#content', 'https://ies.ed.gov/ncee/wwc/PracticeGuide/1','https://ris.bka.gv.at/GeltendeFassung.wxe?Abfrage=Bundesnormen&Gesetzesnummer=10009275') or (href[0] == '#' and href[1:] in routes), (route, href)
        checked_links += len(hrefs)
        assert page.locator('img:not([alt]), button:not([aria-label]):empty').count() == 0, route
        assert not page.locator('[src^="assets/"]').count(), route
    return {'routes': len(routes), 'link_targets_checked': checked_links}


def tutor(page):
    visit(page, 'nachhilfe')
    tasks = page.evaluate('window.__lumoV6.tasks')
    count = 0
    for subject, rows in tasks.items():
        page.locator('#v6-subject').select_option(subject)
        for question, choices, answer, hints, explanation in rows:
            assert page.locator('.v6-question').inner_text() == question
            assert page.locator('.v7-visual figcaption').inner_text()
            page.locator('[data-v6-action=hint]').click()
            assert page.locator('#v6-explanation').inner_text() == hints[0]
            page.locator('[data-v6-answer]').nth((answer + 1) % len(choices)).click()
            assert 'Noch nicht' in page.locator('#v6-explanation').inner_text()
            page.locator('[data-v6-answer]').nth(answer).click()
            assert explanation in page.locator('#v6-explanation').inner_text()
            page.locator('[data-v6-action=next]').click()
            count += 1
    assert count == 15
    page.locator('[data-v6-action=read]').click()
    assert page.locator('#v6-speech-state').inner_text()
    page.locator('[data-v6-action=stop]').click()
    return count


def interactions(page):
    visit(page, 'fach-mathe')
    for _ in range(3): page.locator('[data-next]').click()
    page.locator('[data-v="15"]').click()
    assert '15' in page.locator('.d-help').inner_text()
    for route, sequence in [('deutsch', ['[data-i="0"]','[data-i="1"]','[data-i="2"]','[data-i="3"]']),
                            ('englisch',['[data-w=cat]']), ('logik',['[data-s=sq]']),
                            ('sach',['[data-pick=Bach]','[data-pick=Wald]','[data-pick=Bach]','[data-pick=Wald]'])]:
        visit(page,'fach-' + route)
        for sel in sequence: page.locator(sel).click()
        assert page.locator('.d-help').inner_text()
        page.locator('[data-restart]').click()
    visit(page,'fach-englisch')
    page.locator('[data-subject-tutor]').click()
    assert page.locator('#v6-subject').input_value() == 'Englisch'
    visit(page,'lernrhythmus')
    page.locator('select[name=duration]').select_option('10')
    page.locator('#v6-plan button').click()
    assert '10 Minuten' in page.locator('#v6-plan-result').inner_text()
    visit(page,'anleitung')
    assert page.locator('.v6-guide details').count() == 10
    visit(page,'feedback')
    page.locator('[name=description]').fill('Die zweite Lernkarte ist gut lesbar.')
    page.locator('[name=safe]').check()
    page.locator('[type=submit]').click()
    assert 'Die zweite Lernkarte' in page.locator('#v6-report').input_value()
    with page.expect_download() as downloaded: page.locator('[data-v6-action=download]').click()
    assert downloaded.value.suggested_filename == 'LUMO-Feedback.txt'
    assert 'Die zweite Lernkarte' in Path(downloaded.value.path()).read_text()
    visit(page,'hilfe')
    page.locator('#help-search').fill('lokal')
    assert 'passende' in page.locator('#help-count').inner_text()
    visit(page,'kauf')
    prices = page.locator('main').inner_text()
    for expected in ['0 €','5,90','3,90','59','ab Beginn','einem Android-Gerät','Laufzeitende']:
        assert expected in prices, expected
    visit(page,'wissenslabor')
    for phase in ['ice','liquid','vapor']:
        page.locator(f'[data-v7-value={phase}]').click()
        assert page.locator('.v7-water').get_attribute('data-phase') == phase
    for value, word in [('circle',''),('triangle','Richtig'),('reset','Betrachte')]:
        page.locator(f'[data-v7-value={value}]').click()
        assert word in page.locator('[data-v7-pattern]').inner_text()
    page.locator('[data-lab-action=motion]').click()
    assert page.locator('[data-lab-action=motion]').get_attribute('aria-pressed') == 'true'
    visit(page,'spielen')
    for value in ['garage','race','tracks']:
        page.locator(f'[data-v7-value={value}]').click()
        assert page.locator(f'[data-v7-value={value}]').get_attribute('aria-pressed') == 'true'


def keyboard(page):
    page.reload()
    page.keyboard.press('Tab')
    assert page.locator(':focus').get_attribute('id') == 'skip-content'
    page.keyboard.press('Enter')
    assert page.locator(':focus').get_attribute('id') == 'content'
    if page.locator('#menu-toggle').is_visible():
        page.locator('#menu-toggle').focus()
        page.keyboard.press('Enter')
        assert page.locator('#menu-toggle').get_attribute('aria-expanded') == 'true'
        page.keyboard.press('Escape')
        assert page.locator(':focus').get_attribute('id') == 'menu-toggle'
        assert page.locator('#menu-toggle').get_attribute('aria-expanded') == 'false'
    visit(page, 'nachhilfe')
    page.locator('[data-v6-action=hint]').focus()
    page.keyboard.press('Space')
    assert 'Wie viele fehlen' in page.locator('#v6-explanation').inner_text()


def playback(page):
    visit(page, 'start')
    for key, path in [('vorschau','lumo-vorschau.mp4'),('original','original.mp4')]:
        page.locator(f'[data-film={key}]').click()
        page.wait_for_function('document.querySelector("video").currentTime > .1 && !document.querySelector("video").paused')
        assert page.locator('video').get_attribute('src') == 'medien/' + path
        if key == 'vorschau':
            page.wait_for_function('document.querySelector("video").textTracks[0]?.cues?.length === 5')
            assert 'Verteile die Steine' in page.evaluate('document.querySelector("video").textTracks[0].cues[1].text')
        page.locator('video').evaluate('v => v.pause()')


def run():
    report = {'html_sha256': hashlib.sha256(HTML.read_bytes()).hexdigest(), 'viewports': {}}
    with ThreadingHTTPServer(('127.0.0.1',0),partial(QuietHandler,directory=str(DIST))) as server, sync_playwright() as pw:
        Thread(target=server.serve_forever, daemon=True).start()
        origin = f'http://127.0.0.1:{server.server_port}'
        browser = pw.chromium.launch(executable_path='/usr/bin/chromium', args=['--no-sandbox'])
        report['chromium'] = browser.version
        for w,h in SIZES:
            page = browser.new_page(viewport={'width':w,'height':h},reduced_motion='reduce')
            errors, external, media = [], [], []
            page.on('pageerror', lambda e: errors.append(str(e)))
            def route_request(route):
                url = route.request.url
                if url.startswith(('http:', 'https:')) and not url.startswith(origin + '/'):
                    external.append(url); route.abort(); return
                if '/medien/' in url: media.append(urlparse(url).path)
                route.continue_()
            page.route('**/*', route_request)
            page.goto(origin + '/' + HTML.name)
            result = all_routes(page)
            keyboard(page)
            assert page.locator('.v7-visual').evaluate("e => getComputedStyle(e).animationName") == 'none'
            if w == 390:
                result['tutor_tasks'] = tutor(page)
                interactions(page)
                result['interactions'] = ['5 subject demos and creative route','tutor subject handoff','planner','10 guide topics','feedback draft and downloaded bytes','FAQ search','price terms','3 water phases','pattern response and reset','motion toggle','3 kart concepts']
            assert not media, media
            result['automatic_media_requests'] = len(media)
            if w in [390,1360]:
                playback(page)
                assert set(media) == {'/medien/lumo-vorschau.mp4','/medien/lumo.vtt','/medien/original.mp4'}, media
                result['video'] = 'both played; 5 German cues loaded on primary'
            assert not errors and not external, (errors,external)
            result.update(js_errors=errors, external_requests=external, keyboard=True, reduced_motion=True)
            report['viewports'][f'{w}x{h}'] = result
            page.close()
        browser.close()
        server.shutdown()
    print(json.dumps(report,indent=2,ensure_ascii=False))


if __name__ == '__main__':
    run()
