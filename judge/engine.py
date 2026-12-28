"""Stage clean project copies and invoke a local Godot 4.5.1 installation."""
import io
import tokenize
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

from .oracle import need

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
BAD_LOG = re.compile(r'(^|\n)\s*(?:SCRIPT ERROR|ERROR|FATAL|SHADER ERROR):|Parse Error:|Compilation failed', re.I)
SUFFIX = {'.gd', '.gdshader', '.tscn', '.tres', '.godot'}


def required(path):
    need(path.is_file() and not path.is_symlink() and path.stat().st_size>0,
         'missing, empty or linked file: '+path.as_posix())
    return path


def static_paths(content, suffix):
    """Only unambiguous static references. The engine handles dynamic loads."""
    if suffix in ('.tscn','.tres'):
        for section in re.findall(r'^\s*\[ext_resource\b.*?\]',content,re.M):
            path=re.search(r'\bpath\s*=\s*"([^"]*)"',section)
            need(path is not None and path[1].startswith('res://'),'nonlocal dependency')
            yield path[1]
    elif suffix=='.gd':
        # Lex only: quoted strings and comments are tokens in their own right.
        # Do not assume a quoted directory, dynamic template or comment is a file.
        words=[]
        try:
            for tok in tokenize.generate_tokens(io.StringIO(content).readline):
                if tok.type in (tokenize.COMMENT,tokenize.NL,tokenize.INDENT,tokenize.DEDENT):
                    continue
                if tok.type==tokenize.STRING and (words[-1:]==['extends'] or words[-2:]==['preload','(']):
                    path=tok.string[1:-1]
                    if path.startswith('res://'):
                        yield path
                words=words[-1:]+[tok.string]
        except (tokenize.TokenError,IndentationError,SyntaxError):
            # GDScript is parsed by Godot, not Python. Some valid GDScript
            # constructs are outside this optional lexical preflight.
            return


def check_resource(source, url):
    need(isinstance(url,str) and url.startswith('res://'),'expected local resource')
    name=url[6:]
    path=PurePosixPath(name)
    need(name and not path.is_absolute() and '..' not in path.parts and '\\' not in name
         and ':' not in name,'nonlocal resource '+name)
    required(source/name)
    parent=source
    for part in path.parts:
        need(part in os.listdir(parent), f'incorrect case: {name}')
        parent=parent/part


def scan_project(source):
    required(source/'project.godot')
    resources=0
    for p in sorted(source.rglob('*')):
        rel = p.relative_to(source)
        if '.godot' in rel.parts or '.git' in rel.parts:
            continue
        need(not p.is_symlink(),'linked resource '+str(rel))
        if not p.is_file() or p.suffix.lower() not in SUFFIX:
            continue
        content = p.read_text(encoding='utf-8')
        for url in static_paths(content,p.suffix.lower()):
            check_resource(source,url)
            resources+=1
    return resources



def find_engine():
    configured = os.environ.get('GODOT_BIN')
    candidates = [configured] if configured else [
        'godot4','godot','/Applications/Godot.app/Contents/MacOS/Godot']
    for item in candidates:
        path = shutil.which(item)
        if path:
            return str(Path(path).resolve())
    raise ValueError('Godot executable missing. Set GODOT_BIN as shown in ENVIRONMENT.md.')


class Runtime:
    def __init__(self, folder, binary=None):
        self.root = Path(folder)
        self.binary = binary or find_engine()
        self.env={k:v for k,v in os.environ.items() if k.upper() in {
            'PATH','LANG','LC_ALL','SYSTEMROOT','WINDIR','PATHEXT','COMSPEC','PROCESSOR_ARCHITECTURE',
            'SYSTEMDRIVE','LD_LIBRARY_PATH','LIBGL_ALWAYS_SOFTWARE'}}
        for key in ['HOME','USERPROFILE','APPDATA','LOCALAPPDATA','XDG_DATA_HOME','XDG_CONFIG_HOME',
                    'XDG_CACHE_HOME','TMP','TEMP','TMPDIR']:
            directory=self.root/key.lower()
            directory.mkdir(exist_ok=True)
            self.env[key]=str(directory)
        self.env['GODOT_SILENCE_ROOT_WARNING']='1'
        self.serial=0
        self.version = self._command(self.root,'--version').strip()
        need(self.version.startswith('4.5.1.stable.'),'expected 4.5.1.stable, found '+self.version)

    def _command(self, project, *args):
        try:
            result=subprocess.run([self.binary,*map(str,args)], cwd=project,env=self.env,stdin=subprocess.DEVNULL,
                                  stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=120)
        except subprocess.TimeoutExpired as e:
            raise ValueError('Godot exceeded 120 s. Check project startup.') from e
        text=result.stdout.decode('utf-8',errors='replace').replace(str(self.root),'<temp>')
        if result.returncode or BAD_LOG.search(text):
            lines=[s for s in text.splitlines() if 'ERROR' in s or 'Failed' in s or ' at:' in s]
            detail=' '.join(lines[:5]) if lines else text[-560:]
            raise ValueError(f'Godot exit {result.returncode} {detail[:670]}')
        return text

    def stage(self, source, name, launch=True):
        refs=scan_project(source)
        dest=self.root/name
        shutil.copytree(source,dest,ignore=shutil.ignore_patterns('.godot','.git','.DS_Store','__pycache__'))
        if launch:
            self._command(dest,'--headless','--path',dest,'--import')
            out=self._command(dest,'--headless','--path',dest,'--script',HERE/'settings.gd')
            rows=[line[8:] for line in out.splitlines() if line.startswith('PROJECT ')]
            need(len(rows)==1,'missing project settings report')
            config=json.loads(rows[0])
            need(config.get('physics')==60,'expected 60 Hz physics, got '+str(config.get('physics')))
            check_resource(dest,config.get('scene'))
            refs+=1
            self._command(dest,'--headless','--path',dest,'--quit-after','8')
        return dest,refs

    def case(self, project, script, payload, rate=None, route=None):
        self.serial+=1
        tag=f'probe_{self.serial}'
        harness=project/(tag+'.gd')
        need(not harness.exists(),'unexpected probe filename collision')
        shutil.copyfile(HERE/(script+'.gd'),harness)
        source=self.root/(tag+'-in.json')
        output=self.root/(tag+'-out.json')
        source.write_text(json.dumps(payload,separators=(',',':')),encoding='utf-8')
        args=['--headless','--path',project,'--quit-after',('3400' if route else '390')]
        if rate:
            args.extend(['--fixed-fps',rate])
        args += ['--script','res://'+harness.name,'--',source,output]
        if route:
            args += [route]
        raw=self._command(project,*args)
        for line in raw.splitlines():
            if line.startswith(('BENCH ','SESSION ','LIVE ','KEYS ','CHECK FAILED ')):
                print('  Godot | '+line)
        need(output.is_file(),script+' did not write a result')
        need(output.stat().st_size<24000000,script+' result too large')
        return json.loads(output.read_text(encoding='utf-8'))


def clean_run():
    return TemporaryDirectory(prefix='tideline-')
