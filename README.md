# TIDELINE　差了三千三百分之一秒

**Godot 4.5.1　/　赛车竞速开发题　/　专家　/　单机离线**

![海湾公路、橙色赛车与四个试玩入口](evidence/screens/cover.png)

同一个物理步，两辆车一起亮起终点灯。到底是谁先到了？从码头练习起步，在海湾环线上追赶自己的最好录像，再用终点慢放检查车身中心过线的那一刻。

## 先玩一遍

用 Godot 4.5.1 **标准版**导入 [final/project.godot](final/project.godot)，按 **F5**。只玩游戏无需安装 Python。若同时需要校验原件，请先保留一份未导入的副本。[三平台启动命令](ENVIRONMENT.md)

|入口|可以试什么|
|---|---|
|**3　终点实验室**|按 **2** 定位到青车的冲线瞬间，橙车中心还差一点。再按 **1** 对照，两个中心都到线了。按 **R** 从头播放，空格暂停，J / K 微调，或拖动标尺。|
|**1　码头练习场**|按住 W 或 ↑ 起步。尝试一路直行漏掉第 2 道门，按 F 回到上道门，沿提示补跑。完赛按回车进入计时赛。|
|**2　海湾计时赛**|按序穿过 12 道门。第一次完赛留下个人纪录。按 R 再来一圈追赶幽灵，完赛按空格查看真实冲线。|
|**4　驾驶手册**|查看驾驶、判罚与录像规则。Esc 返回。|

**驾驶**　W / S 加速与制动，低速持续制动可倒车。A / D 转向，方向键等效。弯前先松油，短按修正车头，出弯再加速。F 复位，计时继续。G 显隐幽灵，R 重开，空格暂停或继续，Esc 暂停后再按一次返回菜单。M 切换音效，L 切换中英文。

|追赶个人纪录|同一步内定位过线时刻|
|---|---|
|![两车在海湾环线交叠](evidence/screens/ghost.png)|![青车中心刚到线](evidence/screens/photo41.png)|

两圈相差不足两步时，正式赛会自动放大终点附近的时间和车心间距。[查看只改最后一步油门的实测画面](evidence/screens/close.png)。

## 出题与验收

这是**完整评测包，含答案**。请只给答题者分离后的目录。先在新解压的顶层设置 `GODOT_BIN`，再运行以下命令。Windows 可将 `python3` 换为 `py -3`。

```sh
python3 verify_sources.py
python3 verify.py
python3 judge/negative.py
python3 design/rebuild.py ../tideline-student
```

最后一条要求指定尚不存在的外部目录。它从本包抽取 [原始需求](REQUIREMENTS.md)、[运行环境](ENVIRONMENT.md)、[起始工程](starter/project.godot)、[接口约定](starter/CONTRACT.md)、来源和授权。不会带出参考解、裁判、演示录像或评测日志。工作台能开车，计时和比赛流程留给答题者实现。

|待核查内容|方法与通过条件|
|---|---|
|题目、起始工程、环境、参考成品|`python3 verify.py --package`。四项齐全，工程本地引用完整，两个主场景都能干净导入并启动。|
|参考成品可玩|按 [试玩路线](AGENT_PLAY.md) 完成练习、环线、个人最好追逐与慢放判读。过门有序、可补跑，成绩和画面一致。|
|可执行测试和人工评分|`python3 verify.py` 调用 Godot 及独立有理数裁判。数值与行为探针须全部通过，交互和可读性另按 [评分表](judge/scorecard.csv) 记录。|
|逐项对应原始需求|[TRACE.csv](TRACE.csv) 对应 R1–R6、T1–T6 和 100 分。`python3 verify.py --trace` 查关系与实测，`python3 judge/negative.py` 验证已知错误会被拒绝。|
|来源、许可和可用范围|[SOURCES.csv](SOURCES.csv) 为逐件清单。`python3 verify_sources.py` 必须无缺件或摘要偏差，再人工核查 [授权与上游声明](LICENSES/ORIGINAL.md)。|

评测其他经过审阅的作品，在隔离环境执行 `python3 verify.py --candidate /path/to/project`，再按 [试玩与评分手册](AGENT_PLAY.md) 查看实际体验。内置参考工程的私有类名和驾驶路线不用于要求其他作品。

## 制作与证据

[设计取舍与迭代](design/DECISIONS.md)　·　[AI 开发轨迹](design/DEVELOPMENT.md)　·　[试玩反馈](design/PLAYTEST.md)　·　[复验命令与原始输出](evidence/CHECKS.md)
