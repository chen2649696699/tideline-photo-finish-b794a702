extends SceneTree
## Optional one-time fixture generator. The judge reads the resulting fixed inputs;
## the final game neither contains this pilot nor consults the fixtures.
const Course = preload("res://core/course.gd")
const Run = preload("res://core/drive.gd")


func mask_at(run, look: float) -> int:
    var course = run.track
    var target: Vector2 = course.road[course.at_sample(run.index+roundi(look/15.0))]
    var angle := (target-Vector2(run.pos)/64.0).angle()
    var desired := angle_difference((run.yaw+run.steering*0.75)*TAU/4096.0,angle)
    return (1 | (4 if desired<0 else 8)) if absf(desired)>0.105 else 1


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size()!=1 or FileAccess.file_exists(args[0]):
        push_error("Supply a fresh output file after --")
        quit(2)
        return
    var f := FileAccess.open(args[0],FileAccess.WRITE)
    f.store_csv_line(["route","first_tick","count","mask"])
    for row in [["dock",360.0],["base",220.0],["chase",480.0],["brake",360.0]]:
        var run := Run.new(Course.new(row[0]=="dock"))
        if row[0]=="dock":
            for j in 209:
                run.step(1)
            run.step(16)
        var mask := 0
        for j in 2400:
            if run.complete():
                break
            if j%12==0:
                mask=mask_at(run,row[1])
            run.step(2 if row[0]=="brake" and j>=97 and j<112 else mask)
        if not run.complete():
            quit(2)
            return
        var first := 0
        for j in range(1,run.tick+1):
            if j==run.tick or run.moves[first]!=run.moves[j]:
                f.store_csv_line([row[0],str(first),str(j-first),str(run.moves[first])])
                first=j
        print(row[0]," ",run.tick," ",run.splits.back())
    f.close()
    quit()
