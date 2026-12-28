extends SceneTree
## White-box checks augment the portable public timing contract. Only the
## scratch copy next to the runner output receives test data.
const Entry = preload("res://main.tscn")
const Run = preload("res://core/drive.gd")
const Timing = preload("res://core/timing.gd")
const Replay = preload("res://core/replay.gd")
const Sprint = preload("res://core/straight.gd")
const History = preload("res://core/record.gd")
var app
var pressed := 0
var scratch := ""
var results := {"actions":{}, "runs":{}, "isolated":{}, "storage":{}}
var cases: Dictionary


func _initialize() -> void:
    main.call_deferred()


func check(group: String, label: String, ok: bool) -> void:
    if not ok:
        print("CHECK FAILED ",group," ",label)
    results[group][label] = ok


func event(code: int, down: bool) -> void:
    var e := InputEventKey.new()
    e.keycode = code
    e.pressed = down
    app._input(e)


func tap(code: int) -> void:
    event(code,true)
    event(code,false)


func apply_mask(mask: int) -> void:
    for bit in 4:
        if (pressed^mask) & (1<<bit):
            event([KEY_W,KEY_S,KEY_A,KEY_D][bit],bool(mask & (1<<bit)))
    if mask & Run.RESCUE:
        tap(KEY_F)
    pressed = mask & 15


func drive(mask: int) -> void:
    apply_mask(mask)
    app._physics_process(1.0/60.0)
    if app.page=="drive":
        app.stage.present(1.0/60.0,0.5,app.ghost_on)


func launch() -> void:
    if app:
        app.free()
    app = Entry.instantiate()
    app.vault.path = scratch
    root.add_child(app)
    app.set_physics_process(false)
    pressed = 0


func digest() -> String:
    return FileAccess.get_sha256(scratch)


func write_probe(path: String,tape: Dictionary) -> void:
    var f := FileAccess.open(path,FileAccess.WRITE)
    var data := JSON.stringify(tape)
    f.store_string(data.sha256_text()+"\n"+data)
    f.close()


func challenge_bad_file(winner: Dictionary) -> void:
    var bad := scratch+".probe"
    var course = app.courses[1]
    var vault := History.new(bad)
    for test in ["old track","position","clock","keys","short","after finish","out of bounds","numeric version","array version","map version","invalid key type"]:
        var tmp := winner.duplicate(true)
        match test:
            "numeric version":
                tmp.version = 7
            "array version":
                tmp.version = ["wrong"]
            "map version":
                tmp.version = {}
            "invalid key type":
                tmp.moves[20] = [0]
            "old track":
                tmp.version = "tideline.cove/0"
            "position":
                tmp.states[50][1] += 2
            "clock":
                tmp.splits[-1][0] -= 1
            "keys":
                tmp.moves[1] = 2
            "short":
                tmp.moves.resize(5)
            "after finish":
                tmp.moves.append(1)
            "out of bounds":
                tmp.moves[5] = -1
        write_probe(bad,tmp)
        check("storage","reject "+test,vault.best(course).is_empty())
    var f := FileAccess.open(bad,FileAccess.WRITE)
    f.store_string("0".repeat(64)+"\n"+JSON.stringify(winner))
    f.close()
    check("storage","reject bad digest",vault.best(course).is_empty())
    f = FileAccess.open(bad,FileAccess.WRITE)
    f.store_string("incomplete")
    f.close()
    check("storage","reject truncated",vault.best(course).is_empty())
    write_probe(bad+".bak",winner)
    check("storage","backup recovery",vault.best(course)==winner and vault.recovered)
    check("storage","no practice ghost",vault.best(app.courses[0]).is_empty())


func outside_finish(stored: Dictionary) -> void:
    # A real sequence around the upper endpoint of the last finite gate.
    var run := Run.new(app.courses[1])
    for k in 1011:
        run.step(int(stored.moves[k]))
    for k in 34:
        run.step(5 if k<10 else 1)
    var missed: bool = run.missed and run.splits.size()==11 and run.pos.x>0
    run.step(16)
    var turns := [5,1,5,9,1,5,9,5,1,5,9]
    for mask in turns:
        for k in 12:
            run.step(mask)
    check("actions","around finish then back",missed and run.complete() and run.tick==1178)
    if not run.complete():
        return
    var replay := Replay.new([run.tape(),stored],false,0.0,run.track.gates.back())
    app.booth.install(replay)
    replay.seek(1042.1)
    app.booth.update_view()
    check("actions","no false finish image",replay.distance(0)>0.0 and not replay.passed(0) and app.booth.recovering[0] and not app.booth.cars[0].visible)
    var valid := true
    for j in 451:
        replay.seek(lerpf(replay.start,replay.stop,j/450.0))
        app.booth.update_view()
        for i in 2:
            if not replay.passed(i) and app.booth.lane_visible[i]:
                valid = valid and app.booth.cars[i].position.x<app.booth.X and replay.in_gate_width(i,replay.cursor)
    check("actions","no off-axis projection",valid)
    replay.jump(0)
    app.booth.update_view()
    check("actions","repaired finish image",app.booth.cars[0].visible and replay.passed(0) and is_equal_approx(app.booth.cars[0].position.x,app.booth.X))


func narrow_finish(win: Dictionary) -> void:
    # Release the throttle for just the last step of the real chase.
    var rival := Run.new(app.courses[1])
    for j in win.moves.size():
        rival.step(win.moves[j] if j<win.moves.size()-1 else 0)
    check("actions","same tick on bay",rival.complete() and rival.tick==1039 and rival.splits.back()==[1038,63,115])
    if not rival.complete():
        return
    var photo := Replay.new([win,rival.tape()],false,0.0,rival.track.gates.back())
    app.photo = photo
    app.change("photo")
    check("actions","zoom at first hit",photo.winner==0 and photo.magnified and photo.passed(0) and not photo.passed(1) and app.booth.lane_visible[1] and app.booth.cars[1].position.x<=app.booth.X-40.0)
    var first := photo.cursor
    tap(KEY_K)
    check("actions","narrow step",photo.cursor>first and not photo.passed(1))
    tap(KEY_2)
    app.booth.update_view()
    check("actions","zoom at second hit",photo.passed(0) and photo.passed(1) and app.booth.lane_visible[0] and app.booth.cars[0].position.x>app.booth.X and app.booth.cars[1].position.x==app.booth.X)
    var flipped := Replay.new([rival.tape(),win])
    app.booth.install(flipped)
    check("actions","zoom in reverse order",flipped.winner==1 and app.booth.lane_visible[0] and app.booth.cars[0].position.x<=app.booth.X-40.0)


func display_limits() -> void:
    var dock = app.courses[0]
    var pin: Array = dock.pins.back()
    var x: int = pin[1]*64
    var y: int = (pin[2]+pin[4])*32
    var tape := {"states":[[x-1,y,0,811,0,0,0,0],[x+810,y,0,811,0,0,1,0]],"splits":[[0,1,811]]}
    var photo := Replay.new([tape],false,pin[1],dock.gates.back())
    photo.seek(photo.cursor-0.000005)
    check("actions","subpixel before nonzero finish",not photo.passed(0) and absf(photo.distance(0)+0.000063359375)<1.0e-10)
    check("actions","valid end tangent",dock.tangent(dock.road.size()+5).is_normalized())
    var fixed := {"states":[[-2,0,0,2,0,0,0,0],[0,0,0,2,0,0,1,0]],"splits":[[1,0,1]]}
    var other := {"states":[[-3,0,0,2,0,0,0,0],[-1,0,0,2,0,0,0,0],[1,0,0,2,0,0,1,0]],"splits":[[1,1,2]]}
    var exact := Replay.new([fixed,other])
    exact.jump(1)
    app.booth.install(exact)
    check("actions","exact tick sample held",exact.magnified and exact.winner==0 and exact.passed(0) and exact.distance(0)==0.0 and app.booth.cars[0].position.x==app.booth.X)
    var a := {"states":[[-499,0,0,500,0,0,0,0],[1,0,0,500,0,0,1,0]],"splits":[[0,499,500]]}
    var b := {"states":[[-501,0,0,500,0,0,0,0],[-1,0,0,500,0,0,0,0],[499,0,0,500,0,0,1,0]],"splits":[[1,1,500]]}
    var adjacent := Replay.new([a,b])
    app.booth.install(adjacent)
    var early: bool = adjacent.magnified and adjacent.winner==0 and adjacent.passed(0) and not adjacent.passed(1) and app.booth.cars[1].position.x<=app.booth.X-40.0
    adjacent.jump(1)
    app.booth.update_view()
    check("actions","adjacent ticks",early and adjacent.passed(1) and adjacent.distance(0)>0 and app.booth.cars[1].position.x==app.booth.X)


func oblique_finish() -> void:
    # Finite gate and legitimate diagonal motion just inside the lower endpoint.
    var line := [0,Vector2i(0,-10944),Vector2i(0,10944)]
    var tapes := []
    for row in [[-390,0,390,0],[-390,11072,360,10822]]:
        var progress := []
        var p := Vector2i(row[0],row[1])
        var q := Vector2i(row[2],row[3])
        Timing.step_progress(progress,0,p,q,[line])
        tapes.append({"states":[[p.x,p.y,0,800,0,0,0,0],[q.x,q.y,0,800,0,0,1,0]],"splits":progress})
    var photo := Replay.new(tapes,false,0.0,line)
    app.booth.install(photo)
    check("actions","narrow shoulder hidden",photo.stamps==[[0,1,2],[0,13,25]] and photo.magnified and not app.booth.lane_visible[1])
    photo.seek(0.512)
    app.booth.update_view()
    check("actions","narrow shoulder return",not photo.passed(1) and app.booth.lane_visible[1] and app.booth.cars[1].position.x<=app.booth.X-10.0)


func rotate_backup(win: Dictionary) -> void:
    var course = app.courses[1]
    var path := scratch+".replace"
    var vault := History.new(path)
    var old := {}
    var good := true
    for name in ["base","brake","chase"]:
        var run := Run.new(course)
        for mask in cases.laps[name]:
            run.step(int(mask))
        good = good and vault.save_if_better(run) and vault.best(course)==run.tape()
        if not old.is_empty():
            good = good and vault.read_verified(path+".bak",course)==old
        old = run.tape()
    check("storage","three consecutive records",good and vault.best(course)==win)
    var f := FileAccess.open(path,FileAccess.WRITE)
    f.store_string("incomplete")
    f.close()
    var before := vault.best(course)
    var valid: bool = vault.recovered and not before.is_empty()
    var again := Run.new(course)
    for mask in win.moves:
        again.step(mask)
    check("storage","replace after recovery",valid and vault.save_if_better(again) and vault.best(course)==win and vault.read_verified(path+".bak",course)==before)


func inspect_strip() -> void:
    tap(KEY_3)
    var p = app.photo
    check("actions","lab keys",app.page=="photo" and p.strip and p.winner==1)
    check("actions","lab inputs",p.tapes[0].moves==Sprint.controls(40) and p.tapes[1].moves==Sprint.controls(41))
    check("actions","lab B ahead",p.passed(1) and not p.passed(0) and abs(p.distance(1))<0.0001 and abs(p.distance(0)+0.2)<0.0001)
    check("actions","lab exact gap",Timing.gap(p.stamps[0],p.stamps[1])==[0,1,55])
    check("actions","lab markers",app.booth.cars[0].position.x<app.booth.cars[1].position.x and app.booth.lane_visible==[true,true])
    tap(KEY_1)
    check("actions","lab A later",p.passed(1) and p.passed(0) and abs(p.distance(0))<0.0001)
    tap(KEY_J)
    check("actions","lab substep",not p.passed(0) and p.passed(1))
    tap(KEY_2)
    tap(KEY_SPACE)
    var t: float = p.cursor
    p.advance(1)
    check("actions","lab plays",p.playing and p.cursor>t and not p.passed(0))
    tap(KEY_SPACE)
    t = p.cursor
    p.advance(1)
    check("actions","lab pause",p.cursor==t and not p.playing)
    app.booth.scrub(85)
    check("actions","scrub start",p.cursor==p.start and not p.passed(1))
    app.booth.scrub(1355)
    check("actions","scrub end",is_equal_approx(p.cursor,p.stop) and p.passed(0))
    tap(KEY_ESCAPE)


func trip(name: String) -> Dictionary:
    var seen := false
    var recovered := false
    var visible := false
    var timeline := true
    for mask in cases.laps[name]:
        if app.page!="drive":
            break
        drive(int(mask))
        if app.driver.missed and app.driver.splits.size()==1:
            seen = true
        if int(mask)==16 and app.driver.splits.size()==1 and not app.driver.missed:
            recovered = bool(app.driver.surface & Run.RESET)
        if app.stage.rival.visible:
            visible = true
            var point := Replay.position(app.ghost,app.stage.render_tick)/64.0
            timeline = timeline and point.distance_to(app.stage.rival.position)<0.001
    apply_mask(0)
    check("actions","finish "+name,app.page=="result" and app.driver.complete())
    if name=="dock":
        check("actions","miss then recover",seen and recovered and app.driver.splits.size()==4)
    if name=="chase" and app.ghost_on:
        check("isolated","ghost trajectory",visible and timeline)
    if not results.runs.has(name):
        results.runs[name] = app.driver.tape()
    return app.driver.tape()


func main() -> void:
    var args := OS.get_cmdline_user_args()
    scratch = args[1]+".pb"
    if FileAccess.file_exists(scratch):
        quit(2)
        return
    cases = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
    launch()
    check("actions","home",app.page=="home" and app.best.is_empty())
    tap(KEY_4)
    check("actions","help",app.page=="help")
    tap(KEY_ESCAPE)
    inspect_strip()
    tap(KEY_1)
    for j in 10:
        drive(0)
    check("actions","wait for input",app.driver.tick==0 and not app.started)
    trip("dock")
    check("storage","practice no save",not FileAccess.file_exists(scratch))
    tap(KEY_SPACE)
    check("actions","solo photo",app.page=="photo" and abs(app.photo.distance(0))<0.001)
    tap(KEY_ESCAPE)
    tap(KEY_ENTER)
    for i in 28:
        drive(2)
    var behind: bool = app.driver.pos.x<0
    for i in 50:
        drive(1)
    apply_mask(0)
    check("actions","launch reverse re-cross",behind and app.driver.pos.x>0 and not app.driver.missed and app.driver.splits.is_empty())
    tap(KEY_R)
    var first := trip("base")
    var first_hash := digest()
    check("storage","first save",app.best_written and not first_hash.is_empty())
    tap(KEY_R)
    check("storage","retry preserves",app.page=="drive" and not app.started and digest()==first_hash)
    for j in 60:
        drive(1)
    apply_mask(0)
    tap(KEY_SPACE)
    for j in 13:
        drive(0)
    check("actions","pause",app.page=="pause" and app.driver.tick==60)
    tap(KEY_SPACE)
    check("actions","resume",app.page=="drive" and app.driver.tick==60)
    tap(KEY_R)
    check("storage","abandon preserves",digest()==first_hash)
    var ghost_passed := false
    for i in 250:
        drive(1 if i==0 else 0)
        if app.stage.rival.visible and app.ghost.states[i][6]>0:
            ghost_passed = true
    check("isolated","no trigger",ghost_passed and app.driver.splits.is_empty())
    tap(KEY_R)
    var echo := trip("base")
    check("isolated","same lane no contact",echo==first and not app.best_written and app.photo.winner==-1)
    check("storage","tie unchanged",digest()==first_hash)
    tap(KEY_R)
    var win := trip("chase")
    var winner_hash := digest()
    check("storage","faster replaces",app.best_written and winner_hash!=first_hash and FileAccess.get_sha256(scratch+".bak")==first_hash)
    tap(KEY_SPACE)
    check("actions","duel verdict",app.page=="photo" and app.photo.winner==0 and app.photo.passed(0) and not app.photo.passed(1))
    check("actions","old PB retained in review",app.photo.tapes[1]==first)
    tap(KEY_2)
    check("actions","duel second",app.photo.passed(0) and app.photo.passed(1) and abs(app.photo.distance(1))<0.001)
    tap(KEY_1)
    check("actions","duel first",app.photo.passed(0) and not app.photo.passed(1) and abs(app.photo.distance(0))<0.001)
    tap(KEY_R)
    tap(KEY_G)
    var hidden := trip("chase")
    check("isolated","same inputs hidden",not app.ghost_on and hidden==win and not app.stage.rival.visible)
    tap(KEY_R)
    tap(KEY_G)
    trip("brake")
    check("storage","slower unchanged",not app.best_written and app.photo.winner==1 and digest()==winner_hash)
    launch()
    check("storage","reload",app.best==win and digest()==winner_hash)
    tap(KEY_2)
    check("storage","second launch ghost",app.ghost==win and app.driver.splits.is_empty())
    challenge_bad_file(win)
    outside_finish(win)
    narrow_finish(win)
    display_limits()
    oblique_finish()
    rotate_backup(win)
    var f := FileAccess.open(args[1],FileAccess.WRITE)
    f.store_string(JSON.stringify(results))
    f.close()
    print("SESSION actions=%d ghost=%d storage=%d tapes=%d" % [
        results.actions.size(),results.isolated.size(),results.storage.size(),results.runs.size()])
    quit()
