"""Independent rational timing oracle, fixture validation and geometric probes."""
from collections import Counter
import csv
from fractions import Fraction as F
from itertools import permutations, product
from pathlib import Path
import random

HERE = Path(__file__).resolve().parent
GATES = [[0, 0, -2, 0, 2], [1, 2, -1, 2, 3], [2, 4, -2, 4, 2]]
RATES = (30, 60, 144)
NAMES = ('dock', 'base', 'chase', 'brake')


def need(ok, why):
    if not ok:
        raise ValueError(why)


def same(value, expected, tag):
    """Fail at the first changed component. Do not dump an entire recording."""
    if type(value) is not type(expected):
        raise ValueError(f'{tag} type {type(value).__name__}, need {type(expected).__name__}')
    if isinstance(expected, list):
        need(len(expected) == len(value), f'{tag} length {len(value)}, need {len(expected)}')
        for index, (got, want) in enumerate(zip(value, expected)):
            same(got, want, f'{tag}[{index}]')
    elif isinstance(expected, dict):
        need(value.keys() == expected.keys(), f'{tag} unexpected or missing fields')
        for key, item in expected.items():
            same(value[key], item, f'{tag}.{key}')
    elif value != expected:
        raise ValueError(f'{tag} got {str(value)[:90]}, need {str(expected)[:90]}')


def triplet(value):
    whole, residual = divmod(F(value), 1)
    return [whole, residual.numerator, residual.denominator]


def read_stamp(t):
    whole, top, bottom = t
    return F(whole) + F(top, bottom)


def vertical(p, q):
    """Grid oracle specialized to x=0,2,4. No determinant math."""
    x0, y0 = p
    x1, y1 = q
    if x1 <= x0:
        return []
    result = []
    for idx, x, y_min, _, y_max in GATES:
        when = F(x-x0, x1-x0)
        if 0 < when <= 1 and y_min <= y0 + when*(y1-y0) <= y_max:
            result.append([idx, when.numerator, when.denominator])
    return result


def crossings(p, q, gates):
    """Alternative reference: signed distances, then bounding box of the hit."""
    x0, y0 = p
    x1, y1 = q
    hits = []
    for idx, ax, ay, bx, by in gates:
        norm_x, norm_y = by-ay, ax-bx
        a = (x0-ax)*norm_x + (y0-ay)*norm_y
        b = (x1-ax)*norm_x + (y1-ay)*norm_y
        if a < 0 <= b:
            t = F(-a, b-a)
            x = x0 + (x1-x0)*t
            y = y0 + (y1-y0)*t
            if min(ax,bx) <= x <= max(ax,bx) and min(ay,by) <= y <= max(ay,by):
                hits.append((t,idx))
    return [[idx,t.numerator,t.denominator] for t,idx in sorted(hits)]


def tally(events, idx, progress):
    for gate,n,d in events:
        if gate == len(progress):
            progress.append(triplet(idx + F(n,d)))


def cases():
    paths = []
    for points in (
        [(5,0),(-1,0)], [(-1,-2),(5,-2)], [(-1,0),(0,0),(1,0),(2,0),(4,0)],
        [(-1,-2),(5,-2),(1,0),(5,0)], [(0,0),(0,0),(0,2),(5,2)],
        [(-1,2),(0,2),(1,3),(2,3),(4,2)], [(1,2),(5,2)], [(2,-6),(2,7)],
        [(-1,3),(5,3)], [(-2,-2),(0,-2),(-2,-2),(2,-2),(2,-1),(3,2)],
    ):
        paths.append(dict(gates=list(reversed(GATES)),points=points))
    # Co-located and degenerate sensors, diagonal finite segments, and exact endpoints.
    paths.append(dict(gates=[[1,0,-7,0,7],[2,1,0,1,0],[0,0,-5,0,4]],points=[(-5,0),(4,0)]))
    for a,b in [(3,4),(-7,2),(0,17),(0,-9),(-5,-12),(137,24)]:
        def rotate(x,y):
            return [a*x-b*y+813, b*x+a*y-256]
        beams = [[i,*rotate(x,y),*rotate(u,v)] for i,x,y,u,v in GATES]
        for y in (-2,-1,0,2,3):
            points = [rotate(-3,y),rotate(5,y),rotate(0,y),rotate(4,0)]
            paths.append(dict(gates=beams[1:]+beams[:1],points=points))
    rng = random.Random(712029)
    for _ in range(256):
        pts = [(rng.randint(-220,220),rng.randint(-210,210)) for _ in range(4)]
        gates = [[i,*[rng.randint(-190,190) for _ in range(4)]] for i in range(3)]
        rng.shuffle(gates)
        paths.append(dict(gates=gates,points=pts))
    # Large translated or nearly parallel segments in the published domain.
    # A wrapped signed 32-bit determinant invents intersections on the
    # first two cases even though the movement or gate is far too short.
    paths.extend([
        dict(gates=[[0,108749,-10000,108749,10000]],points=[(-106000,0),(-105000,0)]),
        dict(gates=[[0,1,-104749,1,-104737]],points=[(0,110000),(20000,110000)]),
        dict(gates=[[0,249999,-15000,249999,15000]],points=[(249000,-15),(250000,-15)]),
        dict(gates=[[0,-35000,-35001,35000,35001]],points=[(-35001,-35000),(35001,35000)]),
    ])
    pairs = [
        [[51,9,11],[51,4,5]], [[51,4,5],[51,9,11]], [[2,1,2],[2,1,2]],
        [[17990,12222223,24444447],[17990,12222222,24444445]],
        [[17120,0,1],[17119,99,100]], [[0,0,1],[17999,1,3]],
    ]
    for _ in range(64):
        d, e = rng.randint(2,25000000), rng.randint(2,25000000)
        t = rng.randint(0,17998)
        pairs.append([triplet(t+F(rng.randrange(d),d)),triplet(t+rng.randrange(2)+F(rng.randrange(e),e))])
    with (HERE/'fixtures/straight.csv').open(encoding='utf-8',newline='') as f:
        rows = list(csv.DictReader(f))
    need(len(rows)==22,'straight.csv requires 22 inputs')
    controls = []
    for n, row in enumerate(rows,20):
        text = row['controls']
        need(int(row['accelerate'])==n and text=='A'*n+'B'*6+'A'*(114-n),f'straight.csv n={n}')
        controls.append(text)
    laps = {name:[] for name in NAMES}
    with (HERE/'fixtures/laps.csv').open(encoding='utf-8',newline='') as f:
        for row in csv.DictReader(f):
            a = laps[row['route']]
            first,count,mask = (int(row[k]) for k in ('first_tick','count','mask'))
            need(first==len(a) and 0<count<=18000 and 0<=mask<=31,'laps.csv gap or invalid row')
            a.extend([mask]*count)
    same(list(map(len,laps.values())),[466,1092,1039,1080],'laps.csv lengths')
    return dict(paths=paths, pairs=pairs, inputs=controls, laps=laps)


def grid_test(data):
    cells = list(product(range(-2,7),range(-4,5)))
    hist = Counter()
    ends = 0
    need(len(data)==6561,'grid must contain every ordered pair')
    for (p,q), events in zip(product(cells, repeat=2), data):
        expected = vertical(p,q)
        same(events,expected,f'{p} -> {q}')
        hist[len(expected)] += 1
        ends += any(n==d for _,n,d in expected)
    total = [hist[i] for i in range(4)]
    same(total,[4743,1140,514,164],'event counts')
    need(ends==540,'end-on-beam count')
    return f'6561 exact events lists, buckets={total}, multi={total[2]+total[3]}, end hits={ends}'


def order_test(observed):
    same(sorted(item[0] for item in observed),[list(v) for v in permutations(range(3))],'orders')
    for order,events,splits in observed:
        same(events,[[0,1,6],[1,1,2],[2,5,6]],f'order {order}')
        same(splits,[[0,1,6],[0,1,2],[0,5,6]],f'progress {order}')
    return 'six scene-tree orders, A@1/6 B@1/2 C@5/6'


def edge_test(probes,observed):
    need(len(probes)==len(observed),'missing geometry cases')
    for i,(case,value) in enumerate(zip(probes,observed)):
        legs,progress = [],[]
        for j,(p,q) in enumerate(zip(case['points'],case['points'][1:])):
            events = crossings(p,q,case['gates'])
            legs.append(events)
            tally(events,j,progress)
        same(value,[legs,progress],f'path {i}')
    same([len(observed[i][1]) for i in range(4)],[0,1,3,3],'reverse, miss, boundary, recovery')
    return f'{len(probes)} paths including reverse, miss, repair, shared endpoints, ties, rotated gates'


def pace(n, rate):
    """Construct a speed profile independently, then integrate positions and sensors."""
    speed = list(range(1,12)) + [11]*(n-11) + [10,9,8,7,6,5] + [6,7,8,9,10,11] + [11]*(108-n)
    moves = [1]*n + [2]*6 + [1]*(114-n)
    states = [[-475,0,0,0,0,0,0,0]]
    progress = []
    for i,v in enumerate(speed):
        x = states[-1][0]
        tally(vertical((x,0),(x+v,0)),i,progress)
        states.append([x+v,0,0,v,0,0,len(progress),0])
    frames = [i*60//rate for i in range(1,rate*2+1)]
    return dict(version='tideline.strip/1',moves=moves,states=states,splits=progress,samples=frames)


def finish_test(data):
    a,b = (data['fps'][1]['runs'][j]['splits'] for j in (-2,-1))
    need(len(a)==len(b)==3,'missing splits at 60 Hz')
    same(a[-1],[51,9,11],'n40')
    same(b[-1],[51,4,5],'n41')
    diff = (read_stamp(a[-1])-read_stamp(b[-1]))/60
    need(diff==F(1,3300),'title margin')
    same(data['comparisons'][:2],[[1,[0,1,55]],[-1,[0,1,55]]],'order and gap')
    return '570/11 vs 259/5 ticks, winner=41, difference=1/55 tick = 1/3300 s'


def schedule_test(probes,data):
    same([r['rate'] for r in data['fps']],list(RATES),'rates')
    for rate,block in zip(RATES,data['fps']):
        expected = [pace(n,rate) for n in range(20,42)]
        same(block['runs'],expected,f'fps={rate}')
        ranking = sorted(range(22),key=lambda j: read_stamp(expected[j]['splits'][-1]))
        same(block['order'],ranking,f'fps={rate} stable rank')
    pairs = []
    for x,y in probes['pairs']:
        a,b = read_stamp(x),read_stamp(y)
        pairs.append([(a>b)-(a<b),triplet(abs(a-b))])
    same(data['comparisons'],pairs,'compare/gap')
    return f'66 tapes, 7920 steps, stable rankings at 30/60/144 Hz, {len(pairs)} comparisons'


def live_test(rate, observed):
    samples = observed['samples']
    need(len(samples)>1 and abs(len(samples)-2*rate)<=2,f'{rate} unexpected callback count')
    need(samples[-1]==120 and all(0<=j-i<=3 for i,j in zip([0]+samples,samples)),'callback cadence')
    target = [dict(pace(i,rate),samples=[]) for i in range(20,42)]
    same(observed['runs'],target,f'{rate} live')
    return f'{rate} Hz, {len(samples)} presentation calls, 120 physics calls, 22 exact tapes'
