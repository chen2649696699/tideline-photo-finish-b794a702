#!/usr/bin/env python3
"""Create a clean, offline learner tree from a verified full checkout (stdlib)."""
import csv
import hashlib
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
SHARED = {'.gitattributes', 'ENVIRONMENT.md', 'REQUIREMENTS.md', 'verify_sources.py'}
GUIDE = """# 差了三千三百分之一秒 · 答题包

你将把可驾驶的赛道工作台变成一款可以复核胜负的计时竞速游戏。

1. 在刚解压的根目录运行 `python3 verify_sources.py` 校验资料。随后在副本中开发。
2. 阅读 [原始需求](REQUIREMENTS.md)、[运行环境](ENVIRONMENT.md) 和 [接口](starter/CONTRACT.md)。
3. 用 Godot 4.5.1 标准版导入 `starter/project.godot`，按 F5。按 1 或 2 切换赛道，WASD 或方向键驾驶，Tab 查看路线，R 重开。
4. 实现有限门、分数计时、录像和完整游戏。保留公共接口，用题面中的边界例子自测。初始工作台尚未实现这些目标。
5. 提交可运行的独立工程、操作和复验说明、设计记录及改动后每件资源的来源和许可。

使用说明见 [授权与依赖](LICENSES/ORIGINAL.md)。开发过程中新增的文件和变化的摘要会使原始资料校验失效，请保留原始副本供复查。
"""

def check(folder):
    subprocess.run([sys.executable, '-B', str(folder/'verify_sources.py')], cwd=folder, check=True)


def main(destination):
    check(ROOT)
    dest = Path(destination).resolve()
    if dest == ROOT or ROOT in dest.parents or dest.exists():
        raise ValueError('Use a new folder outside the source tree.')
    with (ROOT/'SOURCES.csv').open(encoding='utf-8', newline='') as stream:
        table = csv.DictReader(stream)
        fields = table.fieldnames
        rows = [r for r in table if r['path'] in SHARED or r['path'].startswith(('starter/', 'LICENSES/'))]
    paths = {r['path'] for r in rows}
    if not (SHARED | {'starter/project.godot', 'starter/CONTRACT.md'}) <= paths:
        raise ValueError('Incomplete starter material.')
    dest.mkdir()
    for row in rows:
        path = dest/row['path']
        path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT/row['path'], path)
    guide = GUIDE.encode('utf-8')
    (dest/'README.md').write_bytes(guide)
    rows.append(dict(zip(fields, [
        'README.md', '答题包入口', '本题交付方（AI 辅助制作）', '本题原创 / 答题说明',
        '1.0', 'Commissioned-original', 'LICENSES/ORIGINAL.md', hashlib.sha256(guide).hexdigest()
    ])))
    with (dest/'SOURCES.csv').open('w', encoding='utf-8', newline='') as stream:
        writer = csv.DictWriter(stream, fields, lineterminator='\n')
        writer.writeheader()
        writer.writerows(sorted(rows, key=lambda r: r['path']))
    check(dest)
    print('[PASS] Learner package contains only the brief, environment, starter and notices with manifest tools.')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('usage: python3 design/rebuild.py NEW_FOLDER_OUTSIDE_THIS_TREE')
    try:
        main(sys.argv[1])
    except (ValueError, OSError, subprocess.CalledProcessError, csv.Error) as e:
        raise SystemExit(str(e)) from e
