#!/usr/bin/env python3
"""Deliberately break disposable copies. The submitted tree is never edited."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[1]


def ensure(ok,text):
    if not ok:
        raise ValueError(text)


def edit(path,old,new):
    content=path.read_text(encoding='utf-8')
    ensure(content.count(old)==1,'mutation target not unique: '+path.name)
    path.write_bytes(content.replace(old,new).encode('utf-8'))


def drop(path,prefix):
    lines=path.read_bytes().splitlines(keepends=True)
    kept=[line for line in lines if not line.startswith(prefix.encode())]
    ensure(len(kept)+1==len(lines),'expected exactly one occurrence: '+prefix)
    path.write_bytes(b''.join(kept))


def run(work,name,cmd,marker):
    cp=subprocess.run([sys.executable,*cmd],cwd=work,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=240)
    lines=cp.stdout.decode('utf-8',errors='replace').replace(str(work.resolve()),'<copy>').replace(str(work),'<copy>').splitlines()
    found=[line for line in lines if marker in line]
    ensure(cp.returncode==1 and found and any('[FAIL]' in line for line in lines),
           f'{name} did not identify {marker}: '+repr(lines[-4:]))
    print(f'[PASS] negative {name} | exit={cp.returncode} | {found[0][:166]}')


def accept_edited_project(work):
    # Project Settings can store the scene UID and omit the default 60 Hz.
    edit(work/'final/main.tscn','format=3]', 'format=3 uid="uid://bkn2q5x0m84tl"]')
    edit(work/'final/project.godot','res://main.tscn','uid://bkn2q5x0m84tl')
    edit(work/'final/project.godot','common/physics_ticks_per_second=60','')
    with (work/'final/main.gd').open('a',encoding='utf-8',newline='') as f:
        f.write('\n# "res://ghost_comment.gd"\nfunc material_for_test():\n'
                '    var directory := DirAccess.open("res://art")\n'
                '    var sample := "res://art/%s.gd" % "coupe"\n    return [directory,sample]\n')
    result=subprocess.run([sys.executable,'verify.py','--candidate','final'],cwd=work,
                          stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=240)
    ensure(result.returncode==0 and b'[PASS] T5 ' in result.stdout,'valid edited project rejected')
    print('[PASS] valid editor variant | uid, default 60 Hz, comment, directory and path template')


def suite():
    with tempfile.TemporaryDirectory(prefix='tideline-neg-') as temp:
        def copy(name):
            return shutil.copytree(ROOT,Path(temp)/name,ignore=shutil.ignore_patterns('.git'))
        d=copy('trace')
        drop(d/'TRACE.csv','R3,T3,')
        run(d,'drop T3',['verify.py','--trace'],'R3/T3')
        d=copy('timing')
        edit(d/'final/core/timing.gd','return [tick + n / d, f[0], f[1]]',
             'return [tick + 1, 0, 1]  # intentionally discard the substep')
        run(d,'whole tick only',['verify.py','--candidate','final'],'[FAIL] T4')
        d=copy('missing')
        drop(d/'SOURCES.csv','judge/fixtures/straight.csv,')
        run(d,'missing entry',['verify_sources.py'],'unregistered file judge/fixtures/straight.csv')
        d=copy('changed')
        with (d/'starter/core/course.gd').open('ab') as f:
            f.write(b'\n# unrecorded change\n')
        run(d,'digest mismatch',['verify_sources.py'],'length mismatch starter/core/course.gd')
        d=copy('license')
        (d/'LICENSES/Godot-LICENSE.txt').unlink()
        run(d,'missing license',['verify_sources.py'],'required license missing LICENSES/Godot-LICENSE.txt')
        d=copy('reference')
        edit(d/'starter/main.tscn','res://main.gd','res://no_program.gd')
        run(d,'broken scene',['verify.py','--package'],'no_program.gd')
        d=copy('stub')
        run(d,'unsolved workshop',['verify.py','--candidate','starter'],'[FAIL] T1')
        d=copy('cadence')
        edit(d/'final/project.godot','common/physics_ticks_per_second=60',
             '; common/physics_ticks_per_second=60\ncommon/physics_ticks_per_second=120')
        run(d,'non-default physics',['verify.py','--candidate','final'],'expected 60 Hz physics, got 120')
        d=copy('geometry')
        edit(d/'final/core/timing.gd','return a.x * b.y - a.y * b.x',
             'return ((a.x * b.y - a.y * b.x + 2147483648) & 4294967295) - 2147483648')
        run(d,'32-bit determinant',['verify.py','--candidate','final'],'[FAIL] T2')
        d=copy('failed_report')
        edit(d/'evidence/play.txt','[PASS] T5/ghost','[FAIL] T5/ghost')
        run(d,'failed ghost evidence',['verify.py','--trace'],'[FAIL] T5/ghost')
        d=copy('absent_report')
        drop(d/'evidence/play.txt','[PASS] T6/input 144 Hz')
        run(d,'missing input evidence',['verify.py','--trace'],'T6 missing or duplicate T6/input 144 Hz')
        accept_edited_project(copy('editor'))
        print('[PASS] 11/11 negative controls; source tree untouched')


if __name__=='__main__':
    try:
        suite()
    except (ValueError,OSError,subprocess.SubprocessError) as e:
        print('[FAIL]',e)
        sys.exit(1)
