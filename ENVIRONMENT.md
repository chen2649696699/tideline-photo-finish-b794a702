# 运行与复现

## 最短路径

1. 下载并解压 [Godot 4.5.1 stable 标准版](https://godotengine.org/download/archive/4.5.1-stable/)，选择桌面系统对应的可执行文件。使用 GDScript，无需 .NET、扩展模板、插件、账号或网络服务。
2. 题目包中导入 `starter/project.godot`，在编辑器按 F6 运行打开的 `main.tscn` 或按 F5 运行项目。数字 1、2 选练习场或环线，WASD 驾驶，Tab 看路线图。启动工作台只说明起始素材可用。
3. 评测用完整包同时含参考工程、证据和独立裁判。先在干净副本中校验来源，再单独导入参考工程。不要把两个工程作为同一个项目的子场景导入。所有根目录命令都在解压后的顶层执行。
4. 仅玩游戏不需要 Python。执行验收工具时使用 [Python 3](https://www.python.org/downloads/) 标准库，建议 CPython 3.12。脚本目标为 3.10 及以上。无需 pip。

## 已实测配置

|组件|版本或设置|
|---|---|
|系统|macOS 26.4，Apple Silicon，arm64|
|引擎|Godot 4.5.1.stable.official.f62fdbde1，标准版|
|画面|GL Compatibility，逻辑画布 1440 × 810，默认窗口 1280 × 720，保持 16∶9|
|输入|键盘，菜单与时间轴也支持鼠标。无手柄依赖|
|计时|60 个物理步每秒，显示插值不参与判罚|
|脚本|CPython 3.12.16，仅标准库|

主验收日志对应上表。另在同一台 Mac 上以 CPython 3.10.21、3.11.16、3.14.7 各运行一次 `python3 verify.py`（替换为相应解释器），并逐字节核对重新生成的路线。三次均通过。下方还列出常用桌面系统的等效启动命令，不据此推定其他系统的实机表现。建议视口至少 960 × 540。缺少中文字体会使用英文。有中文字体时可按 L 切换。音效由程序即时合成，按 M 可静音。

## macOS 与 Linux

若已将可执行文件作为 `godot4` 或 `godot` 加入 PATH，验收工具会自动查找。也可按本机位置设定 `GODOT_BIN`，内容是一个可执行文件的路径。不要附带命令行参数。

```sh
# macOS 把 Godot.app 放在“应用程序”后
export GODOT_BIN="/Applications/Godot.app/Contents/MacOS/Godot"
# Linux 可改用 export GODOT_BIN="/opt/godot/Godot_v4.5.1-stable_linux.x86_64"
"$GODOT_BIN" --version
python3 verify_sources.py
"$GODOT_BIN" --path starter
# 如持有完整评测包，关闭工作台后可玩参考成品
"$GODOT_BIN" --path final
```

## Windows PowerShell

```powershell
$env:GODOT_BIN = 'C:\Godot\Godot_v4.5.1-stable_win64_console.exe'
& $env:GODOT_BIN --version
py -3 verify_sources.py
& $env:GODOT_BIN --path starter
# 如持有完整评测包，关闭工作台后可玩参考成品
& $env:GODOT_BIN --path final
```

Windows 建议将带 console 后缀的程序和主程序放在同一目录，便于查看日志。路径含空格时保留引号。源码和数据按 UTF-8 保存，摘要按原始字节计算。

## 验收工具的工作方式

- `verify_sources.py` 从当前包的根目录扫描所有普通文件，包括隐藏文件。唯一自引用例外是清单本身。版本库根部管理目录不属交付内容。校验时应使用刚解压的目录。编辑器创建的缓存、UID 边车、截图和系统目录文件会被报告为未登记文件，不应手工改动清单来掩盖差异。
- 验收工具若需要导入或运行工程，会建立临时副本并在结束后清理，个人最好测试写到独立的临时路径。请留出约 100 MB 临时空间。脚本会核对 4.5.1 稳定版、启动结果、引擎错误和输出。使用编辑器保存后的本地场景路径或 UID 均可。导入后以引擎实际读取的主场景和 60 Hz 物理频率为准。保留默认 60 Hz 时允许省略该项。终端中缺可执行文件或缺依赖均应先解决，再进行计分。
- 交互运行时个人设置由本机管理。正式计时赛的有效成绩写在项目自己的 `user://tideline_personal_best.txt`，可在编辑器的“项目 → 打开用户数据文件夹”中查看，练习与实验室不更新个人成绩。正常复跑无需清空存档。若需完全干净的环境，使用一次性的本地用户或虚拟机，不要删除他人的个人纪录。
- 如要测评外部提交，先审阅代码，在隔离、无凭据且限制网络访问的测试环境中操作。临时拷贝用于保证复现，不能提供安全沙箱。不要直接运行来源不明的项目或编辑器插件。
