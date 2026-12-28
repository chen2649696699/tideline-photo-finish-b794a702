extends "res://art/brush.gd"
## The static world is rebuilt only when changing circuit, never on a physics step.
const Course = preload("res://core/course.gd")
const Water = preload("res://art/lagoon.gdshader")
const SOIL = Color("ddad6d")
const GRASS = Color("70bc78")
const SHADE = Color("0c304a66")
const RED = Color("f75235")
const WHITE = Color("fff6d6")
const TAR = Color("384253")
const PAINT = Color("ebdec2")

const Scenery = preload("res://art/scenery.gd")
var batch: Scenery
var terrain: ArrayMesh
var labels := []
var course
var rng := RandomNumberGenerator.new()
var line: PackedVector2Array


func _init(track) -> void:
    course = track
    line = course.road.duplicate()
    if course.looped:
        line.append(line[0])
    else:
        line.insert(0,line[0]-Vector2(242,0))
        line.append(line[-1]+Vector2(190,0))
    var water := ColorRect.new()
    water.position = Vector2(-6000,-6000)
    water.size = Vector2(12000,12000)
    water.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var material_water := ShaderMaterial.new()
    material_water.shader = Water
    water.material = material_water
    water.show_behind_parent = true
    add_child(water)


func _ready() -> void:
    init_fonts()


func _draw() -> void:
    if terrain == null:
        batch = Scenery.new()
        _bake()
        terrain = batch.bake()
        labels = batch.labels
        batch = null
    draw_mesh(terrain,null)
    for label in labels:
        draw_set_transform_matrix(label[0])
        tx(0,8,"%02d" % label[1],22,PAPER,1,1)
    reset_stylus()


func _bake() -> void:
    rng.seed = 199507
    _shallows()
    _furniture()
    _pavement()
    _paint()
    _gates()
    if course.practice:
        # The cross road at the end is a marked escape apron.
        for x in [-236, 3500]:
            for j in 12:
                batch.box(x,(-420 if x>0 else 0)-252+j*42,18,42,WHITE if j%2 else RED)
                batch.box(x+18,(-420 if x>0 else 0)-252+j*42,3,42,NIGHT)


func _band(radius: float,col: Color) -> void:
    batch.strip(line,col,2.0*radius)
    if not course.looped:
        for tip in [line[0],line[-1]]:
            batch.circle(tip,radius,col)


func _shallows() -> void:
    _band(512.0,Color("51dbc75c"))
    _band(467.0,Color("41d9c6a0"))
    for j in range(0,course.road.size(),16):
        var t: Vector2 = course.tangent(j)
        for side in [-1,1]:
            var center: Vector2 = course.road[j]+t.orthogonal()*side*rng.randf_range(400,420)
            batch.circle(center,rng.randf_range(67,106),Color("8de5c922"))
    _band(425,Color("85e7c9"))
    _band(405,Color("c0f5d5"))
    _band(398,WHITE)
    _band(391,Color("e8cf91"))
    _band(370,Color("ffdd98"))
    for i in range(0,course.road.size(),6):
        var t: Vector2 = course.tangent(i)
        for side in [-1,1]:
            var p: Vector2 = course.road[i]+t.orthogonal()*side*rng.randf_range(326,362)
            var s := rng.randf_range(20,48)
            batch.circle(p,s+9,Color("d4fae099"))
            batch.circle(p,s+4,Color("fffae9"))
            batch.circle(p,s,Color("f3d192"))
            batch.circle(p,s*0.84,Color("ffde99"))
    _coastline()
    _band(354,Color("fcde9d"))
    _band(331,Color("b8bb72"))
    _band(316,GRASS)
    for i in range(0,course.road.size(),6):
        for side in [-1,1]:
            var t: Vector2 = course.tangent(i)
            var p: Vector2 = course.road[i]+t.orthogonal()*side*rng.randf_range(264,310)
            batch.circle(p,rng.randf_range(21,51),Color("77bf72"))
            if i % 12 == 0:
                batch.circle(p+Vector2(8,8),21,Color("5da562"))
                batch.circle(p,23,Color("8ec65f"))


func _furniture() -> void:
    # Piers first. Trees and canopies share the same placement pass; a berth,
    # a grandstand or a lighthouse gets a clear footprint on shore.
    for i in range(0,course.road.size(),7):
        var tangent: Vector2 = course.tangent(i)
        var angle := tangent.angle()
        for side in [-1,1]:
            var outward: Vector2 = tangent.orthogonal()*side
            var near_side: Vector2 = course.road[i]+outward*330
            var far_side: Vector2 = course.road[i]+outward*468
            var ix := floori(i/7.0) + (7 if side == -1 else 0)
            var j := posmod(ix-2,23)
            var house := posmod(ix,31)==10
            var special: bool = (i == 0 or (not course.practice and i == 497)) and side == -1
            if j == 5 and side == 1:
                batch.set_frame(far_side, angle)
                _pier()
                continue
            if special:
                batch.set_frame(near_side, angle)
                _tower()
                continue
            if (ix % 14 == 4 or ix % 14 == 5) and side == -1:
                batch.set_frame(near_side,angle)
                _stand(ix % 2 == 0)
                continue
            if house and side == 1:
                batch.set_frame(near_side,angle)
                _garage()
                continue
            if ix % 19 == 2:
                batch.set_frame(near_side+outward*25,angle+sin(i))
                _beach()
            elif j % 5 == 0:
                batch.set_frame(near_side+outward*39, angle+rng.randf_range(-1,1))
                _parasol(ix%2 == 0)
            elif ix % 7 == 6 or j==9:
                batch.set_frame(near_side+outward*28,angle)
                _rocks()
            else:
                var f := rng.randf_range(0.68,1.19)
                batch.set_frame(near_side+outward*rng.randf_range(-17,23),angle,Vector2(f,f))
                _tree()
    batch.reset()


func _pavement() -> void:
    _band(270,Color("4c8461"))
    _band(264,Color("136066"))
    _band(255,Color("ffe8b5"))
    _band(248,Color("845a47"))
    _band(243,Color("d69054"))
    _band(238,Color("eeba75"))
    _band(206,Color("c09558"))
    _band(201,Color("6c7569"))
    _band(196,Color("525e64"))
    _band(187,Color("242f42"))
    _band(182,Color("ef5534"))
    _band(167,Color("222d40"))
    _band(165,PAINT)
    _band(161,TAR)
    _band(130,Color("35404f"))
    _band(120,Color("354050"))
    _band(102,Color("384352"))
    _band(68,Color("3b4555"))
    # Fine asphalt grain and aggregate on the sandy run-off. Draw by color.
    for layer in 3:
        var marks := PackedVector2Array()
        for i in course.road.size():
            var t: Vector2 = course.tangent(i)
            for j in 3:
                var off := rng.randf_range(-155,155) if layer != 2 else rng.randf_range(206,237)*(1 if j%2 else -1)
                var p: Vector2 = course.road[i]+t.orthogonal()*off+t*rng.randf_range(-7,7)
                marks.append(p)
                marks.append(p+t*rng.randf_range(1,6))
        batch.dashes(marks,[Color("0c203738"),Color("add6ce25"),Color("9e673755")][layer],1.65)
    # Worn wheel lines through bends, running parallel to each shoulder.
    for side in [-1,1]:
        var strip := PackedVector2Array()
        for i in range(0,course.road.size(),2):
            var t: Vector2 = course.tangent(i)
            strip.append(course.road[i]+t.orthogonal()*(73*side+15*sin(i*0.052)))
        if course.looped:
            strip.append(strip[0])
        batch.strip(strip,Color("101f3427"),16)
        batch.strip(strip,Color("1b293b41"),2)

func _paint() -> void:
    var curbs := PackedVector2Array()
    var dash := PackedVector2Array()
    var bolts := PackedVector2Array()
    var stripe := PackedVector2Array()
    for i in range(0,course.road.size(),4):
        var c: Vector2 = course.road[i]
        var t: Vector2 = course.tangent(i)
        var n := t.orthogonal()
        if i%8 == 0:
            dash.append(c-t*19)
            dash.append(c+t*19)
        for side in [-1,1]:
            var curb: Vector2 = c+n*side*174.5
            curbs.append(curb-t*15.2)
            curbs.append(curb+t*15.2)
            var b: Vector2 = c+n*side*256.0
            bolts.append(b)
            bolts.append(b+n*side*9.0)
            if i%12 == 0:
                stripe.append(c+n*side*150.0-t*32)
                stripe.append(c+n*side*150.0+t*13)
    batch.dashes(curbs,WHITE,14.6)
    batch.dashes(dash,Color("f6deb187"),3.5)
    batch.dashes(bolts,Color("1d514e"),4.6)
    batch.dashes(stripe,Color("fbebc593"),3.0)
    # Pale directional chevrons before the next marked gate.
    for g in course.pins:
        var i: int = course.at_sample(g[0]-13)
        batch.set_frame(course.road[i],course.tangent(i).angle())
        for j in 3:
            batch.poly([j*26-50,-49,j*26-16,0,j*26-50,49,j*26-67,49,j*26-33,0,j*26-67,-49],Color("f9efcb52"))
    for i in range(0,course.road.size(),10):
        var delta := angle_difference(course.tangent(course.at_sample(i-6)).angle(),
            course.tangent(course.at_sample(i+6)).angle())
        if absf(delta) < 0.27:
            continue
        var side := signf(delta)
        var p: Vector2 = course.road[i]+course.tangent(i).orthogonal()*side*249
        batch.set_frame(p,course.tangent(i).angle())
        batch.box(-52,-20,109,45,SHADE)
        batch.box(-55,-22,110,42,NIGHT)
        for j in [-1,0,1]:
            batch.chevron(j*30,0,22,SUN)
    batch.reset()


func _gates() -> void:
    for j in course.gates.size():
        var last: bool = j == course.gates.size()-1
        var p: Vector2 = course.target(j)
        batch.set_frame(p,course.pins[j][5]*TAU/4096.0)
        if last:
            batch.box(-26,-170,52,340,NIGHT)
            batch.flag(-17,-170,17,2,20,WHITE,NIGHT)
            batch.box(-2,-171,4,342,SUN)
        else:
            batch.box(-2.5,-168,5,336,Color("ffcf6952"))
            for side in [-1,1]:
                batch.box(-5,side*142-22,10,44,PAINT)
        for side in [-1,1]:
            var y: float = side*193.0
            batch.box(-23,y-17,56,48,SHADE)
            batch.box(-28,y-22,56,44,NIGHT)
            batch.box(-25,y-19,50,38,Color("375061"))
            batch.set_frame(p + Vector2(0,y).rotated(course.pins[j][5]*TAU/4096.0),course.pins[j][5]*TAU/4096.0+PI/2)
            batch.labels.append([batch.frame,j+1])
            batch.set_frame(p,course.pins[j][5]*TAU/4096.0)
            batch.box(-24,side*171.0-3.5,48,7,SUN if last else WHITE)
    batch.reset()
    for j in 4:
        var n: int = course.at_sample(-7-j*8) if course.looped else 0
        if course.practice and j>=1:
            break
        var t: Vector2 = course.tangent(n)
        var p: Vector2 = course.road[n]
        batch.set_frame(p,t.angle())
        for s in [-1,1]:
            var y: float = s*74.0
            var x: float = -64.0 if s==1 else -20.0
            batch.path([x-36,y-34,x,y-34,x,y+34,x-36,y+34],4,PAINT)
    batch.reset()


func _stand(cool: bool) -> void:
    batch.box(-48,-62,107,123,SHADE)
    batch.box(-50,-65,100,122,INK)
    for j in 4:
        batch.box(-48,-62+j*26,96,22,Color("617a84"))
        for i in 7:
            var x := -42+i*14
            var y := -51+j*26
            var shirt: Color = [RED,WHITE,SUN,MINT,Color("3586bd")][rng.randi_range(0,4)]
            batch.box(x-6,y-7,12,12,shirt)
            batch.dot(x,y,4,Color("ffd28c"))
            batch.dot(x,y-2,3,TAR)
    batch.box(-52,-70,104,39,SHADE)
    batch.box(-52,-72,104,31,SEA if cool else RED)
    batch.box(-52,-71,104,4,WHITE)
    for i in 4:
        batch.box(-48+i*26,-65,10,24,WHITE)
    batch.box(-52,52,104,7,NIGHT)


func _garage() -> void:
    batch.box(-88,-45,190,123,SHADE)
    batch.box(-93,-53,186,114,Color("9b664c"))
    batch.box(-93,-58,186,96,PAPER)
    batch.box(-83,-48,166,76,Color("9fc5c3"))
    for i in 9:
        batch.box(-77+i*18,-46,4,72,Color("c8ddd1"))
    for i in 3:
        batch.box(-55+i*38,-17,33,40,Color("557384"))
        batch.dot(-39+i*38,2,12,Color("284659"))
        batch.dot(-39+i*38,2,5,FOG)
    for i in 3:
        batch.box(-87+i*61,-66,53,11,RED)


func _tower() -> void:
    batch.dot(22,25,77,SHADE)
    batch.dot(0,0,77,Color("8a8b71"))
    batch.dot(0,0,72,Color("e3bf83"))
    batch.dot(0,0,60,NIGHT)
    batch.dot(0,0,57,WHITE)
    batch.dot(0,0,53,Color("ce462c"))
    batch.dot(-6,-7,43,WHITE)
    batch.dot(-8,-9,33,NIGHT)
    batch.dot(-8,-9,28,SUN)
    batch.dot(-10,-11,21,RED)
    batch.dot(-18,-18,9,Color("ff9357"))
    batch.dot(-11,-11,5,WHITE)


func _tree() -> void:
    batch.dot(10,12,42,Color("09353a32"))
    batch.dot(15,15,31,Color("0a394051"))
    batch.dot(0,0,13,Color("855e3c"))
    for i in 7:
        var a := i*TAU/7.0+0.31*rng.randf_range(0,1)
        var t := Vector2.from_angle(a)
        var n := t.orthogonal()
        var length := rng.randf_range(41,76)
        var tip := t*length+n*8
        var mid := t*length*0.6
        var shadow := Vector2(17,16)
        var dark := PackedVector2Array([Vector2(-2,-1),mid-n*15,tip,mid+n*9,mid*0.76+n*4,mid*0.68+n*15])
        batch.face(Transform2D(0,shadow)*dark,Color("062d3849"))
        batch.face(dark,Color("126454") if i%2 else Color("198356"))
        batch.face(PackedVector2Array([Vector2(0,0),mid,tip,mid+n*10,mid*0.67+n*14]),
            Color("4ea856") if i%3 else Color("9ac958"))
    batch.dot(0,0,6,Color("c6d95d"))


func _rocks() -> void:
    for i in 6:
        var x := rng.randf_range(-45,45)
        var y := rng.randf_range(-22,22)
        var d := rng.randf_range(7,21)
        batch.oval(x+3,y+5,d*1.3,d,Color("ad8659"),7)
        batch.oval(x,y,d*1.3,d,Color("a1947a"),7)
        batch.oval(x-3,y-4,d,d*0.6,Color("d1c29f"),7)


func _parasol(cool: bool) -> void:
    batch.box(-48,-32,20,63,PAPER)
    batch.box(-46,-29,15,45,SEA if cool else RED)
    batch.dot(24,20,37,SHADE)
    batch.dot(0,0,37,WHITE)
    for i in 6:
        var a := i * TAU/6.0
        batch.face(PackedVector2Array([Vector2.ZERO,Vector2.from_angle(a)*37,
            Vector2.from_angle(a+0.52)*37]),RED if cool else SEA)
    batch.dot(0,0,4,PAPER)


func _pier() -> void:
    batch.box(-50,-124,133,275,Color("11506579"))
    batch.box(-59,-143,118,272,Color("734c3c"))
    for j in 17:
        batch.box(-59,-142+j*16,118,14,Color("c88952") if j%2 else Color("e8ac6c"))
    for side in [-1,1]:
        for i in 5:
            batch.dot(47*side,i*60-132,8,Color("573e30"))
            batch.dot(47*side,i*60-134,5,Color("bda483"))
        var x: float = 94*side
        var y: float = 31*side
        batch.oval(x+7,y+6,28,72,Color("02475e99"))
        batch.poly([x-23,y+58,x-25,y-15,x-15,y-48,x,y-72,x+15,y-48,x+25,y-15,x+23,y+58],WHITE)
        batch.box(x-18,y-20,36,56,INK)
        batch.box(x-16,y-10,32,33,RED if side > 0 else SEA)
        batch.box(x-9,y+55,18,14,TAR)
        batch.stroke(x-15,y-23,x+15,y-23,4,FOG)

func _coastline() -> void:
    for side in [-1,1]:
        var rim := PackedVector2Array()
        for i in range(0,course.road.size(),2):
            var u: float = i * TAU / course.road.size()
            var t: Vector2 = course.tangent(i)
            var r := 388.0 + 15*cos(17*u+side)+7*sin(43*u)+3*sin(87*u)
            if course.practice:
                r = 388.0 + 15*cos(5*u+side) + 7*sin(12*u) + 3*sin(23*u)
            rim.append(course.road[i] + t.orthogonal() * side * r)
        if course.looped:
            rim.append(rim[0])
        batch.strip(rim,Color("79dfcd"),127.0)
        batch.strip(rim,Color("9be9d1"),92.0)
        batch.strip(rim,Color("d8f9d8"),62.0)
        batch.strip(rim,Color("fff8dd"),49.0)
        batch.strip(rim,Color("f8d28c"),38.0)
        batch.strip(rim,Color("ffdf9a"),25.0)
    _band(376,Color("ffdf9a"))
    var sparkles := PackedVector2Array()
    for i in course.road.size():
        var side := 1 if i%2 else -1
        var t: Vector2 = course.tangent(i)
        var p: Vector2 = course.road[i]+t.orthogonal()*side*rng.randf_range(323,378)
        batch.circle(p,rng.randf_range(0.9,3.4),Color("c6855777"))
        var q := p + t.orthogonal()*side*rng.randf_range(70,145)
        sparkles.append(q)
        sparkles.append(q+t*rng.randf_range(2,21))
    batch.dashes(sparkles,Color("f1fff299"),1.9)


func _beach() -> void:
    for j in [-1,1]:
        var x: int = j*25
        batch.box(x-17,-34,35,72,SOIL)
        batch.box(x-18,-37,35,72,PAPER)
        for k in 4:
            batch.box(x-17,-29+k*15,33,8,RED if j == 1 else SEA)
        batch.dot(x+2,5,12,SHADE)
        batch.dot(x,2,11,WHITE)
        batch.dot(x-1,1,8,SUN)
    batch.dot(3,-37,9,Color("fd623b"))
    batch.dot(0,-39,4,PAPER)
