"""Port fiel do FuzzyMatcher + WorkoutSheetParser (Swift) só para validar a lógica."""
import json, re, sys, unicodedata

cat = json.load(open(sys.argv[1], encoding="utf-8"))
STOP = {"com","de","da","do","no","na","pela","pelo","a","o","e","em","para","os","as"}
ABBR = {"hbc":"halteres","hlt":"halteres","halt":"halteres","halter":"halteres","hbt":"halteres","cad":"cadeira","abt":"aberta",
 "alt":"alternada","alter":"alternada","unil":"unilateral","uni":"unilateral","inc":"inclinado","incl":"inclinado","dec":"declinado",
 "tri":"triceps","bi":"biceps","bic":"biceps","abd":"abdominal","elev":"elevacao","desenv":"desenvolvimento","dev":"desenvolvimento",
 "pux":"puxada","rem":"remada","ext":"extensora","flex":"flexora","agach":"agachamento","pant":"panturrilha","stp":"step","45":"inclinado",
 "pp":"pegada pronada","cross":"cross","crucif":"crucifixo"}

def fold(s): return ''.join(c for c in unicodedata.normalize('NFD', s) if unicodedata.category(c) != 'Mn').lower()
def tokens(s): return [t for t in re.sub(r'[^0-9a-z]', ' ', fold(s)).split() if t not in STOP]
FK = sorted(k for k in ABBR if len(k) >= 3 and k.isalpha())
def fz(t):
    if 3 <= len(t) <= 4 and t.isalpha():
        f = sorted({ABBR[k] for k in FK if len(k) == len(t) and lev(t, k) == 1})
        return f[0] if len(f) == 1 else None
def expand(ts): return [w for t in ts for w in (ABBR.get(t) or fz(t) or t).split()]
def lev(a, b):
    if not a: return len(b)
    if not b: return len(a)
    prev = list(range(len(b)+1))
    for i in range(1, len(a)+1):
        cur = [i] + [0]*len(b)
        for j in range(1, len(b)+1):
            cur[j] = min(prev[j]+1, cur[j-1]+1, prev[j-1] + (a[i-1] != b[j-1]))
        prev = cur
    return prev[-1]
def sim(a, b):
    if a == b: return 1
    s, l = (a, b) if len(a) <= len(b) else (b, a)
    if len(s) >= 3 and l.startswith(s): return 0.85
    return 1 - lev(a, b) / max(len(a), len(b))
INDEX = [(e["id"], expand(tokens(a))) for e in cat for a in [e["name"]] + e["aliases"]]
def score(inp, al):
    best = lambda t, L: (lambda s: s if s >= 0.6 else 0)(max(sim(t, x) for x in L))
    return 0.7*sum(best(t, inp) for t in al)/len(al) + 0.3*sum(best(t, al) for t in inp)/len(inp)
def match(text):
    inp = [t for t in expand(tokens(text)) if not t.isdigit()]
    if not inp: return None, 0
    bid, bs = None, 0
    for i, al in INDEX:
        s = score(inp, al)
        if s > bs: bid, bs = i, s
    return (bid if bs >= 0.4 else None), round(bs, 2)

SERIES = r'(?<![a-z0-9])([0-9sz])\s*[x×\*k]\s*([0-9lizosdbg|]{1,2})(?![a-z])(?:\s*[+/]\s*([0-9lizosdbg|]{1,2}))?'
MINUTES = r'(\d{1,3})\s*(?:[\'’´`"]|min)'
CARDIO = {"aerobico","esteira","bike","bicicleta","eliptico","transport","escada","corrida","caminhada","aquecimento","cardio"}
fix = lambda s: s.translate(str.maketrans("li|ozdsbg", "1110225 69".replace(" ","")))

title, blocks = None, []
for line in open(sys.argv[2], encoding="utf-8").read().splitlines():
    line = line.strip()
    if not line: continue
    f = fold(line)
    timed = re.search(MINUTES, f) and not re.search(SERIES, f) and len([t for t in tokens(f) if any(c.isalpha() for c in t) and t != 'min']) <= 2
    if timed or any(t in CARDIO or (len(t) >= 5 and sim(t, "aerobico") >= 0.6) for t in tokens(f)):
        m = re.search(MINUTES, f) or re.search(r'(\d{1,3})', f); blocks.append(("CARDIO", m and int(m.group(1)))); continue
    body, sets, reps = f, None, []
    m = re.search(SERIES, f)
    if m:
        sets = int(fix(m.group(1))); reps = [int(fix(g)) for g in m.groups()[1:] if g]
        body = f[:m.start()] + " " + f[m.end():]
    body = re.sub(r'\s[tf#]\s', ' + ', f' {body} ')
    parts = [p.strip(" .,;:") for p in re.split(r'[+&]', body)]
    parts = [p for p in parts if sum(c.isalpha() for c in p) >= 3]
    items = [(p,) + match(p) for p in parts]
    strong = any(c >= 0.5 for _, _, c in items)
    if title is None and not blocks and sets is None and not strong and 1 <= len(tokens(f)) <= 3 and not any(c.isdigit() for c in f):
        title = line.title(); continue
    if not items: continue
    blocks.append((sets, reps, items))

print("Título:", title)
for b in blocks: print(b)
