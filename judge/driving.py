"""Rebuild reference runs from the fixed input tape and public integer geometry."""
from bisect import bisect_left
from hashlib import sha256
import json
import re

from .oracle import crossings, need, read_stamp, same, tally


def layout(project):
    s = (project/'assets/layout.gd').read_text(encoding='utf-8')
    sections = {}
    for name, entries in re.findall(r'const ([A-Z_]+) = \[\n(.*?)\n\]',s,re.S):
        sections[name] = json.loads('['+entries.strip().rstrip(',')+']')
    need(set(sections)=={'DOCK','BAY','DOCK_GATES','BAY_GATES','SINE'},'missing layout')
    need(len(sections['SINE'])==1025,'steering table')
    return sections


def sign(x):
    return (x>0)-(x<0)


def towards_zero(a,b):
    return sign(a)*(abs(a)//b)


def axes(xs):
    return xs[:-1] + list(reversed(xs[1:])) + [-v for v in xs[:-1]] + [-v for v in reversed(xs[1:])]


def check_lap(name, moves, track, tape):
    route = 'DOCK' if name=='dock' else 'BAY'
    raw, pins = track[route],track[route+'_GATES']
    scale = 64
    road = [(x*scale, y*scale) for x,y in raw]
    beams = [[j,x*scale,y*scale,u*scale,v*scale] for j,(_,x,y,u,v,_) in enumerate(pins)]
    table = axes(track['SINE'])
    data = json.dumps([raw,pins,track['SINE']],separators=(',',':')).encode()
    stamp = 'tideline.cove/1-drive.1'+sha256(data).hexdigest()[:16]
    same(tape['version'],stamp,name+' version')
    same(tape['moves'],moves,name+' inputs')
    same(len(tape['states']),len(moves)+1,name+' state count')
    same(tape['states'][0],[0]*8,name+' initial state')
    x=y=angle=v=steer=heading=flags=0
    seen_miss = False
    times = []
    # Sorted x-range for a nearest-neighbor check independent of the game's grid.
    ordered = sorted((p[0],j) for j,p in enumerate(road))
    xs = [p[0] for p in ordered]
    for t,bits in enumerate(moves):
        need(len(times)<len(beams),f'{name} input after finish')
        if bits & 16:
            if times:
                pin = pins[len(times)-1]
                angle = pin[-1]
                x,y = road[pin[0]]
            else:
                x=y=angle=0
            heading=angle
            v=steer=0
            flags=8
        else:
            gas, brake = bool(bits&1), bool(bits&2)
            demand = (int(bool(bits&8))-int(bool(bits&4)))*100
            if brake:
                v=max(v-(26 if v>0 else 5),-247)
            elif gas:
                v=min(v+(21 if v<0 else 10-v//166),812)
            else:
                v=sign(v)*max(0,abs(v)-6)
            if flags&1 and abs(v)>250:
                v=sign(v)*max(250,abs(v)-38)
            speed=abs(v)
            rate=14 if demand and demand*steer>=0 else 25
            steer+=max(-rate,min(rate,demand-steer))
            axle=max(126,speed) if (flags&1 and (gas or brake)) else speed
            change = towards_zero(steer*(32-10*speed//812)*min(axle,225),22500)
            angle=(angle+sign(v)*change)%4096
            diff=(angle-heading+2048)%4096-2048
            horizon=2+int(speed>620)+int(brake and speed>440)
            heading=(heading-sign(diff)*((-abs(diff))//horizon))%4096
            if speed>480 and abs(steer)>=83:
                v-=3
            u=x+towards_zero(table[(heading+1024)%4096]*v,16384)
            w=y+towards_zero(table[heading]*v,16384)
            first=bisect_left(xs,u-260*scale)
            last=bisect_left(xs,u+260*scale+1)
            d2=min((road[j][0]-u)**2+(road[j][1]-w)**2 for _,j in ordered[first:last])
            old_miss=bool(flags&4)
            flags=int(d2>(163*scale)**2)
            if d2>(235*scale)**2:
                u,w,v=x,y,0
                flags|=2
            elif abs(v)>510 and abs((angle-heading+2048)%4096-2048)>=42:
                flags|=16
            before=len(times)
            events=crossings((x,y),(u,w),beams)
            tally(events,t,times)
            if len(times)>before:
                old_miss=False
            if len(times)<len(beams):
                k,ax,ay,bx,by=beams[len(times)]
                wide=[[k,2*ax-bx,2*ay-by,2*bx-ax,2*by-ay]]
                later=[i for i,_,_ in events if i>k and not (route=="BAY" and k==0 and i==len(beams)-1)]
                if crossings((x,y),(u,w),wide) or later:
                    old_miss=True
            if old_miss:
                flags|=4
                seen_miss=True
            x,y=u,w
        same(tape['states'][t+1],[x,y,angle,v,steer,heading,len(times),flags],f'{name} tick {t+1}')
    same(tape['splits'],times,name+' exact split stamps')
    need(len(times)==len(beams),name+' missed required gates')
    if name=='dock':
        need(seen_miss and 16 in moves,name+' must miss and recover')
    return read_stamp(times[-1])


def check_group(session, key, count):
    payload = session[key]
    need(len(payload)==count,f'{key} expected {count} reports, got {len(payload)}')
    bad=[label for label,ok in payload.items() if ok is not True]
    need(not bad,f'{key} failing: {bad}')
    return f'{key} {count}/{count}'


def validate_play(project, probes, session):
    geom = layout(project)
    final = {}
    for name,moves in probes['laps'].items():
        final[name] = check_lap(name,moves,geom,session['runs'][name])
    need(final['chase']<final['brake']<final['base'],'chronological ranking')
    tests = [check_group(session,'actions',42),check_group(session,'storage',26)]
    return ', '.join(tests+[f'{name}={stamp}' for name,stamp in final.items()])+' ticks'


def live_lap(name,hz,actual,session):
    same(actual['page'],'result','live finish menu')
    same(actual['tape'],session['runs'][name],'live replay')
    same(actual['steps'],len(actual['tape']['moves']),'live ticks')
    need(abs(actual['frames']-hz*actual['steps']/60)<=3,'invalid presentation rate')
    need(actual['saved'] is True,'missing persisted record')
    return f'{hz} Hz {name}: {actual["steps"]} steps, {actual["frames"]} presentation calls, exact tape and PB'
