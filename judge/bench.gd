extends SceneTree
## Read-only operator of the public timing interface. The expected answers live
## in an independent Python program, never in these calls to the submission.
const Timing = preload("res://core/timing.gd")
const Strip = preload("res://core/straight.gd")


func geometry(paths: Array) -> Array:
    var rows := []
    for test in paths:
        var gates := []
        var points := []
        for spec in test.gates:
            gates.append([int(spec[0]),Vector2i(spec[1],spec[2]),Vector2i(spec[3],spec[4])])
        for p in test.points:
            points.append(Vector2i(p[0],p[1]))
        var parts := []
        var progress := []
        for i in range(points.size()-1):
            var events := Timing.sweep(points[i],points[i+1],gates)
            Timing.apply_events(progress,i,events.duplicate(true))
            parts.append(events)
        rows.append([parts,progress])
    return rows


func orders() -> Array:
    var gate_tree := Node2D.new()
    for g in Strip.GATES:
        var sensor := Marker2D.new()
        sensor.name = "Beam%d" % g[0]
        sensor.set_meta("endpoints",g)
        gate_tree.add_child(sensor)
    var permutations := []
    for order in [[2,1,0],[2,0,1],[1,0,2],[0,1,2],[0,2,1],[1,2,0]]:
        for j in 3:
            gate_tree.move_child(gate_tree.get_node("Beam%d" % order[j]),j)
        var gates := []
        for node in gate_tree.get_children():
            gates.append(node.get_meta("endpoints"))
        var events := Timing.sweep(Vector2i(-1,0),Vector2i(5,0),gates)
        var progress := []
        Timing.apply_events(progress,0,events.duplicate(true))
        permutations.append([order,events,progress])
    gate_tree.free()
    return permutations


func mesh() -> Array:
    var records := []
    for x in range(-2,7):
        for y in range(-4,5):
            for u in range(-2,7):
                for v in range(-4,5):
                    records.append(Timing.sweep(Vector2i(x,y),Vector2i(u,v),Strip.GATES))
    return records


func ranking(runs: Array) -> Array:
    var order := []
    for i in runs.size():
        if runs[i].get("splits",[]).size()!=3:
            return []
        order.append(i)
    order.sort_custom(func(a,b):
        var cmp := Timing.compare(runs[a].splits.back(),runs[b].splits.back())
        return a < b if cmp==0 else cmp<0)
    return order


func _initialize() -> void:
    if Engine.physics_ticks_per_second!=60:
        push_error("expected 60 Hz physics")
        quit(1)
        return
    var args := OS.get_cmdline_user_args()
    var tests = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
    var rows := {"orders":orders(),"paths":geometry(tests.paths),"grid":mesh(),"fps":[],"comparisons":[]}
    for pair in tests.pairs:
        var a := [int(pair[0][0]),int(pair[0][1]),int(pair[0][2])]
        var b := [int(pair[1][0]),int(pair[1][1]),int(pair[1][2])]
        rows.comparisons.append([Timing.compare(a,b), Timing.gap(a,b)])
    for fps in [30,60,144]:
        var runs := []
        for seq in tests.inputs:
            var keys := []
            for ch in seq:
                keys.append(1 if ch=="A" else 2)
            runs.append(Strip.drive(keys,fps))
        rows.fps.append({"rate":fps,"runs":runs,"order":ranking(runs)})
    var f := FileAccess.open(args[1],FileAccess.WRITE)
    f.store_string(JSON.stringify(rows))
    f.close()
    print("BENCH permutations=%d paths=%d grid=%d rates=%d" % [
        rows.orders.size(),rows.paths.size(),rows.grid.size(),rows.fps.size()])
    quit()
