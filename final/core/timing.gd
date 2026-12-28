extends RefCounted
## All race decisions use integers. Coordinates and times have independent scales.
## A gate is [id, first endpoint, second endpoint]. +x crosses a downward gate.
## A clock is [completed ticks, residual numerator, positive denominator].

static func gcd_i(a: int, b: int) -> int:
    a = absi(a)
    while b != 0:
        var r := a % b
        a = b
        b = r
    return maxi(a, 1)


@warning_ignore("integer_division")
static func ratio(n: int, d: int) -> Array:
    var g := gcd_i(n, d)
    return [n / g, d / g]


@warning_ignore("integer_division")
static func stamp(tick: int, n: int, d: int) -> Array:
    var f := ratio(n % d, d)
    return [tick + n / d, f[0], f[1]]


static func compare(a: Array, b: Array) -> int:
    if a[0] != b[0]:
        return signi(a[0] - b[0])
    return signi(a[1] * b[2] - b[1] * a[2])


static func gap(a: Array, b: Array) -> Array:
    # Absolute difference. Never multiply an entire lap by both denominators.
    if compare(a, b) < 0:
        return gap(b, a)
    var base: int = a[0] - b[0]
    var n: int = a[1] * b[2] - b[1] * a[2]
    var d: int = a[2] * b[2]
    if n < 0:
        n += d
        base -= 1
    return stamp(base, n, d)


static func ticks(a: Array) -> float:
    return float(a[0]) + float(a[1]) / float(a[2])


static func fraction(a: Array) -> String:
    if a[1] == 0:
        return str(a[0])
    return "%d/%d" % [a[0] * a[2] + a[1], a[2]]


static func clock_text(t: float) -> String:
    var ms := roundi(maxf(t, 0.0) * (1000.0 / 60.0))
    return "%02d:%02d.%03d" % [floori(ms / 60000.0), floori(ms / 1000.0) % 60, ms % 1000]


static func cross(a: Vector2i, b: Vector2i) -> int:
    # Scalar products here use 64-bit GDScript int, never Vector2i.dot().
    return a.x * b.y - a.y * b.x


static func earlier(a: Array, b: Array) -> bool:
    var left: int = a[1] * b[2]
    var right: int = b[1] * a[2]
    return left < right if left != right else a[0] < b[0]


static func sweep(p: Vector2i, q: Vector2i, gates: Array) -> Array:
    var events := []
    var move := q - p
    for gate in gates:
        var edge: Vector2i = gate[2] - gate[1]
        var d := cross(move, edge)
        if d <= 0:
            continue
        var offset: Vector2i = gate[1] - p
        var n := cross(offset, edge)
        if n <= 0 or n > d:
            continue
        var u := cross(offset, move)
        if u >= 0 and u <= d:
            var f := ratio(n, d)
            events.append([gate[0], f[0], f[1]])
    events.sort_custom(earlier)
    return events


static func apply_events(progress: Array, tick: int, events: Array) -> void:
    for event in events:
        if event[0] == progress.size():
            progress.append(stamp(tick, event[1], event[2]))


static func step_progress(progress: Array, tick: int, p: Vector2i, q: Vector2i, gates: Array) -> Array:
    var events := sweep(p, q, gates)
    apply_events(progress, tick, events)
    return events
