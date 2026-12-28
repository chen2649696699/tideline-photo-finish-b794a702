extends RefCounted
## Pure sampling for the ghost and the finish camera. Never advances a driver.
const Course = preload("res://core/course.gd")
const Timing = preload("res://core/timing.gd")
const Run = preload("res://core/drive.gd")

var tapes: Array
var stamps: Array
var strip := false
var line_x := 0.0
var start := 0.0
var stop := 0.0
var cursor := 0.0
var focus := -1
var playing := false
var winner := -1
var magnified := false
var coarse_step := 1.0
var fine_step := 1.0/256.0
var lower_y := -Course.EDGE * Course.SCALE
var upper_y := Course.EDGE * Course.SCALE


func _init(records: Array, short_track := false, finish_x := 0.0, gate: Array = []) -> void:
    line_x = finish_x
    if not gate.is_empty():
        lower_y = mini(gate[1].y,gate[2].y)
        upper_y = maxi(gate[1].y,gate[2].y)
    strip = short_track
    tapes = records
    for tape in tapes:
        stamps.append(tape.splits.back())
    if stamps.size() == 2:
        var order := Timing.compare(stamps[0], stamps[1])
        winner = 0 if order < 0 else (1 if order > 0 else -1)
    var early := Timing.ticks(stamps[0])
    var late := Timing.ticks(stamps.back())
    start = maxf(0.0, minf(early,late) - (0.125 if strip else 30.0))
    stop = maxf(early,late) + (0.11 if strip else 2.0)
    if strip:
        coarse_step = 0.01
    elif winner>=0:
        # A close duel needs a narrow time window as well as a spatial zoom.
        var gap := Timing.ticks(Timing.gap(stamps[0],stamps[1]))
        if gap>0 and gap<2.0:
            magnified = true
            start = maxf(0.0,minf(early,late)-2.0*gap)
            stop = maxf(early,late)+2.0*gap
            coarse_step = gap/5.0
            fine_step = minf(fine_step,gap/32.0)
    jump(maxi(0, winner))


func jump(i: int) -> void:
    focus = clampi(i, 0, stamps.size() - 1)
    cursor = Timing.ticks(stamps[focus])
    playing = false


func seek(t: float) -> void:
    cursor = clampf(t, start, stop)
    playing = false
    focus = -1


func toggle() -> void:
    if not playing and cursor >= stop:
        cursor = start
    focus = -1
    playing = not playing


func advance(delta: float) -> void:
    if not playing:
        return
    cursor = minf(stop, cursor + delta * (stop - start) / 6.0)
    if cursor >= stop:
        playing = false


func passed(i: int) -> bool:
    if focus >= 0:
        return Timing.compare(stamps[focus], stamps[i]) >= 0
    return cursor >= Timing.ticks(stamps[i])


static func position(tape: Dictionary, t: float) -> Vector2:
    var states: Array = tape.states
    t = clampf(t, 0.0, float(states.size() - 1))
    var n := floori(t)
    var p: Array = states[n]
    var q: Array = states[mini(n + 1, states.size()-1)]
    if q[7] & Run.RESET:
        q = p
    return Vector2(lerpf(p[0],q[0],t-n), lerpf(p[1],q[1],t-n))


static func angle(tape: Dictionary, t: float) -> float:
    var states: Array = tape.states
    t = clampf(t, 0.0, float(states.size() - 1))
    var n := floori(t)
    var a: Array = states[n]
    var b: Array = states[mini(n + 1, states.size()-1)]
    if b[7] & Run.RESET:
        b = a
    return lerp_angle(float(a[2]) * TAU / 4096.0, float(b[2]) * TAU / 4096.0, t-n)


func relative_axis(i: int, axis: int, origin: float, t: float) -> float:
    # Subtract in scalar space first. Converting through Vector2 here can
    # round away a small but real margin at a large, nonzero finish line.
    var states: Array = tapes[i].states
    t = clampf(t,0.0,float(states.size()-1))
    var n := floori(t)
    var a: Array = states[n]
    var b: Array = states[mini(n+1,states.size()-1)]
    if b[7] & Run.RESET:
        b = a
    return lerpf(float(a[axis])-origin,float(b[axis])-origin,t-n)


func distance(i: int, at := -1.0) -> float:
    var instant := cursor if at<0 else at
    if strip:
        return relative_axis(i,0,4.0,instant)
    return relative_axis(i,0,line_x*Course.SCALE,instant)/Course.SCALE


func in_gate_width(i: int, at: float) -> bool:
    if strip:
        return true
    var y := relative_axis(i,1,0.0,at)
    return y>=lower_y and y<=upper_y
