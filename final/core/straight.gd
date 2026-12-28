extends RefCounted
## Timing strip. Both offline scheduling and live engine callbacks share Pulse.
const Timing = preload("res://core/timing.gd")
const GATES = [
    [2, Vector2i(4,-2), Vector2i(4,2)],
    [1, Vector2i(2,-1), Vector2i(2,3)],
    [0, Vector2i(0,-2), Vector2i(0,2)]
]
const VERSION = "tideline.strip/1"


class Pulse:
    var x := -475
    var speed := 0
    var moves := []
    var splits := []
    var states := [[-475,0,0,0,0,0,0,0]]

    func step(key: int) -> void:
        if key == 1:
            speed = mini(11, speed + 1)
        else:
            speed = maxi(0, speed - 1)
        Timing.step_progress(splits, moves.size(), Vector2i(x,0), Vector2i(x + speed,0), GATES)
        x += speed
        moves.append(key)
        states.append([x, 0, 0, speed, 0, 0, splits.size(), 0])

    func snapshot(samples: Array) -> Dictionary:
        return {"version":VERSION, "moves":moves, "states":states, "splits":splits, "samples":samples}


static func controls(n: int) -> Array:
    var keys := []
    for i in range(120):
        keys.append(2 if (i >= n and i < n + 6) else 1)
    return keys


static func drive(keys: Array, fps := 60) -> Dictionary:
    var runner := Pulse.new()
    var carry := 0
    var samples := []
    for frame in range(fps * 2):
        carry += 60
        while carry >= fps:
            carry -= fps
            runner.step(keys[runner.moves.size()])
        samples.append(runner.moves.size())
    return runner.snapshot(samples)


static func duel() -> Array:
    return [drive(controls(40)), drive(controls(41))]
