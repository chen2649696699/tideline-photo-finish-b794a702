extends RefCounted
## One instance per driver. No callbacks, render delta, collisions or save files.
## Both the game and the verifier call step(mask) once per simulated tick.
const Course = preload("res://core/course.gd")
const Timing = preload("res://core/timing.gd")
const GAS = 1
const BRAKE = 2
const LEFT = 4
const RIGHT = 8
const RESCUE = 16
const TOP = 812
const REVERSE = -247
const LIMIT = 18000
const DIRT = 1
const IMPACT = 2
const MISSED = 4
const RESET = 8
const SLIDE = 16
const SOFT = (Course.EDGE - 8) * Course.SCALE
const HARD = Course.RAIL * Course.SCALE

var track
var pos := Vector2i.ZERO
var yaw := 0
var direction := 0
var velocity := 0
var steering := 0
var surface := 0
var missed := false
var index := 0
var tick := 0
var splits := []
var states := []
var moves := []


func _init(course) -> void:
    track = course
    states.append(snapshot())


func snapshot() -> Array:
    return [pos.x, pos.y, yaw, velocity, steering, direction, splits.size(), surface]


func tape() -> Dictionary:
    return {"version": track.version, "moves": moves, "states": states, "splits": splits}


func complete() -> bool:
    return splits.size() == track.gates.size()


func _return_to_course() -> void:
    # Restart at the last confirmed gate. Never sweep the relocation segment.
    index = 0
    yaw = 0
    if not splits.is_empty():
        var pin: Array = track.pins[splits.size()-1]
        index = pin[0]
        yaw = pin[5]
    direction = yaw
    pos = track.centers[index]
    velocity = 0
    steering = 0
    missed = false
    surface = RESET


@warning_ignore("integer_division")
func _control(mask: int) -> void:
    var thrust := (mask & GAS) != 0
    var brake := (mask & BRAKE) != 0
    var steer := int(bool(mask & RIGHT)) - int(bool(mask & LEFT))
    if brake:
        velocity = maxi(REVERSE, velocity - (26 if velocity > 0 else 5))
    elif thrust:
        velocity = mini(TOP, velocity + (21 if velocity < 0 else (10 - velocity / 166)))
    else:
        velocity -= signi(velocity) * mini(6, absi(velocity))
    if surface & DIRT:
        var drag := maxi(absi(velocity) - 250, 0)
        velocity -= signi(velocity) * mini(drag, 38)
    var v := absi(velocity)
    var demand := steer * 100
    # Short key taps allow line corrections. Counter-steering releases yaw quickly.
    var stroke := 14 if steer != 0 and steer * steering >= 0 else 25
    steering += clampi(demand - steering, -stroke, stroke)
    var lock := 32 - (v * 10) / TOP
    # At the rail, allow a slow steering pivot under power to escape a dead end.
    var axle := maxi(v, 126) if (surface & DIRT and (thrust or brake)) else v
    var rot := (steering * lock * mini(axle, 225)) / 22500
    yaw = (yaw + rot * signi(velocity)) & 4095
    var diff := ((yaw - direction + 2048) & 4095) - 2048
    var slip := (3 if v > 620 else 2) + int(brake and v > 440)
    direction = (direction + signi(diff) * ((absi(diff) + slip - 1) / slip)) & 4095
    if v > 480 and absi(steering) >= 83:
        velocity -= 3


@warning_ignore("integer_division")
func _advance() -> void:
    var old := pos
    var dest := Course.advance(old, direction, velocity)
    index = track.nearest(dest)
    var radial: Vector2i = dest - track.centers[index]
    var r2 := Course.sq(radial)
    surface = 0
    if r2 > SOFT * SOFT:
        surface |= DIRT
    if r2 > HARD * HARD:
        # Hold the last legal center there until the driver turns back in.
        # Sliding along an invalid chord might otherwise count an unearned hit.
        surface |= IMPACT
        dest = old
        index = track.nearest(old)
        velocity = 0
    elif absi(velocity) > 510 and absi(((yaw - direction + 2048) & 4095) - 2048) >= 42:
        surface |= SLIDE
    pos = dest
    var was := splits.size()
    var hits := Timing.step_progress(splits, tick, old, pos, track.gates)
    if splits.size() > was:
        missed = false
    if not complete():
        var needed := splits.size()
        if not Timing.sweep(old, pos, [track.extended[needed]]).is_empty():
            missed = true
        for e in hits:
            # The finish stripe doubles as the grid. Re-crossing it after
            # reversing at launch does not mean that gate 1 was missed.
            if track.looped and needed == 0 and e[0] == track.gates.size()-1:
                continue
            if e[0] > needed:
                missed = true
    if missed:
        surface |= MISSED


func step(mask: int) -> void:
    if complete() or tick >= LIMIT:
        return
    if mask & RESCUE:
        _return_to_course()
    else:
        _control(mask)
        _advance()
    moves.append(mask)
    tick += 1
    states.append(snapshot())
