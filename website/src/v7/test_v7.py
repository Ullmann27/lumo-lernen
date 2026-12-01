import json, sys, re
from pathlib import Path
from playwright.sync_api import sync_playwright
root=Path(__file__).parent
html=Path(sys.argv[1]).read_text()
entries=json.loads((root/'catalog.json').read_text())
report={}
with sync_playwright() as p:
  browser=p.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
  for w,h in [(412,850),(841,810),(1280,800),(360,780)]:
    page=browser.new_page(viewport={'width':w,'height':h},reduced_motion='reduce')
    errors=[]; requests=[]
    page.on('pageerror',lambda e: errors.append(str(e)))
    page.on('request',lambda r: requests.append(r.url) if r.url.startswith(('http://','https://')) else None)
    page.route('http://**/*',lambda r:r.abort());page.route('https://**/*',lambda r:r.abort())
    page.set_content(html,wait_until='domcontentloaded');page.wait_for_timeout(200)
    assert page.evaluate('window.__lumoV7.catalogCount')==len(entries),errors
    def go(route,selector):
      page.evaluate('(r)=>{location.hash=r}',route)
      page.locator(selector).first.wait_for(timeout=4000)
      page.wait_for_timeout(40)
      assert page.evaluate('document.documentElement.scrollWidth <= innerWidth+2'),f'overflow {route} {w}'
    go('wissenswelt','#v7-result-count')
    assert page.locator('#v7-result-count').inner_text()=='46 von 46 Einträgen'
    page.locator('#v7-search').fill('zzzzxyz'); assert page.locator('#v7-result-count').inner_text()=='0 von 46 Einträgen'
    page.locator('#v7-search').fill('');page.locator('#v7-category').select_option('Bäume');assert page.locator('#v7-result-count').inner_text()=='7 von 46 Einträgen'
    page.locator('#v7-category').select_option('all')
    page.locator('[data-v7="compare"]').click(); assert 'Fichte und Tanne vergleichen' in page.locator('#v7-knowledge-detail').inner_text()
    page.locator('[data-v7="compare-animal"]').click(); assert 'Fisch und Säugetier vergleichen' in page.locator('#v7-knowledge-detail').inner_text()
    for i,e in enumerate(entries if w==412 else entries[:2]):
      page.locator(f'[data-v7-entry="{e[0]}"]').first.click();
      assert page.locator('#v7-entry-title').inner_text()==e[2]
      if i==0:
        page.locator('[data-v7-answer]').filter(has_text=e[9]).click();assert 'Noch nicht' in page.locator('#v7-entry-feedback').inner_text()
      page.locator('[data-v7-answer]').filter(has_text=re.compile('^'+re.escape(e[8])+'$')).click()
      assert 'Richtig' in page.locator('#v7-entry-feedback').inner_text()
      assert page.locator('[data-v7-answer]:disabled').count()==3
    assert page.locator('#v7-mission-score').inner_text().startswith(('46' if w==412 else '2')+' von')
    page.locator('[data-v7="mission-reset"]').click();assert page.locator('#v7-mission-score').inner_text().startswith('0 von')
    go('lernatelier','#v7-model-title')
    for mode,answers in [('math',['2','5','15']),('syllable',['Son','nen','blu','me']),('plant',['root','water','seed']),('geometry',['2','12','24'])]:
      page.locator(f'[data-v7-model="{mode}"]').click()
      page.locator('[data-v7="model-hint"]').click();assert page.locator('#v7-model-feedback').inner_text()
      for ans in answers:page.locator(f'[data-v7-action="{ans}"]').click()
      assert 'Geschafft' in page.locator('#v7-model-feedback').inner_text(),mode
      if mode=='geometry':assert page.locator('#v7-model svg rect').first.get_attribute('height')=='160'
    go('kartgarage','#v7-kart-select');assert page.locator('#v7-kart-select option').count()==12
    page.locator('#v7-kart-select').select_option('gecko_velo'); assert page.locator('#v7-kart-title').inner_text().startswith('Gecko Velo')
    assert [int(x) for x in page.locator('#v7-kart-stats meter').evaluate_all('(xs)=>xs.map(x=>x.value)')]==[7,7,5,8,5]
    page.locator('#v7-kart-other').select_option('comet'); assert 'Handling: 8 / 6 (+2)' in page.locator('#v7-kart-compare').inner_text()
    page.locator('[data-v7="kart-right"]').click();assert page.locator('#v7-kart-show').evaluate("el=>el.style.getPropertyValue('--v7-angle')")=='15deg'
    page.locator('[data-v7="motion"]').click();assert page.locator('[data-v7-page]').get_attribute('data-motion')=='off'
    go('start','a[href="#wissenswelt"]'); assert page.locator('a[href="#wissenswelt"]').count()>0
    routes=page.evaluate('Object.keys(pages)');
    for r in routes:
      page.evaluate('(r)=>{location.hash=r}',r);page.wait_for_timeout(40)
      assert page.evaluate('currentRoute()')==r
    assert not errors,errors
    assert not requests,requests
    report[str(w)]={'routes':len(routes),'catalog_quizzes':len(entries) if w==412 else 2,'models':4,'kart_count':12,'js_errors':errors,'external_requests':requests}
    page.close()
  browser.close()
print(json.dumps(report,indent=2,ensure_ascii=False))
