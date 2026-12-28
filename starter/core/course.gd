extends RefCounted
const Layout = preload("res://assets/layout.gd")
const SCALE = 64
const EDGE = 171
const RAIL = 235
const CELL = 384 * SCALE
const MAP_REV = "tideline.cove/1-drive.1"

var practice: bool
var looped: bool
var version: String
var road := PackedVector2Array()
var centers: Array[Vector2i] = []
var gates: Array = []
var extended: Array = []
var pins: Array
var grid := {}


func _init(training := false) -> void:
    practice = training
    looped = not practice
    var raw: Array = Layout.DOCK if training else Layout.BAY
    pins = Layout.DOCK_GATES if training else Layout.BAY_GATES
    version = MAP_REV + (JSON.stringify([raw, pins, Layout.SINE])).sha256_text().left(16)
    for a in raw:
        road.append(Vector2(a[0], a[1]))
        centers.append(Vector2i(a[0], a[1]) * SCALE)
        var cell := cell_for(centers.back())
        for x in range(cell.x - 1, cell.x + 2):
            for y in range(cell.y - 1, cell.y + 2):
                var key := Vector2i(x, y)
                if not grid.has(key):
                    grid[key] = []
                grid[key].append(centers.size() - 1)
    for g in pins:
        var a := Vector2i(g[1], g[2]) * SCALE
        var b := Vector2i(g[3], g[4]) * SCALE
        gates.append([gates.size(), a, b])
        extended.append([extended.size(), a * 2 - b, b * 2 - a])


@warning_ignore("integer_division")
func cell_for(p: Vector2i) -> Vector2i:
    # Add a whole number of cells to keep the operands nonnegative.
    return Vector2i((p.x + 64 * CELL) / CELL, (p.y + 64 * CELL) / CELL)


static func sq(v: Vector2i) -> int:
    return v.x * v.x + v.y * v.y


func nearest(p: Vector2i) -> int:
    var best := 0
    var distance := 1 << 60
    var candidates: Array = grid.get(cell_for(p), [])
    for i in candidates:
        var d := sq(centers[i] - p)
        if d < distance:
            distance = d
            best = i
    return best


func at_sample(i: int) -> int:
    return posmod(i, road.size()) if looped else clampi(i, 0, road.size() - 1)


func tangent(i: int) -> Vector2:
    i = at_sample(i)
    return (road[at_sample(i + 4)] - road[at_sample(i - 4)]).normalized()


func target(i: int) -> Vector2:
    return road[pins[clampi(i, 0, pins.size() - 1)][0]]


static func sin_i(a: int) -> int:
    a = a & 4095
    var j := a & 1023
    if a & 1024:
        j = 1024 - j
    return Layout.SINE[j] if a < 2048 else -Layout.SINE[j]


@warning_ignore("integer_division")
static func advance(pos: Vector2i, angle: int, v: int) -> Vector2i:
    return pos + Vector2i((sin_i(angle + 1024) * v) / 16384, (sin_i(angle) * v) / 16384)
