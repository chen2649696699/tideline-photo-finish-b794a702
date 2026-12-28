extends SceneTree
## Replay through Godot input dispatch and real _physics_process callbacks at a
## fixed presentation cadence. No direct assignments to gameplay state.
const Entry = preload("res://main.tscn")
const BINDINGS = [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]
var app
var moves: Array
var next := 0
var prev := 0
var graphics := 0
var target: String


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var root_data = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
    moves = root_data.laps[args[2]]
    target = args[1]
    app = Entry.instantiate()
    app.vault.path = target + ".pb"
    root.add_child(app)
    physics_frame.connect(feed)
    process_frame.connect(present)


func key(code: int,down: bool) -> void:
    var e := InputEventKey.new()
    e.keycode = code
    e.physical_keycode = code
    e.pressed = down
    Input.parse_input_event(e)
    Input.flush_buffered_events()


func present() -> void:
    graphics += 1


func feed() -> void:
    if next==0:
        key(KEY_2,true)
        key(KEY_2,false)
    if next==moves.size():
        for i in 4:
            if prev & (1<<i):
                key(BINDINGS[i],false)
        var f := FileAccess.open(target,FileAccess.WRITE)
        f.store_string(JSON.stringify({"page":app.page,"steps":app.driver.tick,
            "frames":graphics,"tape":app.driver.tape(),"saved":app.best_written}))
        f.close()
        print("KEYS physics=%d presentation=%d page=%s" % [app.driver.tick,graphics,app.page])
        physics_frame.disconnect(feed)
        quit()
        return
    var mask := int(moves[next])
    for i in 4:
        if (mask^prev) & (1<<i):
            key(BINDINGS[i],bool(mask & (1<<i)))
    prev = mask
    next += 1
