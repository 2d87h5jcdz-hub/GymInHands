"""Gera Resources/animations.json (boneco de traço por exercício) e uma prévia em PNG.

Convenções (iguais ao renderizador Swift, ExerciseAnimationView):
- Caixa 200x200, y para baixo. Chão em y=185.
- Ângulos em graus, absolutos: 0 = para baixo, 90 = para a direita (frente), 180 = para cima, -90 = esquerda.
- Vista "side": o boneco olha para a direita. Vista "front": de frente para a câmera.
- Pose: hip [x,y], torso, head (direção da cabeça; padrão = torso),
  arms [[braço, antebraço] lado A, lado B], legs [[coxa, canela] A, B].
  Na vista frontal o lado A fica à esquerda da tela e o B à direita.
"""
import json, math, sys
from PIL import Image, ImageDraw

L = dict(torso=52, neck=8, head=10, upper=28, lower=26, thigh=40, shin=40)
SHOULDER_W, HIP_W = 15, 8
GROUND = 185


def vec(a, length):
    r = math.radians(a)
    return math.sin(r) * length, math.cos(r) * length


def pose(hip, torso=180, head=None, arms=((0, 0), (0, 0)), legs=((0, 0), (0, 0)), shrug=0):
    return dict(hip=list(hip), torso=torso, head=torso if head is None else head,
                arms=[list(a) for a in arms], legs=[list(l) for l in legs], shrug=shrug)


def ang(p, q):
    return math.degrees(math.atan2(q[0] - p[0], q[1] - p[1]))


def ik(base, target, l1, l2, prefer):
    """Ângulos [segmento1, segmento2] que levam base -> target. prefer(joint) escolhe a dobra."""
    d = min(math.dist(base, target), l1 + l2 - 0.01)
    a0 = ang(base, target)
    off = math.degrees(math.acos(max(-1, min(1, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)))))
    best = None
    for a in (a0 + off, a0 - off):
        j = (base[0] + vec(a, l1)[0], base[1] + vec(a, l1)[1])
        cand = [round(a, 1), round(ang(j, target), 1)]
        if best is None or prefer(j) > prefer(best[1]):
            best = (cand, j)
    return best[0]


def leg_ik(hip, foot, knee="front"):
    pref = {"front": lambda j: j[0], "back": lambda j: -j[0], "up": lambda j: -j[1]}[knee]
    return ik(hip, foot, L["thigh"], L["shin"], pref)


def shoulder_of(hip, torso):
    dx, dy = vec(torso, L["torso"])
    return (hip[0] + dx, hip[1] + dy)


def arm_ik(shoulder, hand, elbow="back"):
    pref = {"front": lambda j: j[0], "back": lambda j: -j[0], "up": lambda j: -j[1], "down": lambda j: j[1]}[elbow]
    return ik(shoulder, hand, L["upper"], L["lower"], pref)


def sym(a):  # vista frontal: espelha o lado A para o B
    return (a, (-a[0], -a[1]))


def same(a):  # vista lateral: os dois lados iguais
    return (a, a)


A = {}


def anim(id, view, equipment, start, end, props=(), anchor=None, cues=(), up=1.0, down=2.0, alternate=False, hands=(0, 1)):
    A[id] = dict(view=view, equipment=equipment, props=[list(p) for p in props], anchor=anchor,
                 keyframes=[start, end], up=up, down=down, alternate=alternate, cues=list(cues), hands=list(hands))


def line(x1, y1, x2, y2, w=6):
    return ("line", x1, y1, x2, y2, w)


def rect(x, y, w, h):
    return ("rect", x, y, w, h, 0)


# ---------- bases ----------
STAND = dict(hip=(100, 105), legs=same((0, 0)))
STAND_F = dict(hip=(100, 105), legs=sym((4, 4)))
FLAT_BENCH = [line(30, 128, 140, 128, 8), line(45, 132, 45, 185, 4), line(125, 132, 125, 185, 4)]
SUPINE = dict(hip=(122, 119), torso=-90, legs=same((45, 0)))
INCLINE_BENCH = [line(118, 141, 150, 141, 8), line(118, 141, 80, 103, 8), line(134, 145, 134, 185, 4)]
INCLINE = dict(hip=(120, 134), torso=-135, legs=same((80, 10)))
SEAT = [line(70, 128, 125, 128, 8), line(98, 132, 98, 185, 4)]
SEATED = dict(hip=(100, 122), legs=same((85, 0)))

# ---------- peito ----------
for id, eq in [("supino-reto-barra", "barbell"), ("supino-reto-halteres", "dumbbell")]:
    anim(id, "side", eq,
         pose(**SUPINE, arms=same((65, 180))),
         pose(**SUPINE, arms=same((175, 180))),
         props=FLAT_BENCH, cues=["Desça até a linha do peito", "Quadril no banco"])
for id, eq in [("supino-inclinado-halteres", "dumbbell"), ("supino-inclinado-barra", "barbell")]:
    anim(id, "side", eq,
         pose(**INCLINE, arms=same((30, 165))),
         pose(**INCLINE, arms=same((172, 178))),
         props=INCLINE_BENCH, cues=["Cotovelos a 45–60°", "Sem travar no alto"])
anim("crucifixo-halteres", "front", "dumbbell",
     pose((100, 120), arms=sym((-100, -115))),
     pose((100, 120), arms=sym((20, 160))),
     props=[rect(80, 55, 40, 110)], cues=["Cotovelos levemente dobrados", "Abra até a linha do ombro"])
anim("crossover", "front", "cable",
     pose(**STAND_F, arms=sym((-120, -110))),
     pose(**STAND_F, arms=sym((-30, 25))),
     anchor=[[20, 30], [180, 30]], cues=["Puxe em arco", "Tronco firme"])
anim("peck-deck", "front", "machine",
     pose((100, 108), arms=sym((-95, -178)), legs=sym((-15, 0))),
     pose((100, 108), arms=sym((25, 178)), legs=sym((-15, 0))),
     props=[rect(88, 60, 24, 70)], cues=["Ombros baixos", "Volte devagar"])

# ---------- pernas ----------
anim("cadeira-abdutora", "front", "none",
     pose((100, 105), arms=sym((-10, -10)), legs=sym((-6, 0))),
     pose((100, 105), arms=sym((-10, -10)), legs=sym((-30, -8))),
     props=[rect(80, 60, 40, 66)], cues=["Costas apoiadas", "Volte sem bater as placas"])
anim("cadeira-adutora", "front", "none",
     pose((100, 105), arms=sym((-10, -10)), legs=sym((-30, -8))),
     pose((100, 105), arms=sym((-10, -10)), legs=sym((-6, 0))),
     props=[rect(80, 60, 40, 66)], cues=["Movimento controlado"])
anim("cadeira-extensora", "side", "machine",
     pose(**SEATED, torso=170, arms=same((10, 30))),
     pose(hip=(100, 122), torso=170, arms=same((10, 30)), legs=same((88, 85))),
     props=SEAT + [line(70, 128, 62, 70, 8)], cues=["Estenda sem chutar", "Quadril no banco"])
anim("mesa-flexora", "side", "machine",
     pose((100, 120), torso=-90, head=-100, arms=same((-150, -170)), legs=same((90, 90))),
     pose((100, 120), torso=-90, head=-100, arms=same((-150, -170)), legs=same((90, -150))),
     props=[line(30, 128, 140, 128, 8), line(85, 132, 85, 185, 4)], cues=["Quadril colado no banco"])
anim("leg-press", "side", "machine",
     pose((70, 140), torso=-125, legs=same((125, 205)), arms=same((40, 60))),
     pose((70, 140), torso=-125, legs=same((128, 130)), arms=same((40, 60))),
     props=[line(60, 150, 25, 100, 8), line(60, 150, 100, 150, 8)], cues=["Joelhos alinhados com os pés", "Não trave os joelhos"], up=1.0, down=2.0)
anim("agachamento-livre", "side", "barbell",
     pose((100, 106), arms=same((150, -20)), legs=same(leg_ik((100, 106), (102, 185)))),
     pose((78, 150), torso=145, arms=same((120, -40)), legs=same(leg_ik((78, 150), (102, 185)))),
     cues=["Quadril para trás", "Costas retas", "Calcanhar no chão"], up=2.0, down=1.0)
anim("agachamento-smith", "side", "barbell",
     pose((95, 106), arms=same((150, -20)), legs=same(leg_ik((95, 106), (108, 185)))),
     pose((80, 148), torso=165, arms=same((130, -40)), legs=same(leg_ik((80, 148), (108, 185)))),
     props=[line(150, 20, 150, 185, 4)], cues=["Desça até coxas paralelas"], up=2.0, down=1.0)
anim("afundo", "side", "dumbbell",
     pose((92, 112), arms=same((0, 0)), legs=(leg_ik((92, 112), (124, 185)), leg_ik((92, 112), (60, 185), "front"))),
     pose((92, 150), arms=same((0, 0)), legs=(leg_ik((92, 150), (124, 185)), leg_ik((92, 150), (60, 185), "front"))),
     cues=["Tronco ereto", "Joelho de trás quase no chão"], up=2.0, down=1.0)
anim("subida-step", "side", "dumbbell",
     pose((95, 108), arms=same((0, 0)), legs=(leg_ik((95, 108), (125, 150)), leg_ik((95, 108), (88, 185)))),
     pose((120, 72), arms=same((0, 0)), legs=(leg_ik((120, 72), (125, 150)), (15, -25))),
     props=[rect(105, 150, 50, 35)], cues=["Pé inteiro no step", "Suba com a perna da frente"])
anim("elevacao-pelvica", "side", "none",
     pose((105, 176), torso=ang((105, 176), (55, 178)), head=-90, arms=same((-80, -85)),
          legs=same(leg_ik((105, 176), (150, 185), "up"))),
     pose((112, 148), torso=ang((112, 148), (64, 170)), head=-90, arms=same((-60, -85)),
          legs=same(leg_ik((112, 148), (150, 185), "up"))),
     cues=["Contraia o glúteo no alto", "Sem arquear a lombar"])
anim("panturrilha-em-pe", "side", "none",
     pose((100, 103), arms=same((0, 0))),
     pose((100, 93), arms=same((0, 0))),
     props=[rect(85, 178, 40, 7)], cues=["Suba o máximo", "Desça alongando"])

# ---------- ombros ----------
anim("elevacao-lateral", "front", "dumbbell",
     pose(**STAND_F, arms=sym((-12, -10))),
     pose(**STAND_F, arms=sym((-88, -85))),
     cues=["Até a altura dos ombros", "Sem impulso"])
anim("elevacao-frontal", "side", "dumbbell",
     pose(**STAND, arms=same((5, 5))),
     pose(**STAND, arms=same((88, 90))),
     cues=["Até a altura dos ombros", "Corpo parado"])
anim("desenvolvimento-halteres", "front", "dumbbell",
     pose((100, 108), arms=sym((-100, -172)), legs=sym((-15, 0))),
     pose((100, 108), arms=sym((-165, -176)), legs=sym((-15, 0))),
     props=[rect(84, 55, 32, 70)], cues=["Lombar apoiada", "Não bata os halteres"])
anim("encolhimento", "front", "dumbbell",
     pose(**STAND_F, arms=sym((-5, 0))),
     pose(**STAND_F, arms=sym((-5, 0)), shrug=7),
     cues=["Ombros em direção às orelhas"])

# ---------- braços ----------
anim("triceps-pulley", "side", "cable",
     pose(**STAND, torso=170, arms=same((5, 95))),
     pose(**STAND, torso=170, arms=same((5, 5))),
     anchor=[[150, 15]], cues=["Cotovelos colados", "Estenda tudo"])
anim("triceps-frances", "side", "dumbbell",
     pose(**SEATED, arms=same((175, -10))),
     pose(**SEATED, arms=same((175, 178))),
     props=SEAT, cues=["Cotovelos apontando para cima"])
anim("triceps-testa", "side", "barbell",
     pose(**SUPINE, arms=same((160, -100))),
     pose(**SUPINE, arms=same((160, 170))),
     props=FLAT_BENCH, cues=["Cotovelos parados"])
anim("rosca-alternada", "side", "dumbbell",
     pose(**STAND, arms=((0, 5), (0, 5))),
     pose(**STAND, arms=((0, 150), (0, 5))),
     cues=["Cotovelo colado", "Gire a palma para cima"], alternate=True)
anim("rosca-direta-barra", "side", "barbell",
     pose(**STAND, arms=same((0, 5))),
     pose(**STAND, arms=same((5, 150))),
     cues=["Cotovelos parados", "Sem jogar o tronco"])
anim("rosca-martelo", "side", "dumbbell",
     pose(**STAND, arms=same((0, 5))),
     pose(**STAND, arms=same((5, 150))),
     cues=["Pegada neutra"])

# ---------- costas ----------
anim("puxada-frente-aberta", "front", "barbell",
     pose((100, 108), arms=sym((-160, -172)), legs=sym((-15, 0))),
     pose((100, 108), arms=sym((-105, 172)), legs=sym((-15, 0))),
     props=[rect(70, 108, 60, 8)], anchor=[[100, 5]], cues=["Barra até o peito", "Escápulas juntas"])
anim("puxada-triangulo", "side", "cable",
     pose((100, 122), torso=170, arms=same((165, 175)), legs=same((85, 0))),
     pose((100, 122), torso=170, arms=same((15, 140)), legs=same((85, 0))),
     props=SEAT, anchor=[[110, 5]], cues=["Puxe com as costas"])
_RU_HIP = (78, 100)
_RU_SH = shoulder_of(_RU_HIP, 100)
anim("remada-unilateral", "side", "dumbbell",
     pose(_RU_HIP, torso=100, head=95, arms=((0, 0), arm_ik(_RU_SH, (150, 130), "back")),
          legs=(leg_ik(_RU_HIP, (74, 185)), leg_ik(_RU_HIP, (150, 130), "front"))),
     pose(_RU_HIP, torso=100, head=95, arms=((-65, 15), arm_ik(_RU_SH, (150, 130), "back")),
          legs=(leg_ik(_RU_HIP, (74, 185)), leg_ik(_RU_HIP, (150, 130), "front"))),
     props=[rect(95, 132, 75, 8), line(165, 140, 165, 185, 4)], cues=["Cotovelo rente ao corpo", "Tronco sem girar"], hands=(0,))
anim("remada-baixa", "side", "cable",
     pose((80, 140), torso=180, arms=same((90, 90)), legs=same((80, 100))),
     pose((80, 140), torso=185, arms=same((-20, 85)), legs=same((80, 100))),
     anchor=[[185, 160]], props=[line(40, 148, 120, 148, 8)], cues=["Coluna ereta", "Junte as escápulas"])
anim("remada-curvada", "side", "barbell",
     pose((90, 108), torso=135, arms=same((0, 0)), legs=same((25, -10))),
     pose((90, 108), torso=135, arms=same((-70, 10)), legs=same((25, -10))),
     cues=["Costas retas", "Barra até o abdômen"])

# ---------- abdômen ----------
anim("abdominal-supra", "side", "none",
     pose((100, 178), torso=-90, head=-90, arms=same((-150, 30)), legs=same(leg_ik((100, 178), (150, 185), "up"))),
     pose((100, 178), torso=-118, head=-118, arms=same((-170, 20)), legs=same(leg_ik((100, 178), (150, 185), "up"))),
     cues=["Tire só as escápulas do chão", "Não puxe o pescoço"])
anim("elevacao-pernas", "side", "none",
     pose((100, 178), torso=-90, head=-90, arms=same((-80, -80)), legs=same((95, 95))),
     pose((100, 178), torso=-90, head=-90, arms=same((-80, -80)), legs=same((175, 175))),
     cues=["Lombar no chão", "Desça devagar"])
anim("prancha", "side", "none",
     pose((105, 163), torso=-78, head=-80, arms=same((0, -90)), legs=same((75, 75))),
     pose((105, 161), torso=-78, head=-80, arms=same((0, -90)), legs=same((75, 75))),
     cues=["Corpo reto", "Abdômen contraído"], up=2.0, down=2.0)


# ---------- prévia ----------
def joints(p, view):
    hx, hy = p["hip"]
    dx, dy = vec(p["torso"], L["torso"])
    sh = (hx + dx, hy + dy)
    nx, ny = vec(p["head"], L["neck"] + L["head"])
    head = (sh[0] + nx, sh[1] + ny)
    out = dict(hip=(hx, hy), shoulder=sh, head=head, arms=[], legs=[])
    for i, (u, lo) in enumerate(p["arms"]):
        off = (-SHOULDER_W if i == 0 else SHOULDER_W) if view == "front" else 0
        s = (sh[0] + off, sh[1] - p.get("shrug", 0))
        e = (s[0] + vec(u, L["upper"])[0], s[1] + vec(u, L["upper"])[1])
        h = (e[0] + vec(lo, L["lower"])[0], e[1] + vec(lo, L["lower"])[1])
        out["arms"].append((s, e, h))
    for i, (t, s_) in enumerate(p["legs"]):
        off = (-HIP_W if i == 0 else HIP_W) if view == "front" else 0
        hp = (hx + off, hy)
        k = (hp[0] + vec(t, L["thigh"])[0], hp[1] + vec(t, L["thigh"])[1])
        f = (k[0] + vec(s_, L["shin"])[0], k[1] + vec(s_, L["shin"])[1])
        out["legs"].append((hp, k, f))
    return out


def lerp_pose(a, b, t):
    def m(x, y): return x + (y - x) * t
    return dict(hip=[m(a["hip"][0], b["hip"][0]), m(a["hip"][1], b["hip"][1])],
                torso=m(a["torso"], b["torso"]), head=m(a["head"], b["head"]), shrug=m(a.get("shrug", 0), b.get("shrug", 0)),
                arms=[[m(x, y) for x, y in zip(p, q)] for p, q in zip(a["arms"], b["arms"])],
                legs=[[m(x, y) for x, y in zip(p, q)] for p, q in zip(a["legs"], b["legs"])])


def draw(d, ox, oy, spec, p, s=1.0):
    P = lambda x, y: (ox + x * s, oy + y * s)
    d.line([P(0, GROUND), P(200, GROUND)], fill=(200, 200, 200), width=2)
    for kind, a, b, c, e, w in spec["props"]:
        if kind == "line":
            d.line([P(a, b), P(c, e)], fill=(170, 170, 170), width=int(w * s))
        else:
            d.rectangle([P(a, b), P(a + c, b + e)], fill=(215, 215, 215))
    J = joints(p, spec["view"])
    hands = [J["arms"][i][2] for i in spec["hands"]]
    if spec["equipment"] in ("cable", "barbell") and spec["anchor"]:
        for i, h in enumerate(hands):
            an = spec["anchor"][min(i, len(spec["anchor"]) - 1)]
            d.line([P(*an), P(*h)], fill=(120, 120, 120), width=1)
    far = 1 if spec["view"] == "side" else None
    col = (66, 133, 244)
    farcol = (150, 185, 245)
    for i, (hp, k, f) in enumerate(J["legs"]):
        c = farcol if i == far else col
        d.line([P(*hp), P(*k), P(*f)], fill=c, width=int(8 * s), joint="curve")
    for i, (sh, e, h) in enumerate(J["arms"]):
        if i == far:
            d.line([P(*sh), P(*e), P(*h)], fill=farcol, width=int(7 * s), joint="curve")
    d.line([P(*J["hip"]), P(*J["shoulder"])], fill=col, width=int(10 * s))
    hx, hy = J["head"]
    r = L["head"] * s
    hxp, hyp = P(hx, hy)
    d.ellipse([hxp - r, hyp - r, hxp + r, hyp + r], fill=col)
    for i, (sh, e, h) in enumerate(J["arms"]):
        if i != far:
            d.line([P(*sh), P(*e), P(*h)], fill=col, width=int(7 * s), joint="curve")
    eq = spec["equipment"]
    if eq == "dumbbell":
        for h in hands:
            x, y = P(*h)
            d.ellipse([x - 6 * s, y - 6 * s, x + 6 * s, y + 6 * s], fill=(60, 60, 60))
    elif eq == "barbell":
        if spec["view"] == "front":
            (x1, y1), (x2, y2) = P(*hands[0]), P(*hands[1])
            d.line([(x1 - 25 * s, y1), (x2 + 25 * s, y2)], fill=(60, 60, 60), width=int(4 * s))
            for x, y in [(x1 - 22 * s, y1), (x2 + 22 * s, y2)]:
                d.rectangle([x - 3 * s, y - 14 * s, x + 3 * s, y + 14 * s], fill=(60, 60, 60))
        else:
            x, y = P(*hands[0])
            d.ellipse([x - 14 * s, y - 14 * s, x + 14 * s, y + 14 * s], outline=(60, 60, 60), width=int(4 * s))


def preview(path):
    ids = list(A)
    cols, cell = 6, 200
    rows = math.ceil(len(ids) / cols)
    img = Image.new("RGB", (cols * cell * 2, rows * (cell + 20)), "white")
    d = ImageDraw.Draw(img)
    for n, id in enumerate(ids):
        spec = A[id]
        k0, k1 = spec["keyframes"]
        ox, oy = (n % cols) * cell * 2, (n // cols) * (cell + 20)
        draw(d, ox, oy + 15, spec, k0, 0.95)
        draw(d, ox + cell, oy + 15, spec, k1, 0.95)
        d.text((ox + 4, oy + 2), id, fill="black")
    img.save(path)


if __name__ == "__main__":
    out = {}
    for id, spec in A.items():
        spec = dict(spec)
        spec["props"] = [dict(kind=k, a=a, b=b, c=c, d=e, w=w) for k, a, b, c, e, w in spec["props"]]
        out[id] = spec
    json.dump(out, open(sys.argv[1], "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    preview(sys.argv[2])
    print(len(out), "animações")
