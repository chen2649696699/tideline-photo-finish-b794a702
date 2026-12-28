"""Rebuild original course control points and the integer steering table (stdlib)."""
from pathlib import Path
from math import ceil, hypot, tau, pi, sin, atan2
import sys

# (x0,y0) = (0,0) for both courses. Each row gives cubic handles and the next knot.
# The first open strip has plenty of runoff for learning to recover a missed gate.
DOCK = [
    (490, 0, 710, 0, 1080, 0),
    (1570, 0, 1710, -420, 2230, -420),
    (2630, -420, 2960, -420, 3440, -420),
]
BAY = [
    (480, 0, 780, 0, 1120, 0),
    (1780, 0, 2230, -350, 2230, -1020),
    (2230, -1630, 1800, -1930, 1260, -1930),
    (760, -1930, 670, -1630, 190, -1630),
    (-530, -1630, -510, -2660, -1320, -2660),
    (-1960, -2660, -2200, -2180, -2560, -1630),
    (-2900, -1110, -2500, -650, -1960, -790),
    (-940, -1050, -1340, 0, -430, 0),
    (-290, 0, -100, 0, 0, 0),
]


def sample(p):
    points = [(0, 0)]
    for x, y, u, v, a, b in p:
        px, py = points[-1]
        span = hypot(x-px,y-py) + hypot(x-u,y-v) + hypot(a-u,b-v)
        n = ceil(span / 8.0)
        for i in range(1, n+1):
            t, z = i/n, 1-i/n
            points.append(tuple(z**3*c + 3*z*z*t*d + 3*z*t*t*e + t**3*f
                                for c,d,e,f in ((px,x,u,a),(py,y,v,b))))
    out = [points[0]]
    rest = 0.0
    for (a,b),(c,d) in zip(points,points[1:]):
        h = hypot(c-a,d-b)
        if h+rest >= 15.0:
            t = (15.0-rest)/h
            out.append((round(a+(c-a)*t),round(b+(d-b)*t)))
            rest -= 15.0
        rest += h
    if rest < 5.0:
        out.pop()
    out.append(points[-1])
    return out


def one_curve(p, targets):
    road = sample(p)
    loop = road[0] == road[-1]
    if loop:
        road.pop()
    gates = []
    for s in targets:
        i = round(len(road)*s) % len(road)
        x, y = road[i]
        a,b = road[i-5]
        c,d = road[(i+5)%len(road)]
        heading = atan2(d-b, c-a)
        dx,dy = round(-sin(heading)*171), round(sin(heading+pi/2)*171)
        gates.append([i,x-dx,y-dy,x+dx,y+dy,round(heading * 4096 / tau)%4096])
    return road,gates


def bake(out):
    out.mkdir(parents=True, exist_ok=True)
    text = ['# Baked by design/bake.py. Units are world pixels and 1/4096 turns.',
            'extends RefCounted', '']
    def table(key, items):
        text.append('const '+key+' = [')
        for i in range(0,len(items),8):
            text.append('    '+', '.join(map(str,items[i:i+8]))+',')
        text.extend([']',''])
    table('SINE',[round(sin(i*tau/4096)*16384) for i in range(1025)])
    for key,curve,target in [
        ('DOCK',DOCK,[0.17,0.46,0.70,0.91]),
        ('BAY',BAY,[0.084,0.168,0.254,0.343,0.431,0.507,0.587,0.675,0.760,0.842,0.914,1.0]),
    ]:
        road, gates = one_curve(curve, target)
        table(key, [list(v) for v in road])
        table(key+'_GATES',gates)
        print(key,len(road),'samples',len(gates),'gates')
    (out/'layout.gd').write_bytes(('\n'.join(text)).encode('utf-8'))


if __name__ == '__main__':
    if len(sys.argv)!=2:
        raise SystemExit('usage: python3 design/bake.py OUTPUT_DIRECTORY')
    bake(Path(sys.argv[1]))
