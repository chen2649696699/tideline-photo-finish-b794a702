extends RefCounted
## A personal best consists of a text digest and canonical tape JSON.
## Loading also re-simulates every input. No ResourceLoader or object decoding.
const Run = preload("res://core/drive.gd")
const Timing = preload("res://core/timing.gd")
const MAX_SIZE = 2400000

var path: String
var recovered := false
var failed := false


func _init(file := "user://tideline_personal_best.txt") -> void:
    path = file


func read_verified(file: String, course) -> Dictionary:
    if not FileAccess.file_exists(file):
        return {}
    var f := FileAccess.open(file, FileAccess.READ)
    if f == null or f.get_length() > MAX_SIZE:
        return {}
    var tag := f.get_line()
    var data := f.get_buffer(f.get_length() - f.get_position()).get_string_from_utf8()
    f.close()
    if tag != data.sha256_text():
        return {}
    var root = JSON.parse_string(data)
    if not root is Dictionary or not root.get("version") is String or root.version != course.version:
        return {}
    var moves = root.get("moves")
    if not moves is Array or moves.size() > Run.LIMIT or moves.is_empty():
        return {}
    var trial := Run.new(course)
    for mask in moves:
        if not (mask is float or mask is int) or mask < 0 or mask > 31 or int(mask) != mask:
            return {}
        trial.step(int(mask))
    if not trial.complete() or trial.tick != moves.size():
        return {}
    var valid := trial.tape()
    return valid if JSON.stringify(valid) == data else {}


func best(course) -> Dictionary:
    recovered = false
    if course.practice:
        return {}
    var current := read_verified(path, course)
    if current.is_empty():
        current = read_verified(path + ".bak", course)
        recovered = not current.is_empty()
    return current


func _rename(a: String, b: String) -> bool:
    return DirAccess.rename_absolute(ProjectSettings.globalize_path(a), ProjectSettings.globalize_path(b)) == OK


func save_if_better(driver) -> bool:
    failed = false
    if driver.track.practice or not driver.complete():
        return false
    var previous := best(driver.track)
    if not previous.is_empty() and Timing.compare(driver.splits.back(), previous.splits.back()) >= 0:
        return false
    failed = true
    var data := JSON.stringify(driver.tape())
    var tmp := path + ".writing"
    var f := FileAccess.open(tmp, FileAccess.WRITE)
    if f == null:
        return false
    f.store_string(data.sha256_text() + "\n" + data)
    f.flush()
    f.close()
    if read_verified(tmp, driver.track).is_empty():
        return false
    if not previous.is_empty() and not recovered:
        if not _rename(path, path + ".bak"):
            return false
    if not _rename(tmp, path):
        if not previous.is_empty() and not recovered:
            _rename(path + ".bak", path)
        return false
    failed = false
    return true
