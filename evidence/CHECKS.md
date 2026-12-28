# 复验索引

在完整评测包的根目录操作。版本与平台路径见 [ENVIRONMENT.md](../ENVIRONMENT.md)。每个命令单独运行，观察退出码和最后的检查信息。若上一步失败，先处理原因。脚本运行中出现引擎错误同样算失败。下列文本是实跑输出。`verify_sources.py` 在日志和截图就位后单独执行，其输出不写回被校验目录。

|从根目录运行|实际输出|解释|
|---|---|---|
|`python3 verify_sources.py`|现场查看|检查登记覆盖、字节摘要、用途标签和上游许可路径。清单不列自身。|
|`python3 verify.py --package`|[package.txt](package.txt)|起始与成品分别用临时副本启动，检查资源、文件名大小写、场景和共用资产。|
|`python3 verify.py --candidate final`|[public.txt](public.txt)|只调用公共接口。考查 T1–T5a 可计算部分。|
|`python3 verify.py --play`|[play.txt](play.txt)|另加引擎调度、主场景交互、成品录像、按键、存储与故障恢复。|
|`python3 verify.py --trace`|[trace.txt](trace.txt)|核对 [TRACE.csv](../TRACE.csv) 的全部 6 个对应关系及实测片段。|
|`python3 verify.py`|[validation.txt](validation.txt)|在一轮检查中完成工程、对应关系及参考成品检查。|
|`python3 judge/negative.py`|[negative.txt](negative.txt)|在一次性副本中注入错误。11 个错误副本均需返回 1 并指出故障位置。另有 1 个合法编辑器变体必须通过，整组都符合才返回 0。|

## 验证的边界

- [几何基准](../judge/oracle.py) 对竖门直接求水平比例和插值高度，一般门另用有符号距离与交点包围盒。T2 覆盖 301 组路径，其中 4 组专测远距离坐标、极限正交移动和近似平行的线段。T3 先核对 6,561 条逐个事件列表，再统计命中数。540 条表示至少一个事件发生在一次移动的末端。
- [直道输入](../judge/fixtures/straight.csv) 中 A 加速、B 刹车。22 条各 120 步，三套调度合计 7,920 次状态更新。精确调度表按 `floor(60k/fps)` 比对，另在 [引擎回调](../judge/cadence.gd) 中以 `--fixed-fps` 实跑。启动与退出时显示回调数可能相差 1 至 2，逻辑步必须恰为 120，所有记录逐步匹配。调度条件和显示器实际刷新率分开处理。
- [主场景](../judge/session.gd) 包括故意漏门、绕过终点、恢复、重试、幽灵、慢放定位、备份与非法记录。另有 [输入事件重放](../judge/live_keys.gd) 在引擎物理回调里注入按键，核对完整轨迹与成绩。脚本不会冒充实际手柄或物理键盘操作。
- 机器检查通过后，再用 [Agent 试玩手册](../AGENT_PLAY.md) 查看画面、交互与游戏可理解性。对新作品只使用公共接口和公开目标。人工确认项不得仅凭内部脚本给分。

## 复建路线与按键

以下命令适用于 macOS 和 Linux，`GODOT_BIN` 指向可执行文件。在一次性副本中使用全新的外部临时目录。赛道布局由三次曲线生成，原始文件以 UTF-8 和 LF 保存。按键采集程序不会在正式驾驶时运行。

```sh
scratch="$(mktemp -d)"
python3 design/bake.py "$scratch"
cmp "$scratch/layout.gd" starter/assets/layout.gd
cmp "$scratch/layout.gd" final/assets/layout.gd
"$GODOT_BIN" --headless --path final --script "$PWD/design/record_drives.gd" -- "$scratch/laps.csv"
cmp "$scratch/laps.csv" judge/fixtures/laps.csv
```

在已记录的环境中，两份布局和四条驾驶输入均重建一致。比较必须无字节差异才能声称复建相同。跨平台数学库实现或改动驾驶参数后，重新生成的按键需单独复核。正式验收使用随包已登记的固定文件。

## 复现图形窗口

以下操作需要可用的图形环境。先在完整包根目录设置 `GODOT_BIN`。示例禁用声音，不改变系统音量。输出目录必须是尚不存在的绝对路径。遇到没有中文字体的系统，程序会显示英文。

```sh
out="$(mktemp -d)"
"$GODOT_BIN" --path final --resolution 1440x810 --audio-driver Dummy --fixed-fps 60 --disable-vsync --script "$PWD/design/render.gd" -- "$PWD/judge/fixtures/laps.csv" "$out/race" zh
"$GODOT_BIN" --path starter --resolution 1280x720 --audio-driver Dummy --fixed-fps 60 --disable-vsync --script "$PWD/design/render.gd" -- "$PWD/judge/fixtures/laps.csv" "$out/workshop" zh
```

[窗口脚本](../design/render.gd) 对成品采集 17 个节点，工作台采集 2 个，含菜单点击和鼠标拖标尺。查看 `RENDER` 行的 `failures=0`，再打开输出图片观察。脚本把测试纪录写到新目录。字形、分辨率和水面相位可能不同，不逐像素计分。

|节点|选取的视口原图|
|---|---|
|主菜单与工作台|[封面](screens/cover.png) · [起始路线](screens/map.png)|
|练习与环线|[漏过二号门](screens/missing.png) · [英文弯向](screens/bend-en.png) · [个人幽灵](screens/ghost.png)|
|重试后|[分段与新纪录](screens/best.png) · [同一时基下的冲线](screens/finish.png) · [只改最后一次油门](screens/close.png)|
|同一步对照|[先到线的青车](screens/photo41.png) · [随后到线的橙车](screens/photo40.png)|

[窗口检查记录](graphics.txt) 依次包含中文成品、英文成品、中文工作台、小窗口成品和两种带黑边的窗口。最后两次运行 [输入检查](../design/mouse.gd)，校验真实窗口坐标到画布的变换、菜单悬停和点击、标尺拖动、非拉丁键值的物理键位回退和零时间增量的音频状态。以下命令沿用前面的临时目录。

```sh
"$GODOT_BIN" --path final --resolution 1040x800 --audio-driver Dummy --fixed-fps 60 --disable-vsync --script "$PWD/design/mouse.gd" -- "$out/tall"
"$GODOT_BIN" --path final --resolution 1472x630 --audio-driver Dummy --fixed-fps 60 --disable-vsync --script "$PWD/design/mouse.gd" -- "$out/wide"
```

原图来自 Godot 4.5.1 视口。主组为 1440 × 810，英文弯向与起始路线为 1280 × 720，另在 960 × 540 检查交互布局。具体观察见 [试玩反馈](../design/PLAYTEST.md)。
