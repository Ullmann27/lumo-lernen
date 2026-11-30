from pathlib import Path
import json,re,hashlib
BASE=Path('/workspace/scratch/a419059a55eb/workshop-continuity-20261130')
SOURCE=BASE/'source/lib/features/learning/lab/learning_workshop_continuity_guides.dart'
STRUCTURED=BASE/'math-review/all-guides-authored.json'
OUTPUT=Path('/workspace/scratch/a419059a55eb/math-independent-review-20261130/v2')
OUTPUT.mkdir(parents=True,exist_ok=True)
source=SOURCE.read_text()
match=re.search(r'const _continuityMathGuides = <WorkshopGuide>(\[.*\]);\s*$',source,re.S)
if not match:raise RuntimeError('Exact guide-list declaration not found')
data=match.group(1)
pattern=re.compile(r'\s+|//[^\n]*|"(?:\\.|[^"\\])*"|[A-Za-z_]\w*|\d+|[\[\]():,]')
tokens=[];offset=0
while offset<len(data):
    token=pattern.match(data,offset)
    if not token:raise RuntimeError('Unsupported Dart token at '+str(offset))
    raw=token.group()
    if not raw.isspace() and not raw.startswith('//'):tokens.append(raw)
    offset=token.end()
position=0
def take(expected=None):
    global position
    if position>=len(tokens):raise RuntimeError('Unexpected end')
    token=tokens[position];position+=1
    if expected is not None and token!=expected:raise RuntimeError('Expected '+expected+' got '+token)
    return token
def value():
    global position
    token=take()
    if token=='[':
        result=[]
        while tokens[position]!=']':
            result.append(value())
            if tokens[position]!=']':take(',')
        take(']');return result
    if token.startswith('"'):
        if '$' in token:raise RuntimeError('Dart interpolation requires manual source inspection')
        return json.loads(token)
    if token.isdecimal():return int(token)
    if token not in ['WorkshopGuide','WorkshopStep','WorkshopResponseHint']:raise RuntimeError('Unexpected constructor '+token)
    kind=token;take('(');named={};args=[]
    while tokens[position]!=')':
        if position+1<len(tokens) and re.fullmatch('[A-Za-z_]\\w*',tokens[position]) and tokens[position+1]==':':
            name=take();take(':')
            if name in named:raise RuntimeError('Duplicate field '+name)
            named[name]=value()
        else:args.append(value())
        if tokens[position]!=')':take(',')
    take(')')
    if kind=='WorkshopStep':
        if named or len(args)!=3:raise RuntimeError('Unexpected step signature')
        return dict(zip(['title','text','model'],args))
    if args:raise RuntimeError('Unexpected positional arguments')
    return named
parsed=value()
if position!=len(tokens):raise RuntimeError('Trailing tokens')
expected=json.loads(STRUCTURED.read_text())
if parsed!=expected:
    for a,b in zip(parsed,expected):
        if a!=b:raise RuntimeError('Source/JSON mismatch '+str((a.get('id'),b.get('id'))))
    raise RuntimeError('Source/JSON length mismatch')
receipt={'scope':'Independent Dart-literal/source-to-structured-data equality only; no mathematical quality assertion.',
         'source':str(SOURCE),'source_sha256':hashlib.sha256(SOURCE.read_bytes()).hexdigest(),
         'structured_sha256':hashlib.sha256(STRUCTURED.read_bytes()).hexdigest(),'guide_count':len(parsed),
         'all_fields_equal':True,'ids':[x['id'] for x in parsed]}
(OUTPUT/'source-data-equality.json').write_text(json.dumps(receipt,indent=2,ensure_ascii=False)+'\n')
(OUTPUT/'parsed-guides.json').write_text(json.dumps(parsed,indent=2,ensure_ascii=False)+'\n')
print(json.dumps(receipt,ensure_ascii=False))
