extends "res://ui/panel.gd"
const Clock = preload("res://core/timing.gd")
const Run = preload("res://core/drive.gd")
const Course = preload("res://core/course.gd")


func _draw() -> void:
    zones.clear()
    match app.page:
        "home":
            _cover()
        "help":
            _guide()
        "drive":
            _hud()
        "pause":
            _pause()
        "result":
            _finish()
        "expired":
            _timeout()
    if app.page != "drive" or not app.driver.missed:
        toast(715.0 if app.page=="drive" else 701.0)


func _cover() -> void:
    mark(68,65,0.84)
    spaced(128,89,"COASTAL   TIME   TRIAL",16,2.65,MINT)
    tx(48,200,"TIDELINE",116,PAPER,2,0,491)
    for j in 3:
        slant(65+j*13,228,8,25,FLAME,6)
    tx(118,252,lang("差了三千三百分之一秒","A 1/3300 SECOND FINISH"),29,PAPER,1,0,389)
    var modes := [
        [lang("码头练习场","Practice"),lang("熟悉转向与过门","Learn the racing line")],
        [lang("海湾计时赛","Time trial"),lang("单圈挑战个人纪录","Race your best ghost")],
        [lang("终点实验室","Photo lab"),lang("同一步，谁先到？","Judge a 1/3300 s gap")],
        [lang("驾驶手册","How to race"),lang("按键与计时规则","Keys and scoring rules")]
    ]
    for i in modes.size():
        var y := 307+i*76
        var selected: bool = i==app.selected
        var x := 61.0 if selected else 50.0
        if selected:
            slant(x,y+5,432,64,Color("07122099"),13)
            slant(x,y,432,64,FLAME,13)
            slant(x+2,y,8,64,SUN,13)
            chevron(x+407+sin(app.seconds*4)*3,y+32,13,PAPER)
        else:
            rules(x+34,y+65,388,0.19)
        var fg := PAPER if selected else Color("dce9e8")
        tx(x+31,y+40,str(i+1),20,fg if selected else MINT,3)
        tx(x+69,y+41,modes[i][0],26,fg,1,0,161)
        tx(x+234,y+40,modes[i][1],16,PAPER if selected else FOG,0,0,156)
        zone(app.OPTIONS[i],x+4,y-2,435,70)
    var stamp := "--:--.---"
    if not app.best.is_empty():
        stamp = Clock.clock_text(Clock.ticks(app.best.splits.back()))
    flag(78,658,5.5,5,3,FOG,NIGHT)
    tx(120,674,lang("个人最好","PERSONAL BEST"),17,FOG,1)
    tx(410,674,stamp,24,MINT,3,2)
    tx(78,739,lang("↑ ↓  选择       回车  确认       1 – 4  直达","↑ ↓   SELECT        ENTER   START        1 – 4   OPEN"),17,PAPER,1,0,368)
    spaced(53,801,"BREAKWATER   /   01",13,2.2,NIGHT)
    utilities()
    # Tiny reflections at the light and bonnet. No full-screen flash.
    var spark := pow(maxf(0.0,cos(app.seconds*1.4)),12.0)
    if spark>0.001:
        stroke(783,542,879,526,1.5,Color(PAPER,spark))
        dot(834,536,8+spark*9,Color(PAPER,spark*0.31))
    tx(1383,763,lang("海湾环线   /   12 道门","BREAKWATER   /   12 GATES"),18,PAPER,1,2)


func _guide() -> void:
    box(0,0,1440,810,Color("061628c9"))
    slant(144,67,1090,673,Color("081a2ef7"),85)
    slant(225,67,84,7,FLAME)
    mark(265,117)
    tx(345,151,lang("驾驶手册","DRIVER'S GUIDE"),41,PAPER,2)
    utilities()
    var hints := [
        ["W / ↑",lang("加速，前进或倒车即计时","Gas. Either direction starts time")],
        ["A D / ← →",lang("转向，轻点修正路线","Steer. Tap for smaller corrections")],
        ["S / ↓",lang("刹车，停稳后继续按住可倒车","Brake, then hold to reverse")],
        ["F",lang("回到上一道有效门，时间照计","Recover at last gate. Clock runs")],
        ["R",lang("重新起跑，保留最好成绩","Retry without losing your best")],
        ["G",lang("隐藏或显示个人最好幽灵车","Show or hide your best ghost")],
        ["SPACE",lang("暂停或继续，完赛后看慢放","Pause or resume. Review after finish")],
        ["ESC",lang("暂停，再按一次返回主菜单","Pause. Press again to return home")]
    ]
    for i in hints.size():
        var y := 204+i*52
        keycap(259,y,112,hints[i][0])
        tx(393,y+23,hints[i][1],21,PAPER,0,0,361)
    box(796,193,1,411,Color("284f62"))
    tx(846,222,lang("看准中心","THE CENTER COUNTS"),24,MINT,1)
    tx(846,261,lang("跟着路面箭头依次过门。","Follow the arrows in order."),20,PAPER,0,0,338)
    tx(846,294,lang("车身中心需从门后穿向门前。","Cross forward with the car center."),20,PAPER,0,0,338)
    tx(846,327,lang("两端都算。漏门要回来补过。","Both ends count. Recover misses."),20,PAPER,0,0,338)
    tx(846,377,lang("逼近极限","PHOTO FINISH"),24,MINT,1)
    tx(846,416,lang("每秒 60 步。步内交点决定胜负。","60 ticks/s. The crossing breaks ties."),20,PAPER,0,0,338)
    tx(846,449,lang("幽灵不碰撞。破纪录才保存。","No ghost contact. Only faster laps save."),20,PAPER,0,0,342)
    tx(846,496,lang("终点回看","IN REPLAY"),24,MINT,1)
    tx(846,533,lang("按 1 或 2 跳到各自的冲线点。","1 or 2 snaps to a crossing."),20,PAPER,0,0,338)
    tx(846,566,lang("← → 慢移，J K 微调，可拖动标尺。","← → step. J K fine-tune. Drag the bar."),20,PAPER,0,0,342)
    button(251,636,284,lang("开始练习","Practice"),"practice","1",true)
    button(569,636,275,lang("计时赛","Time trial"),"trial","2")
    button(878,636,238,lang("返回","Return"),"back","ESC")


func _map(run) -> void:
    var c = run.track
    var s := 0.042 if not c.practice else 0.063
    var anchor := Vector2(1261,124 if not c.practice else 110)
    var origin := Vector2(210,1290) if not c.practice else Vector2(-1700,222)
    slant(1095,26,295,190 if not c.practice else 130,Color("081a2ddf"),19)
    var path_points := PackedVector2Array()
    for j in range(0,c.road.size(),4):
        path_points.append(anchor + (origin + c.road[j])*s)
    if c.looped:
        path_points.append(path_points[0])
    draw_polyline(path_points,Color("081b2c"),10.0,true)
    draw_polyline(path_points,Color("87a7ac"),4.5,true)
    for k in c.gates.size():
        var p: Vector2 = anchor + (origin + c.target(k))*s
        if k==run.splits.size():
            draw_circle(p,7.0+sin(app.seconds*6)*1.3,NIGHT)
            draw_circle(p,5.5,SUN if not run.missed else FLAME)
        else:
            draw_circle(p,2.5,MINT if k<run.splits.size() else PAPER)
    if app.stage.rival.visible:
        draw_circle(anchor+(origin+app.stage.rival.position)*s,5.5,AQUA,true,-1,true)
    var car: Vector2 = anchor+(origin+app.stage.player.position)*s
    draw_set_transform(car,app.stage.player.rotation)
    poly([10,0,-8,-7,-5,0,-8,7],NIGHT)
    poly([8,0,-6,-5,-3,0,-6,5],FLAME)
    reset_stylus()
    tx(1138,53,lang("练习场","PRACTICE") if c.practice else lang("海湾环线","BREAKWATER"),16,PAPER,1)
    if not c.practice:
        tx(1360,200,"0.64 KM",13,FOG,3,2)

func _hud() -> void:
    var d = app.driver
    var count: int = d.splits.size()
    var n: int = d.track.gates.size()
    _map(d)
    slant(27,24,354,132,Color("08192cf5"),23)
    slant(27,24,7,132,FLAME,23)
    tx(78,60,lang("已通过","GATES CLEARED"),19,MINT,1)
    tx(335,60,"%02d / %02d" % [count,n],21,PAPER,3,2)
    tx(55,116,Clock.clock_text(d.tick),49,PAPER,2,0,293)
    var cell := 276.0/n
    for j in n:
        box(54+j*cell,134,cell-4,5,MINT if j<count else Color("375061"))
    if not app.ghost.is_empty():
        slant(25,162,318,42,Color("08192ce3"),9)
        tx(49,190,lang("幽灵","GHOST") if app.ghost_on else lang("个人最好","BEST"),17,MINT,1)
        tx(323,191,Clock.clock_text(Clock.ticks(app.ghost.splits.back())),22,PAPER,3,2)
    if count>0 and app.stage.elapsed - app.stage.flash < 1.5:
        var stamp: Array = d.splits.back()
        var line := Clock.clock_text(Clock.ticks(stamp))
        var accent := MINT
        if not app.ghost.is_empty():
            var past: Array = app.ghost.splits[count-1]
            var gap := Clock.ticks(Clock.gap(stamp,past))/60.0
            var order := Clock.compare(stamp,past)
            var magnitude := "< 0.001 s" if gap<0.001 and order!=0 else "%.3f s" % gap
            line = ("+" if order>0 else ("−" if order<0 else ""))+magnitude
            accent = SUN if order>0 else MINT
        slant(569,114,292,47,Color("051931eb"),9)
        tx(600,145,"%02d" % count,23,FOG,3)
        tx(837,146,line,24,accent,3,2)
    _route(d)
    _speed(d)
    if not app.started:
        _grid(d)
    else:
        _keys(d)
        if d.missed:
            _warning(lang("漏过 %02d 号门","MISSED GATE %02d") % (count+1),
                lang("按 F 返回上道门，再按箭头方向补过","F to reset. Re-cross in the arrow direction."),FLAME)
        elif d.surface & Run.IMPACT or d.surface & Run.DIRT and absi(d.velocity)<155:
            _warning(lang("驶离赛道","OFF THE ROAD"),lang("转向驶回，或按 F 回到上一道门","Steer back in or press F to recover"),SUN)
        elif absf(angle_difference(d.yaw*TAU/4096.0,d.track.tangent(d.index).angle()))>2.0:
            _warning(lang("方向反了","WRONG WAY"),lang("掉头跟随路面箭头，或按 F 复位","Follow the arrows or press F to recover"),SUN)
        elif d.surface & Run.DIRT:
            slant(632,653,168,36,NIGHT)
            tx(720,678,lang("路肩减速","SLOW VERGE"),18,SUN,1,1)


func _route(d) -> void:
    var near: float = d.track.tangent(d.index).angle()
    var ahead: float = d.track.tangent(d.track.at_sample(d.index + 26)).angle()
    var delta := angle_difference(near,ahead)
    var bend := absf(delta)>0.25
    var upcoming: int = d.splits.size()+1
    var accent := FLAME if d.missed else (SUN if upcoming==d.track.gates.size() else MINT)
    var instruction := lang("直行","AHEAD")
    if bend:
        instruction = lang("右弯","RIGHT") if delta > 0 else lang("左弯","LEFT")
    if d.missed:
        instruction = lang("补门","RETURN")
    slant(604,29,220,62,Color("0b1b30ee"),11)
    tx(637,70,"%02d" % upcoming,27,accent,3)
    tx(761,69,instruction,20,PAPER,1,2,84)
    var target := -PI/2
    if d.missed:
        var p: Vector2 = d.track.target(d.splits.size()) - app.stage.player.position
        target = p.angle() + app.stage.rotation
    elif bend:
        target += 1.12*signf(delta)
    draw_set_transform(Vector2(795,60),target)
    chevron(0,0,19,accent)
    reset_stylus()


func _speed(d) -> void:
    var km := roundi(absf(float(d.velocity))*60.0*0.05*3.6/Course.SCALE)
    slant(1127,622,245,149,Color("0b1b30ed"),28)
    tx(1315,713,"%03d" % km,74,PAPER,2,2,166)
    tx(1320,710,"KM/H",15,MINT,1)
    tx(1191,651,"R" if d.velocity<0 else lang("速度","SPEED"),15,FOG,1)
    tx(1366,650,lang("刹车","BRAKE") if app.stage.player.brake else "41",16,FLAME,1,2)
    var rate := absf(float(d.velocity))/Run.TOP
    for j in 16:
        var col := Color("3b4e5e") if rate*16<j+0.1 else (FLAME if j>12 else AQUA)
        slant(1159+j*12.5,731,9,15,col,4)


func _grid(d) -> void:
    slant(421,227,583,108,Color("071928ef"),21)
    slant(421,227,8,108,FLAME,21)
    var title := lang("码头练习场","PIER PRACTICE") if d.track.practice else lang("海湾计时赛","BREAKWATER")
    tx(720,278,title,38,PAPER,2,1)
    var line := lang("沿路面箭头依次穿过 4 道门","Follow the arrows through 4 gates")
    if not d.track.practice:
        line = lang("追赶个人最好幽灵，依次穿过 12 道门","Chase your ghost through 12 gates") if not app.ghost.is_empty() else lang("跑完一圈，保存你的第一辆幽灵车","Complete one lap to set your ghost")
    tx(720,315,line,21,MINT,1,1,495)
    slant(459,647,508,75,NIGHT)
    keycap(508,670,84,"W / ↑",true)
    tx(613,695,lang("加速起跑，起步即计时","Accelerate to start the clock"),24,PAPER,1,0,320)
    slant(409,735,610,40,Color("0b1c2bef"),10)
    tx(720,763,lang("A D 转向     S 刹车     F 复位     R 重开     空格 暂停",
        "A D   STEER      S   BRAKE      F   RESET      R   RETRY      SPACE   PAUSE"),18,PAPER,1,1,642)
    _keys(d)


func _keys(d) -> void:
    slant(34,635,243,130,Color("091a2be8"),24)
    var y := 651.0
    var bits: int = d.moves.back() if not d.moves.is_empty() else 0
    for pair in [["A",4],["W",1],["S",2],["D",8]]:
        var x := 76+["A","W","S","D"].find(pair[0])*44
        keycap(x,y,37,pair[0],bool(bits&pair[1]))
    tx(68,715,lang("F 复位     R 重开","F  RESET    R  RETRY"),16,PAPER,1)
    tx(59,746,lang("空格 暂停","SPACE  PAUSE"),16,MINT,1)
    if not app.ghost.is_empty():
        tx(251,746,lang("G 幽灵","G  GHOST"),15,AQUA,1,2)
        zone("ghost",173,721,95,37)
    zone("pause",51,721,122,37)
    zone("rescue",59,688,75,34)
    zone("retry",144,688,95,34)


func _warning(title: String,sub: String,accent: Color) -> void:
    slant(429,184,565,92,NIGHT)
    slant(429,184,9,92,accent)
    tx(720,223,title,28,accent,1,1)
    tx(720,255,sub,19,PAPER,1,1,509)

func _pause() -> void:
    box(0,0,1440,810,Color("051422a4"))
    slant(325,138,720,522,Color("091a2cf9"),71)
    mark(456,201)
    tx(540,240,lang("已暂停","PAUSED"),55,PAPER,2)
    tx(452,299,lang("计时已停止，继续后重新按住油门。","Clock stopped. Reapply throttle after resuming."),22,MINT,1,0,510)
    tx(450,351,lang("W 加速     A D 转向     S 刹车","W  GAS      A D  STEER      S  BRAKE"),21,PAPER,0)
    tx(450,389,lang("F 回上道门     G 幽灵     M 音效","F  RESET      G  GHOST      M  SOUND"),21,PAPER,0)
    button(450,443,500,lang("继续驾驶","Resume"),"resume","SPACE",true)
    button(441,526,241,lang("重开","Retry"),"retry","R")
    button(697,526,241,lang("主菜单","Menu"),"home","ESC")
    utilities()


func _timeout() -> void:
    box(0,0,1440,810,Color("051422ae"))
    slant(352,217,674,363,NIGHT,56)
    tx(720,304,lang("本轮时间到","SESSION LIMIT"),40,PAPER,2,1)
    tx(720,374,lang("已驾驶 5 分钟，未跑完的圈不会保存。","Five minutes elapsed. Incomplete laps never replace a best."),21,MINT,1,1,597)
    button(445,443,239,lang("重开","Retry"),"retry","R",true)
    button(725,443,239,lang("主菜单","Menu"),"home","ESC")


func _finish() -> void:
    var d = app.driver
    var practice: bool = d.track.practice
    var stamps: Array = app.photo.stamps
    var time := Clock.clock_text(Clock.ticks(stamps[0]))
    box(0,0,1440,810,Color("081a30b6"))
    slant(183,80,1001,646,Color("07192df9"),92)
    slant(274,80,556,8,FLAME,0)
    slant(844,80,92,8,PAPER,0)
    flag(328,137,9)
    var line := lang("码头练习完成","PRACTICE COMPLETE") if practice else lang("计时赛完赛","LAP COMPLETE")
    if app.best_written:
        line = lang("新个人纪录","NEW PERSONAL BEST")
    tx(398,166,line,32,MINT,1)
    tx(1156,163,"%02d / %02d" % [d.splits.size(),d.track.gates.size()],26,PAPER,3,2)
    tx(300,285,time,103,PAPER,2,0,560)
    var comparison := lang("已完赛","FINISHED")
    var fine := lang("练习不写入个人最好","Practice laps are not saved")
    if stamps.size()==2:
        var seconds := Clock.ticks(Clock.gap(stamps[0],stamps[1]))/60.0
        if app.photo.winner==-1:
            comparison = lang("平局","EXACT TIE")
        else:
            var lead: bool = app.photo.winner==0
            comparison = ("−" if lead else "+") + ("< 0.001 s" if seconds<0.001 else "%.3f s" % seconds)
        fine = lang("原纪录   ","OLD BEST  ")+Clock.clock_text(Clock.ticks(stamps[1]))
    elif not practice:
        comparison = lang("首次完赛","FIRST LAP")
        fine = lang("本次未保存","Not saved") if app.save_error else lang("下圈可挑战这条幽灵","Your ghost is ready to race")
    tx(1135,242,comparison,33,SUN,1,2,247)
    tx(1135,284,fine,17,FOG,1,2,248)
    rules(301,328,852)
    tx(311,377,lang("分段用时","SECTORS"),21,FOG,1)
    var groups := 2 if practice else 3
    var count := floori(d.splits.size()/float(groups))
    var from := [0,0,1]
    for i in groups:
        var x := 308.0+(807.0/groups)*i
        var last: Array = d.splits[(i+1)*count-1]
        var span := Clock.ticks(Clock.gap(last,from))
        tx(x,420,"%02d — %02d" % [i*count+1,(i+1)*count],19,MINT,3)
        tx(x,463,Clock.clock_text(span),31,PAPER,3)
        from = last
    rules(293,497,849)
    var status := lang("按空格查看车身中心冲线的确切时刻。","Press Space to inspect the exact center crossing.")
    if app.save_error:
        status = lang("未能保存纪录，请检查本机存储空间和目录权限。","Record not saved. Check local storage and permissions.")
    tx(297,548,status,21,SUN if app.save_error else FOG,1,0,810)
    button(278,599,300,lang("开始计时赛","Time trial") if practice else lang("再跑一圈","Race again"),
        "trial" if practice else "retry","ENTER",true)
    button(601,599,276,lang("终点慢放","Replay"),"review","SPACE")
    button(903,599,222,lang("主菜单","Menu"),"home","ESC")
