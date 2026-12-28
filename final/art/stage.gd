extends "res://art/brush.gd"
## Display-only track. The lap simulation never reads camera or ghost positions.
const Car = preload("res://art/coupe.gd")
const Island = preload("res://art/island.gd")
const Course = preload("res://core/course.gd")
const Replay = preload("res://core/replay.gd")
const Run = preload("res://core/drive.gd")

var driver
var pace := {}
var elapsed := 0.0
var render_tick := 0.0
var player: Node2D
var rival: Node2D
var facing := 0.0
var shake := 0.0
var flash := -1.0
var bump_time := 0.0
var last_gate := -1
var prev_tick := -1
var zoom := 1.0
var prev_flags := 0
var tarmac: Node2D
var cache := {}


func _ready() -> void:
    init_fonts()
    rival = Car.new()
    rival.configure(true)
    rival.modulate = Color(1,1,1,0.56)
    add_child(rival)
    player = Car.new()
    add_child(player)


func mount(run, ghost: Dictionary) -> void:
    driver = run
    pace = ghost
    elapsed = 0
    facing = 0
    shake = 0
    flash = -2
    bump_time = 0
    prev_tick = -1
    prev_flags = 0
    last_gate = -1
    zoom = 1.04
    if tarmac != null:
        tarmac.hide()
    if not cache.has(run.track.version):
        var scene := Island.new(run.track)
        cache[run.track.version] = scene
        scene.show_behind_parent = true
        add_child(scene)
    tarmac = cache[run.track.version]
    tarmac.show()
    show()
    present(0.0,0.0,true)


func present(delta: float, alpha: float, ghost_on: bool) -> void:
    if driver == null:
        return
    elapsed += delta
    var current: int = driver.tick
    var reset: bool = (driver.surface & Run.RESET) != 0
    render_tick = float(current) if reset else maxf(0.0,float(current)-1.0+alpha)
    var tape: Dictionary = driver.tape()
    var p := Replay.position(tape, render_tick) / Course.SCALE
    var a := Replay.angle(tape,render_tick)
    player.position = p
    player.rotation = a
    player.lights(not driver.moves.is_empty() and bool(driver.moves.back() & Run.BRAKE),driver.steering)
    if current != prev_tick:
        if driver.surface & Run.IMPACT and not (prev_flags & Run.IMPACT) and elapsed > bump_time:
            shake = 5.0
            bump_time = elapsed + 0.45
        if last_gate != driver.splits.size() and driver.splits.size() > 0:
            flash = elapsed
        prev_tick = current
        prev_flags = driver.surface
        last_gate = driver.splits.size()
    var speed := absf(float(driver.velocity) / Run.TOP)
    var t: Vector2 = driver.track.tangent(driver.index+6)
    var target := a
    if absf(angle_difference(a,t.angle())) < 1.12:
        target = lerp_angle(a,t.angle(),0.35)
    if reset or not current:
        facing = target
    facing = lerp_angle(facing,target,1.0-exp(-delta*10.0))
    zoom = lerpf(zoom,1.04-0.24*speed,1.0-exp(-delta*4.0))
    rotation = -PI/2 - facing
    scale = Vector2(zoom,zoom)
    shake = maxf(shake-delta*22.0,0.0)
    position = Vector2(720,538+speed*41) - transform.basis_xform(p) + Vector2(sin(elapsed*90),cos(elapsed*74))*shake
    rival.visible = ghost_on and not pace.is_empty() and render_tick <= pace.states.size()+25
    if rival.visible:
        rival.position = Replay.position(pace,render_tick)/Course.SCALE
        rival.rotation = Replay.angle(pace,render_tick)
        var i := clampi(floori(render_tick),0,pace.moves.size()-1)
        rival.lights(bool(pace.moves[i]&Run.BRAKE),pace.states[i][4])
    queue_redraw()


func _draw() -> void:
    if driver == null:
        return
    _wake()
    _skids()
    if not driver.complete():
        _beacons()
    if elapsed-flash < 0.47:
        var g: int = driver.splits.size()-1
        if g >= 0:
            var f := (elapsed-flash)/0.47
            draw_set_transform(driver.track.target(g),driver.track.pins[g][5]*TAU/4096.0)
            box(-3,-170,6,340,Color(MINT,1.0-f))
            for side in [-1,1]:
                for j in 8:
                    var p := Vector2(cos(j*0.84)*f*111,side*(169+sin(j*1.67)*f*95))
                    var col := Color(MINT if j%2 else PAPER, 1.0-f)
                    draw_line(p,p+Vector2.from_angle(j+f)*13,col,5,true)
            reset_stylus()


func _beacons() -> void:
    var j: int = driver.splits.size()
    var g: Vector2 = driver.track.target(j)
    var a: float = driver.track.pins[j][5]*TAU/4096.0
    var accent := SUN if j == driver.track.gates.size()-1 else MINT
    if driver.missed:
        accent = FLAME
    draw_set_transform(g,a)
    var beat := sin(elapsed*5.0)*0.5+0.5
    shade(-42,-171,42,342,Color(accent,0.0),Color(accent,0.27+0.12*beat),true)
    box(-2.5,-171,5,342,accent)
    for side in [-1,1]:
        var y: float = side*171.0
        box(-27,y-5,54,10,accent)
        for i in 3:
            var x: float = i*29.0-137.0
            chevron(x,side*134,21,Color(accent,0.62+sin(elapsed*5-i)*0.33))
        dot(-1,y,11+beat*6,Color(accent,0.3))
        dot(-1,y,6,PAPER)
    reset_stylus()


func _skids() -> void:
    var last := floori(render_tick)
    var trail := PackedVector2Array()
    for i in range(maxi(last-145,1),last):
        var a: Array = driver.states[i]
        var b: Array = driver.states[i+1]
        var flags: int = a[7]
        if flags & Run.RESET or b[7] & Run.RESET:
            continue
        var braking: bool = (driver.moves[i-1] & Run.BRAKE) != 0 and a[3]>400
        if not (flags & (Run.DIRT|Run.SLIDE)) and not braking:
            continue
        var p := Vector2(a[0],a[1])/Course.SCALE
        var q := Vector2(b[0],b[1])/Course.SCALE
        var v := Vector2.from_angle(a[2]*TAU/4096.0)
        for side in [-1,1]:
            var offset: Vector2 = v*(-33)+v.orthogonal()*side*19
            trail.append(p+offset)
            trail.append(q+offset)
        var age := last-i
        if age < 24 and i%2 and absi(a[3])>70:
            var drift := Vector2(sin(i*4),cos(i*3))*age*0.7
            var dust := Color(PAPER if not (flags&Run.DIRT) else SUN,(24-age)*0.016)
            draw_circle(p-v*39+drift,5+age*0.68,dust)
    if not trail.is_empty():
        draw_multiline(trail,Color("151f31a0"),5.0)
    if rival.visible:
        var dir := Vector2.from_angle(rival.rotation)
        for side in [-1,1]:
            var p: Vector2 = rival.position + dir.orthogonal()*side*18
            draw_line(p-dir*110,p-dir*45,Color("8fffee75"),4,true)


func _wake() -> void:
    # Speedboats travel offshore along separate, deterministic sea lanes.
    var routes := [[-720,-910,5550],[-620,705,5490]] if driver.track.practice else [
        [-3120,-3340,6070],[-3700,740,6580]]
    for k in routes.size():
        var route: Array = routes[k]
        var d := -1.0 if k%2 else 1.0
        var x: float = fposmod(320.0*elapsed*d + route[2]*0.42,route[2])+route[0]
        var y: float = route[1]+sin(x*0.014)*22
        if Vector2(x,y).distance_squared_to(player.position)>1600*1600:
            continue
        draw_set_transform(Vector2(x,y),atan(cos(x*0.014)*0.31)+(PI if d<0 else 0))
        poly([-205,-63,-29,-17,21,-9,37,0,21,9,-29,17,-205,63,-144,0],Color("bdfff473"))
        for side in [-1,1]:
            stroke(0,side*11,-175,side*57,3.5,Color("c9fff0aa"))
        poly([-36,-13,15,-12,43,0,15,12,-36,13],PAPER)
        box(-31,-10,24,20,FLAME)
        box(-7,-10,11,20,NIGHT)
        box(3,-5,18,10,SUN)
        box(-43,-7,10,14,NIGHT)
        reset_stylus()
