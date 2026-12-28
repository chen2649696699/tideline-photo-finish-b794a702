extends "res://ui/panel.gd"
## A synchronized, longitudinal projection. Both lanes use a common clock and scale.
const Coupe = preload("res://art/coupe.gd")
const Clock = preload("res://core/timing.gd")
const Replay = preload("res://core/replay.gd")
const Run = preload("res://core/drive.gd")
const X = 738.0
const START = 85.0
const END = 1355.0

var photo
var projection := 1.0
var cars := []
var crosshairs: Node2D
var lane_visible := [false,false]
var recovering := [false,false]


func _ready() -> void:
    init_fonts()
    for i in 2:
        var car := Coupe.new()
        car.configure(i==1)
        car.comparison = true
        car.beacon = true
        add_child(car)
        cars.append(car)
    crosshairs = Node2D.new()
    add_child(crosshairs)
    crosshairs.draw.connect(_lines)


func install(replay) -> void:
    photo = replay
    projection = 178.0 if photo.strip else 1.0
    if not photo.strip and photo.stamps.size()==2:
        var at := minf(Clock.ticks(photo.stamps[0]),Clock.ticks(photo.stamps[1]))
        var span := 0.0
        for i in photo.tapes.size():
            if i==photo.winner:
                continue
            # In a sub-two-tick duel the rival can still be on the shoulder
            # when the winner hits. Size the zoom for its imminent legal hit,
            # but keep the off-line car hidden until it enters the finite gate.
            if not photo.magnified and not photo.in_gate_width(i,at):
                continue
            var state: Array = photo.tapes[i].states[floori(at)]
            var dist: float = photo.distance(i,at)
            if dist<0.0 and state[6]>=photo.tapes[i].splits.size()-1:
                span = maxf(span,absf(dist))
        if photo.magnified and span>0.0:
            projection = 56.0/span
        else:
            projection = clampf(260.0/maxf(1.0,span),0.34,1.3)
    hot = ""
    zones.clear()
    update_view()


func scrub(x: float) -> void:
    photo.seek(lerpf(photo.start,photo.stop,clampf((x-START)/(END-START),0,1)))
    update_view()


func _y(i: int) -> float:
    return 337 if photo.tapes.size()==1 else 256+i*159


func update_view() -> void:
    for i in 2:
        var car = cars[i]
        car.visible = i < photo.tapes.size()
        lane_visible[i] = false
        recovering[i] = false
        if not car.visible:
            continue
        var states: Array = photo.tapes[i].states
        var j := clampi(floori(photo.cursor),0,states.size()-1)
        var distance: float = photo.distance(i)
        var in_sector: bool = photo.strip or states[j][6]>=photo.tapes[i].splits.size()-1
        var after: Array = states[mini(j+1,states.size()-1)]
        var cut: bool = (after[7]&Run.RESET)!=0
        # The extended x-plane is wider than the gate. A driver can go around
        # its end, then return. Never show a false crossing in the flat view.
        if in_sector and not photo.strip and not photo.passed(i):
            recovering[i] = cut or distance>=0.0 or not photo.in_gate_width(i,photo.cursor) or (after[7]&Run.MISSED and after[0]>=photo.line_x*64.0)
        var travel: float = distance * projection
        if photo.focus>=0 and Clock.compare(photo.stamps[photo.focus],photo.stamps[i])==0:
            travel = 0.0
        if photo.magnified and absf(travel)>218.0:
            # Same smooth edge compression in both lanes. The central scale is
            # linear and the line stays at zero even for a subpixel margin.
            var margin := absf(travel)-218.0
            travel = signf(travel)*(218.0+68.0*margin/(68.0+margin))
        car.visible = in_sector and absf(travel)<=292 and not cut and not recovering[i]
        lane_visible[i] = car.visible
        if car.visible:
            car.position = Vector2(X+travel,_y(i))
            car.rotation = Replay.angle(photo.tapes[i],photo.cursor)
            car.scale = Vector2(1.48,1.48) if photo.strip else Vector2.ONE
    queue_redraw()
    crosshairs.queue_redraw()


func _lines() -> void:
    for i in photo.tapes.size():
        if not lane_visible[i]:
            continue
        var center: Vector2 = cars[i].position
        var y := _y(i)
        var accent := SUN if i==0 else MINT
        crosshairs.draw_line(Vector2(X,y-62),Vector2(X,y+62),NIGHT,5.0,true)
        crosshairs.draw_line(Vector2(X,y-62),Vector2(X,y+62),PAPER,1.8,true)
        crosshairs.draw_line(center-Vector2(0,43),center+Vector2(0,43),accent,2,true)
        crosshairs.draw_circle(center,7,NIGHT,true,-1,true)
        crosshairs.draw_circle(center,4,accent,true,-1,true)
        crosshairs.draw_line(Vector2(X,y+50),Vector2(center.x,y+50),accent,3,true)


func _draw() -> void:
    zones.clear()
    if photo==null:
        return
    shade(0,0,1440,810,Color("102c41"),Color("081529"))
    for j in 35:
        stroke(j*46-235,810,j*46+67,0,1,Color("8afee70a"))
    mark(68,48,1.0)
    tx(141,81,lang("终点实验室","PHOTO LAB") if photo.strip else lang("终点慢放","PHOTO FINISH"),40,PAPER,2)
    if photo.strip:
        tx(71,124,lang("直道对照   /   加速 40 或 41 步，连续制动 6 步后恢复加速",
            "STRAIGHT   /   Brake for 6 ticks after accelerating for 40 or 41 ticks, then accelerate again."),19,FOG,1,0,766)
    elif photo.magnified:
        tx(71,124,lang("近距判读   /   同步放大，两端压缩，完赛后停在末次采样点",
            "CLOSE FINISH   /   Shared zoom, compressed edges. Cars hold their last sample."),19,MINT,1,0,764)
    else:
        tx(71,124,lang("冲线对照   /   按真实计时并排投影，完赛后停在末次采样点",
            "LAP   /   Common clock. Each car holds its last sample after finishing."),19,FOG,1,0,764)
    _verdict()
    box(57,161,1326,349,Color("08182a"))
    box(61,165,1318,341,Color("162f42"))
    box(362,165,752,341,Color("22394d"))
    if photo.tapes.size()==2:
        box(61,333,1318,4,NIGHT)
    for i in photo.tapes.size():
        _lane(i)
    flag(X-13,153,6.5,4,3)
    _ruler()
    _controls()
    if app.seconds < app.pill_until:
        toast(650)


func _verdict() -> void:
    var group: bool = photo.stamps.size()==2
    var caption := lang("单车计时","SOLO")
    var result := Clock.clock_text(Clock.ticks(photo.stamps[0]))
    if group:
        var delta := Clock.gap(photo.stamps[0],photo.stamps[1])
        if photo.winner<0:
            caption = lang("完全相同","EXACT TIE")
            result = "0 s"
        else:
            caption = lang("先过线  ","FIRST  ") + _name(photo.winner)
            if photo.strip:
                result = Clock.fraction(Clock.stamp(0,delta[1],delta[2]*60))+" s"
            else:
                var gap := Clock.ticks(delta)/60.0
                result = ("%.6f s" if gap<0.01 else "%.3f s") % gap
                if gap<0.000001:
                    result = "< 0.000001 s"
    tx(1363,56,caption,20,MINT,1,2,415)
    tx(1361,122,result,56,PAPER,2,2,454)


func _name(i: int) -> String:
    if photo.strip:
        return (lang("加速 %d 步","%d TICKS") % (40+i))
    return lang("本圈","THIS LAP") if i==0 else lang("原纪录","OLD BEST")


func _lane(i: int) -> void:
    var y := _y(i)
    var focus: bool = photo.focus==i
    var active := hot == ("first" if i==0 else "second")
    var tint := SUN if i==0 else MINT
    if active or focus:
        box(61,y-66,5,132,tint)
    keycap(94,y-42,33,str(i+1),focus or active)
    tx(146,y-17,_name(i),25,tint,1,0,192)
    var exact := Clock.fraction(photo.stamps[i])
    tx(91,y+30,exact+lang(" 步"," ticks"),20,PAPER,3,0,250)
    if photo.strip:
        var s: Array = photo.stamps[i]
        tx(92,y+56,"= %d + %d/%d" % s,16,FOG,3)
    zone("first" if i==0 else "second",63,y-68,294,134)
    for j in range(-7,8):
        var x := X+j*49
        box(x,y-58,1,116,Color("31485c"))
        box(x,y-61,1.2,9,FOG)
        box(x,y+52,1.2,9,FOG)
        if j%2==0:
            box(x-9,y,19,2,Color("71859266"))
    box(X-2,y-65,4,130,PAPER)
    if not lane_visible[i]:
        var line := lang("尚未进入终点区","OUTSIDE FINISH SECTOR") if not photo.passed(i) else lang("已通过终点","FINISHED")
        if recovering[i]:
            line = lang("偏出门线或正在复位","OFF LINE / RECOVERING")
        tx(X-33,y+7,line,18,FOG,1,2,291)
    var passed: bool = photo.passed(i)
    dot(1153,y-21,6,tint if passed else Color("4b6575"))
    var status := lang("已冲线","CROSSED") if passed else lang("未到线","WAITING")
    if passed and i==photo.winner and not photo.strip:
        status = lang("率先冲线","FIRST ACROSS")
    tx(1171,y-13,status,21,tint if passed else FOG,1,0,195)
    var label := Clock.clock_text(Clock.ticks(photo.stamps[i]))
    if photo.strip or photo.magnified:
        label = "%.6f s" % (Clock.ticks(photo.stamps[i])/60.0)
    tx(1144,y+28,label,26,PAPER,3,0,208)


func _ruler() -> void:
    var now: float = photo.cursor
    var label := (("%.8f" if photo.magnified else "%.5f") % now) + lang(" 步"," ticks")
    if photo.focus>=0:
        label = Clock.fraction(photo.stamps[photo.focus])+lang(" 步"," ticks")
    if photo.strip:
        label += lang("   ·   第 52 步","   /   TICK 52")
    tx(82,558,lang("定位   ","CURSOR   ")+label,20,PAPER,1,0,420)
    var key := lang("白线是终点。读车身中心点，两车分轨显示。","White line = finish. Compare the two center dots.")
    if photo.tapes.size()==1:
        key = lang("白线为终点，亮点为车身中心。","The center dot crosses the white finish line.")
    tx(1355,558,key,18,FOG,0,2,810)
    var ratio: float = (now-photo.start)/(photo.stop-photo.start)
    var cursor := lerpf(START,END,ratio)
    box(START,596,END-START,6,Color("385264"))
    box(START,596,cursor-START,6,AQUA)
    for j in 101:
        var x := lerpf(START,END,j/100.0)
        box(x,579 if j%10==0 else 586,1.5,13 if j%10==0 else 6,Color("6b8593"))
    for i in photo.tapes.size():
        var f: float = (Clock.ticks(photo.stamps[i])-photo.start)/(photo.stop-photo.start)
        var a := lerpf(START,END,f)
        var color := SUN if i==0 else MINT
        var offset := -16 if i==0 else 16
        box(a-1,571,2.5,43,color)
        stroke(a,614,a+offset,625,1.5,color)
        tx(a+offset,643,str(i+1),17,color,1,1)
    dot(cursor,599,12,NIGHT)
    dot(cursor,599,8,PAPER)
    zone("seek",START-10,568,END-START+20,70)


func _controls() -> void:
    button(76,690,275,lang("暂停","Pause") if photo.playing else lang("慢放","Play"),"play","SPACE",true)
    keycap(396,688,76,"←  →")
    keycap(396,727,76,"J   K")
    tx(489,710,lang("移动标尺","Scrub"),18,PAPER,1)
    var fine := lang("微调 1/256 步","Step 1/256 tick") if photo.fine_step>=1.0/256.0 else lang("微调 1/32 时差","Step 1/32 of gap")
    tx(489,749,fine,18,PAPER,1)
    keycap(763,688,75,"1   2" if photo.tapes.size()==2 else "1")
    keycap(763,727,75,"R")
    tx(858,710,lang("定位冲线","Jump to crossing"),18,PAPER,1)
    tx(858,749,lang("从头慢放","Replay") if photo.strip else lang("重新起跑","Retry"),18,PAPER,1)
    button(1105,691,240,lang("返回","Back"),"back","ESC")
