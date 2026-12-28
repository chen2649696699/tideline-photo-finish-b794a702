extends SceneTree
## Run the real engine game loop with --fixed-fps. No wall-clock assertions.
const Straight = preload("res://core/straight.gd")

class Drivers extends Node:
    var list := []
    var keys := []
    var ticks := 0
    var presented := 0
    var samples := []
    var target := ""

    func _physics_process(_dt: float) -> void:
        if ticks>=120:
            return
        for j in list.size():
            list[j].step(keys[j][ticks])
        ticks += 1

    func _process(_dt: float) -> void:
        presented += 1
        samples.append(ticks)
        if ticks==120:
            var result := []
            for runner in list:
                result.append(runner.snapshot([]))
            var f := FileAccess.open(target,FileAccess.WRITE)
            f.store_string(JSON.stringify({"samples":samples,"runs":result}))
            f.close()
            print("LIVE physics=%d presentation=%d drivers=%d" % [ticks,presented,list.size()])
            get_tree().quit()


func _initialize() -> void:
    var runners := Drivers.new()
    var args := OS.get_cmdline_user_args()
    var tests = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
    for seq in tests.inputs:
        var buttons := []
        for ch in seq:
            buttons.append(1 if ch=="A" else 2)
        runners.keys.append(buttons)
        runners.list.append(Straight.Pulse.new())
    runners.target = args[1]
    root.add_child(runners)
