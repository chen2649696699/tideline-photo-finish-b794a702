extends RefCounted
## Public grading interface. Replace the placeholders; see CONTRACT.md.

static func sweep(_p: Vector2i, _q: Vector2i, _gates: Array) -> Array:
    return []


static func apply_events(_progress: Array, _tick: int, _events: Array) -> void:
    pass


static func compare(_a: Array, _b: Array) -> int:
    return 0


static func gap(_a: Array, _b: Array) -> Array:
    return [0,0,1]
