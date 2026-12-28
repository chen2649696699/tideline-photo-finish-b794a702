extends RefCounted
## Timing strip. The display schedule only decides how many states to present.
const Timing = preload("res://core/timing.gd")
const GATES = [
    [2, Vector2i(4,-2), Vector2i(4,2)],
    [1, Vector2i(2,-1), Vector2i(2,3)],
    [0, Vector2i(0,-2), Vector2i(0,2)]
]
const VERSION = "tideline.strip/1"


static func drive(_keys: Array, _fps := 60) -> Dictionary:
    # TODO Read CONTRACT.md for the output format. Do not write files here.
    return {"version": VERSION, "moves": [], "states": [], "splits": [], "samples": []}
