#!/usr/bin/env python3
"""Local package, mapping, numerical and gameplay checks. Python 3.10+."""
import argparse
import csv
import platform
from pathlib import Path
import re
import sys

sys.dont_write_bytecode = True
from judge import oracle
from judge.driving import check_group, live_lap, validate_play
from judge.engine import ROOT, Runtime, clean_run, required
from judge.oracle import need

WEIGHTS = (15,15,20,20,15,15)
TRACE_HEADER = ['requirement','test','points','input','expectation','observed','evidence','probe']


def local_file(text):
    p = Path(text)
    need(text.strip()==text and not p.is_absolute() and '..' not in p.parts and ':' not in text
         and '\\' not in text,'unsafe reference '+text)
    return required(ROOT/p)


def trace():
    brief = local_file('REQUIREMENTS.md').read_text(encoding='utf-8')
    with local_file('TRACE.csv').open(encoding='utf-8',newline='') as f:
        rows=csv.DictReader(f)
        need(rows.fieldnames==TRACE_HEADER,'TRACE header mismatch')
        records=list(rows)
    headings=re.findall(r'^### (R\d+)\b',brief,re.M)
    need(sorted(headings)==['R'+str(i) for i in range(1,7)],'expected one heading per R1–R6')
    for i,weight in enumerate(WEIGHTS,1):
        label,test='R'+str(i),'T'+str(i)
        calls=[r for r in records if r['requirement']==label or r['test']==test]
        need(len(calls)==1,f'{label}/{test} missing, duplicated or cross-linked')
        r=calls[0]
        need((r['requirement'],r['test'],r['points'])==(label,test,str(weight)),
             f'{label}/{test} wrong link or weight')
        need(re.search(r'^### '+label+r'\s+.*?'+str(weight)+r' 分',brief,re.M),f'{label} weight mismatch')
        need(None not in r and all(v and v.strip() for v in r.values()),test+' missing field')
        for col in ('input','evidence','probe'):
            for name in r[col].split('|'):
                local_file(name)
        evidence='\n'.join(local_file(p).read_text(encoding='utf-8') for p in r['evidence'].split('|'))
        main=[line for line in evidence.splitlines() if line.startswith('[PASS] '+test+' ')]
        primary,*extra=r['observed'].split('|')
        need(len(main)==1 and bool(primary.strip()) and primary in main[0],test+' lacks matching observation')
        expected={5:['T5/callbacks 30 Hz','T5/callbacks 60 Hz','T5/callbacks 144 Hz','T5/ghost isolated 4/4'],
                  6:['T6/input 30 Hz chase','T6/input 60 Hz base','T6/input 144 Hz chase','T6/input 60 Hz brake']}.get(i,[])
        need(sorted(extra)==sorted(expected),test+' subtest list incomplete')
        for tag in expected:
            hits=[line for line in evidence.splitlines() if line.startswith('[PASS] '+tag)]
            need(len(hits)==1,test+' missing or duplicate '+tag)
        failures=[line for line in evidence.splitlines() if '[FAIL]' in line or 'CHECK FAILED' in line or 'ERROR:' in line]
        need(not failures,'failed evidence: '+' '.join(failures[:1]))
    need(len(records)==6,'TRACE contains an orphan')
    print('[PASS] TRACE R1..R6 <-> T1..T6, 100 points, links and observations present')


def package(runtime):
    for f in ('REQUIREMENTS.md','ENVIRONMENT.md','starter/CONTRACT.md','starter/main.tscn',
              'final/main.tscn','starter/assets/layout.gd','final/assets/layout.gd',
              'starter/art/coupe.gd','starter/art/island.gd','final/art/coupe.gd','final/art/island.gd',
              'judge/fixtures/straight.csv','judge/fixtures/laps.csv','AGENT_PLAY.md','verify_sources.py',
              'README.md','judge/scorecard.csv','design/DECISIONS.md','design/PLAYTEST.md',
              'design/DEVELOPMENT.md','design/rebuild.py','design/bake.py','design/record_drives.gd',
              'design/render.gd','design/mouse.gd','evidence/CHECKS.md','LICENSES/ORIGINAL.md'):
        local_file(f)
    for f in ('main.gd','core/timing.gd','core/straight.gd','core/drive.gd'):
        need(local_file('starter/'+f).read_bytes()!=local_file('final/'+f).read_bytes(),f+' solution leaked')
    for name in ('core/replay.gd','core/record.gd','ui/booth.gd','judge','evidence','SOURCES.csv'):
        need(not (ROOT/'starter'/name).exists(),'unexpected reference-only item '+name)
    for f in ['art/brush.gd','art/coupe.gd','art/island.gd','art/scenery.gd','art/lagoon.gdshader','art/motor.gd',
              'art/poster.gd','assets/layout.gd','core/course.gd']:
        need(local_file('starter/'+f).read_bytes()==local_file('final/'+f).read_bytes(),f+' asset drift')
    print('[PASS] PACKAGE requirements, starter, environment, reference and test inputs present')
    for name in ['starter','final']:
        folder,refs=runtime.stage(ROOT/name,name)
        print(f'[PASS] PACKAGE {name}: {refs} resource paths, import and main-scene launch')
    return folder


def exercises(runtime, project, public_only=False):
    probes=oracle.cases()
    suite=runtime.case(project,'bench',probes)
    failed=[]

    def run(tag, fn, *args):
        try:
            result=fn(*args)
        except (ValueError,TypeError,KeyError,IndexError,ZeroDivisionError,OSError) as e:
            print(f'[FAIL] {tag} {str(e)[:490]}')
            failed.append(tag)
        else:
            print(f'[PASS] {tag} {result}')

    run('T1',oracle.order_test,suite.get('orders',[]))
    run('T2',oracle.edge_test,probes['paths'],suite.get('paths',[]))
    run('T3',oracle.grid_test,suite.get('grid',[]))
    run('T4',oracle.finish_test,suite)
    run('T5',oracle.schedule_test,probes,suite)
    if public_only:
        print('Public timing interface only. Review ghost isolation and gameplay using AGENT_PLAY.md.')
    else:
        for rate in oracle.RATES:
            run('T5/callbacks',oracle.live_test,rate,runtime.case(project,'cadence',probes,rate))
        session=runtime.case(project,'session',probes)
        run('T5/ghost',check_group,session,'isolated',4)
        run('T6',validate_play,project,probes,session)
        for rate,route in [(30,'chase'),(60,'base'),(144,'chase'),(60,'brake')]:
            data=runtime.case(project,'live_keys',probes,rate,route)
            run('T6/input',live_lap,route,rate,data,session)
    if failed:
        raise ValueError('failing probes: '+', '.join(failed))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    group=parser.add_mutually_exclusive_group()
    group.add_argument('--package',action='store_true',help='Load both projects in temporary copies')
    group.add_argument('--trace',action='store_true',help='Check requirement-to-evidence links')
    group.add_argument('--candidate',type=Path,help='Run only the public interface checks on a trusted project')
    group.add_argument('--play',action='store_true',help='Run reference tests without consulting the trace')
    args=parser.parse_args()
    if args.trace:
        trace()
        return
    with clean_run() as temp:
        runtime=Runtime(temp)
        print(f'Python {platform.python_version()} | {platform.system()} {platform.machine()} | Godot {runtime.version}')
        if args.candidate:
            folder,n=runtime.stage(args.candidate.resolve(),'candidate')
            print(f'[PASS] CANDIDATE {n} resource paths and launch')
            exercises(runtime,folder,True)
            return
        if args.play:
            folder,_=runtime.stage(ROOT/'final','final',False)
        else:
            folder=package(runtime)
        if args.package:
            return
        if not args.play:
            trace()
        exercises(runtime,folder)
        print('[PASS] Automated reference checks complete. Review the human/Agent rubric separately.')


if __name__=='__main__':
    try:
        main()
    except (OSError,ValueError,KeyError,TypeError,IndexError,csv.Error) as error:
        print('[FAIL]',str(error)[:720])
        sys.exit(1)
