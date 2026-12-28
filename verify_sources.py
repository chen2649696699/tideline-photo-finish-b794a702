#!/usr/bin/env python3
"""Strict, offline manifest check. Read only. Run on the original checkout."""
import csv
import hashlib
from pathlib import Path, PurePosixPath
import re
import sys

ROOT = Path(__file__).resolve().parent
MANIFEST = 'SOURCES.csv'
HEADER = ['path','role','author_or_upstream','origin','version','license','license_file','sha256']
ORIGINAL = 'LICENSES/ORIGINAL.md'
UPSTREAM = {
    'LICENSES/CPython-LICENSE.txt': ('PSF-and-notices','3b2f81fe21d181c499c59a256c8e1968455d6689d269aa85373bfb6af41da3bf'),
    'LICENSES/Godot-LICENSE.txt': ('MIT','b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80'),
    'LICENSES/Godot-COPYRIGHT.txt': ('Godot-third-party','2039020f520ebd55592070ede2ef38dfbc28a6550140008da004143872789e5d'),
}


def safe(name):
    p=PurePosixPath(name)
    return bool(name and name==name.strip() and not p.is_absolute() and str(p)==name and
                '..' not in p.parts and '\\' not in name and ':' not in name and
                all(ch.isprintable() for ch in name))


def inventory():
    stack=[ROOT]
    while stack:
        folder=stack.pop()
        for f in folder.iterdir():
            # Only the VCS administrative directory at checkout root is metadata.
            if f==ROOT/'.git' and f.is_dir() and not f.is_symlink():
                continue
            name=f.relative_to(ROOT).as_posix()
            if not safe(name) or f.is_symlink():
                raise ValueError('unsafe path or symlink '+name)
            if f.is_dir():
                stack.append(f)
            elif not f.is_file():
                raise ValueError('not a regular file '+name)
            elif name!=MANIFEST:
                yield name


def check():
    files=set(inventory())
    entries={}
    with (ROOT/MANIFEST).open(encoding='utf-8',newline='') as stream:
        reader=csv.DictReader(stream,strict=True)
        if reader.fieldnames!=HEADER:
            raise ValueError('incorrect header in '+MANIFEST)
        for n,row in enumerate(reader,2):
            if None in row or not all(x and x.strip() for x in row.values()):
                raise ValueError(f'{MANIFEST} incomplete row {n}')
            name=row['path']
            if name in entries or not safe(name) or name==MANIFEST:
                raise ValueError('duplicate or invalid entry '+name)
            entries[name]=row
    errors=[]
    for path in sorted(files-set(entries)):
        errors.append('unregistered file '+path)
    for path in sorted(set(entries)-files):
        errors.append('listed file missing '+path)
    for path in sorted({ORIGINAL,*UPSTREAM}-files):
        errors.append('required license missing '+path)
    for path in sorted(files.intersection(entries)):
        row=entries[path]
        f=ROOT/path
        digest=hashlib.sha256(f.read_bytes()).hexdigest()
        if not f.stat().st_size or not re.fullmatch('[0-9a-f]{64}',row['sha256']) or digest!=row['sha256']:
            errors.append('SHA-256 or length mismatch '+path)
        expected=path if path in UPSTREAM else ORIGINAL
        if row['license_file']!=expected or expected not in files or expected not in entries:
            errors.append('license reference mismatch '+path+' -> '+expected)
        if path in UPSTREAM:
            label,known=UPSTREAM[path]
            if row['license']!=label or known!=digest:
                errors.append('upstream notice or digest mismatch '+path)
        elif row['license']!='Commissioned-original':
            errors.append('unrecognized grant '+path)
    if errors:
        raise ValueError('\n'.join(errors))
    print(f'[PASS] SOURCES {len(entries)}/{len(files)} files, all SHA-256 and license paths verified')
    print('[PASS] Notices: Godot license, third-party notices, CPython license and original grant')
    print('Review provenance and authorized uses manually as described in '+ORIGINAL+'.')


if __name__=='__main__':
    try:
        check()
    except (ValueError,OSError,csv.Error) as e:
        print('[FAIL]',e)
        sys.exit(1)
