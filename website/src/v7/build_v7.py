#!/usr/bin/env python3
"""Reproducibly append V7 to the verified standalone V6; preserve all original bytes."""
import argparse, hashlib, json
from pathlib import Path
BASE_SHA='71295a170827909d8fee485e9b29bf4d501af04cbba90131ddf322715e633d6a'
def build(base:Path,out:Path):
    p=Path(__file__).parent
    original=base.read_bytes()
    if hashlib.sha256(original).hexdigest()!=BASE_SHA: raise ValueError('Incorrect V6 source hash')
    catalog=json.loads((p/'catalog.json').read_text(encoding='utf-8'))
    assert all(len(e)==12 and len(set(e[8:11]))==3 for e in catalog)
    assert len({e[0] for e in catalog})==len(catalog)
    js=(p/'v7.js').read_text(encoding='utf-8')
    assert js.count('__CATALOG_JSON__')==1
    js=js.replace('__CATALOG_JSON__',json.dumps(catalog,ensure_ascii=False,separators=(',',':')).replace('</','<\\/'))
    css=(p/'v7.css').read_text(encoding='utf-8')
    head=b'</head>'; anchor=b'\nrender();\n</script></body></html>'
    if original.count(head)!=1 or original.count(anchor)!=1: raise ValueError('Unexpected V6 layout')
    style=('<!-- LUMO V7 additive layer -->\n<style id="lumo-v7">\n'+css+'</style>\n').encode()
    script=('\n'+js+'\n').encode()
    data=original.replace(head,style+head).replace(anchor,script+anchor)
    assert data.replace(style,b'',1).replace(script,b'',1)==original
    out.write_bytes(data)
    print(f'{out}: {len(data)} bytes; SHA256 {hashlib.sha256(data).hexdigest()}; {len(catalog)} entries')
if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('base',type=Path);ap.add_argument('output',type=Path);a=ap.parse_args();build(a.base,a.output)
