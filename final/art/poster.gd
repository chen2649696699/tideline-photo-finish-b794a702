extends "res://art/brush.gd"
## Hand-built travel poster. The static illustration stays on one retained canvas.
const SKY = Color("43c5dd")
const CORAL = Color("ff552d")
const PALE = Color("fff1c3")
const ROCK = Color("255774")
const GLASS = Color("11324c")
const TIRE = Color("0b1526")


func _ready() -> void:
    init_fonts()


func _draw() -> void:
    _horizon()
    _coast()
    _speedway()
    draw_set_transform(Vector2(523,329),-0.035,Vector2(1.03,1.03))
    _body()
    # Wheel geometry is drawn in poster space, within the same perspective.
    for wheel in [[519,236,77,98],[787,176,46,75]]:
        _wheel(wheel[0],wheel[1],wheel[2],wheel[3])
    _details()
    reset_stylus()
    _matte()


func _horizon() -> void:
    shade(0,0,1440,345,Color("047eb3"),Color("91e7de"))
    dot(1046,220,159,Color("83d7dc"))
    dot(1046,220,147,Color("ffe29a"))
    dot(1046,220,129,Color("ffedb3"))
    for band in [[0,86,118,10],[655,224,389,5],[875,236,355,3],[745,186,248,3],
        [1027,204,324,4],[889,263,262,7],[862,273,173,3]]:
        box(band[0],band[1],band[2],band[3],Color("fff3d7b6"))
    # High wind-stretched clouds with a warm underside.
    poly([404,75,629,71,651,59,693,59,719,38,781,38,794,42,810,53,851,53,
        862,63,891,62,961,75,876,78,635,80],PAPER)
    poly([510,87,690,73,767,68,785,60,812,63,823,70,910,76,781,85],Color("a1e4df"))
    poly([1122,111,1219,97,1242,70,1275,62,1291,37,1323,25,1360,30,1380,52,
        1416,47,1440,51,1440,113,1329,117],PAPER)
    poly([1209,114,1259,101,1311,100,1335,87,1386,93,1440,69,1440,117],Color("bee9de"))
    poly([637,175,664,159,694,158,709,145,753,147,765,164,825,173,689,177],PALE)
    shade(0,301,1440,240,Color("0299b3"),Color("28c5bc"))
    poly([298,277,566,197,620,200,771,239,838,236,900,257,932,258,1004,296,1049,305,298,306],Color("4d9cb1"))
    poly([400,303,716,231,761,235,810,259,841,260,911,304],Color("267f9a"))
    poly([1440,174,1380,203,1301,239,1206,268,1140,267,1051,299,1440,300],Color("67a8b5"))
    var r := RandomNumberGenerator.new()
    r.seed = 8876
    for i in 158:
        var x := r.randf_range(499,1424)
        var y := r.randf_range(304,465)
        var glint := r.randf_range(6,83)
        var tint := Color("b2f1ddab") if i%4 else Color("fff4c7e9")
        if absf(x-1020) < 46+(y-300)*0.67:
            tint = PALE
        stroke(x,y,x+glint,y,r.randf_range(0.6,2.4),tint)
    for j in [[795,346,1.2],[1130,315,0.67],[942,326,0.52],[713,381,0.48]]:
        draw_set_transform(Vector2(j[0],j[1]),0,Vector2(j[2],j[2]))
        poly([-20,0,-1,-43,-1,-2],PALE)
        poly([1,-5,1,-55,12,-21,17,-5],PAPER)
        poly([-24,1,21,-1,15,5,-15,5],ROCK)
        stroke(-32,6,27,6,2,PAPER)
        reset_stylus()


func _coast() -> void:
    # Headland and lighthouse to the right of the start.
    poly([1110,323,1156,300,1183,274,1231,256,1262,208,1328,210,1402,138,
        1440,114,1440,362,1308,342],Color("1d5f76"))
    poly([1166,307,1204,266,1242,258,1268,212,1327,208,1244,286],Color("f6ac71"))
    poly([1242,276,1278,229,1317,222,1307,243,1264,267],Color("ad7360"))
    poly([1291,295,1342,194,1400,173,1440,119,1440,211,1357,275],Color("467064"))
    for t in [[1283,221,47,47],[1341,199,65,57],[1399,166,59,64],[1310,247,49,34],
        [1387,232,54,42],[1218,260,46,31]]:
        var x: float = t[0]
        var y: float = t[1]
        var w: float = t[2]
        var h: float = t[3]
        box(x,y-h,w,h,PALE)
        box(x+w*0.65,y-h,w*0.35,h,Color("bf8a6a"))
        for j in 3:
            box(x+6+j*8,y-h+7,4,9,ROCK)
        box(x+10,y-13,8,13,ROCK)
        poly([x-5,y-h,x+7,y-h-9,x+w-8,y-h-9,x+w+4,y-h],Color("ed5937"))
    for j in 20:
        dot(1158+j*17,300-4*j+12*sin(j*4.57),12+j*0.52,Color("124c51") if j%2 else Color("247765"))
    poly([1239,231,1249,111,1271,111,1282,231],PAPER)
    poly([1261,111,1271,111,1282,231,1263,231],Color("eac292"))
    for y in [136,184]:
        var w: float = 12+(y-110)*0.08
        poly([1260-w,y,1260+w,y,1262+w,y+21,1258-w,y+21],CORAL)
        box(1253,y+4,5,12,ROCK)
    box(1248,91,24,19,GLASS)
    box(1251,94,7,13,SUN)
    box(1260,94,7,13,PALE)
    box(1240,109,40,6,INK)
    poly([1242,91,1260,77,1278,91],CORAL)
    stroke(1260,79,1260,62,2,INK)
    box(1256,212,10,19,INK)
    for b in [[758,117,0.70],[832,126,0.46],[986,171,0.62],[1024,150,0.82],[1070,175,0.44]]:
        draw_set_transform(Vector2(b[0],b[1]),-0.22,Vector2(b[2],b[2]))
        poly([-26,-5,-8,-5,1,0,11,-8,26,-8,11,-4,0,6,-9,0],INK)
        reset_stylus()
    # Rim lights, outer rocks and foam.
    poly([1087,331,1110,318,1166,318,1178,298,1199,295,1238,314,1278,301,
        1359,277,1439,263,1439,365,1178,335],ROCK)
    stroke(1092,333,1250,337,3,PALE)
    path([1298,327,1320,308,1368,310,1419,290,1444,292],4,Color("68c6c0"))
    _palm(1394,335,0.84,-0.42)
    _palm(1433,337,1.25,0.21)


func _palm(x: float, y: float, scale_factor: float, bend: float) -> void:
    draw_set_transform(Vector2(x,y),bend,Vector2(scale_factor,scale_factor))
    poly([-9,0,-6,-102,15,-171,13,-215,21,-215,23,-167,7,-101,12,0],Color("163748"))
    var leaves := [[-105,-226,-54,-223,0],[-70,-290,-36,-265,1],[11,-314,4,-277,0],
        [100,-278,52,-269,1],[136,-211,81,-222,0],[98,-144,81,-185,1],[-79,-150,-48,-210,0]]
    for l in leaves:
        var mid := Vector2(l[2],l[3])
        var tip := Vector2(l[0],l[1])
        var n := (tip - Vector2(15,-215)).normalized().orthogonal()
        var parts := PackedVector2Array([Vector2(15,-214),mid+n*20,tip,mid-n*8,
            mid.lerp(Vector2(15,-214),0.2),mid-n*19])
        draw_colored_polygon(parts,Color("114656") if l[4] else Color("0a394a"))
    reset_stylus()


func _speedway() -> void:
    poly([0,544,1440,310,1440,810,0,810],Color("3f5465"))
    poly([0,602,1440,354,1440,810,0,810],Color("344253"))
    poly([0,720,1440,485,1440,810,0,810],Color("2f394d"))
    poly([0,597,1440,346,1440,352,0,611],SUN)
    poly([0,556,1440,325,1440,348,0,588],PAPER)
    for i in 16:
        var x := float(i*100)
        var y := 556 - x*0.1604
        poly([x,y,x+60,y-9.65,x+20,y+15,x-40,y+25],CORAL)
    poly([0,811,1440,583,1440,617,265,811],Color("f5e4bb"))
    var r := RandomNumberGenerator.new()
    r.seed = 63884
    for i in 54:
        var x := r.randf_range(60,1530)
        var y := r.randf_range(540,890)
        var w := r.randf_range(21,285)
        stroke(x,y,x+w,y-w*0.149,r.randf_range(1,4),Color("142239aa") if i%2 else Color("91bfd632"))
    for i in 4:
        stroke(609+i*26,806,1467,673+i*5,1+i*3,Color("0c1a2e8d"))
    for i in 6:
        stroke(870+64*i,854,1550+i*40,753,4+i*3,Color("dc644270"))

func _body() -> void:
    # Low front three-quarter view. The bonnet and the flanks have distinct
    # planes so that the number, lamps and wheel wells remain readable at 720p.
    poly([-14,302,38,263,752,176,1024,214,427,348,306,363],Color("00091a88"))
    poly([16,289,273,215,860,162,990,200,450,334,293,352],Color("081222"))
    poly([32,283,49,168,134,167,157,263,111,303,61,302],TIRE)
    # Rear wing and the outboard fin.
    poly([663,16,818,11,880,24,741,38,682,35],TIRE)
    poly([698,17,814,13,870,23,729,26],Color("415d6e"))
    poly([735,32,749,31,760,80,744,82],TIRE)
    poly([811,27,821,29,821,92,803,85],TIRE)
    poly([822,4,880,9,874,40,822,37],Color("8c2221"))
    poly([823,2,882,6,877,17,825,14],CORAL)
    # Body shell.
    poly([17,243,38,201,106,158,202,122,291,99,382,40,445,15,534,4,609,12,665,34,
        719,66,795,64,840,80,875,110,869,184,842,212,410,321,279,339,8,293],Color("7a1e28"))
    poly([21,238,38,201,103,160,222,119,319,93,401,34,458,14,545,7,625,17,
        719,67,790,65,849,85,870,112,845,167,713,216,408,300,285,319,23,284],CORAL)
    poly([22,230,45,200,109,157,219,118,313,95,525,112,396,181,340,221,268,244,34,222],Color("ff9040"))
    poly([37,200,136,149,312,95,490,110,328,176,240,207,61,212],Color("ff6928"))
    poly([143,154,251,122,361,112,321,145,228,175,136,196,63,199],Color("fe4921"))
    poly([326,150,446,117,546,99,735,69,784,76,607,148,522,153,367,214],Color("ffae44"))
    # Side sill and lower intake in shadow.
    poly([417,216,621,154,766,101,839,102,862,118,858,183,705,240,484,291],Color("d52d20"))
    poly([560,221,655,214,778,157,732,245,529,290],Color("991a21"))
    poly([558,266,739,213,721,241,550,286],Color("f02c1c"))
    poly([589,245,693,182,758,142,719,205,649,232],Color("6a1a23"))
    poly([682,144,737,114,715,150,695,196,671,212,682,174],TIRE)
    poly([681,147,728,124,712,140,683,163],Color("351e2c"))
    poly([566,281,748,225,741,253,550,312],TIRE)
    poly([577,276,734,226,728,236,576,287],Color("ff6b20"))
    # Wraparound windshield, roof rail and side window.
    poly([257,113,321,81,404,35,454,18,534,11,590,17,662,40,726,78,504,130],TIRE)
    poly([301,102,407,39,460,22,528,17,576,22,527,69,490,117],Color("235576"))
    poly([311,101,411,43,470,22,539,18,571,23,539,48,477,50,429,66,393,104],Color("388ca9"))
    poly([318,100,408,46,466,26,518,22,461,41,435,63,413,62,371,104],Color("80c6cc"))
    poly([355,87,403,53,430,44,382,84],Color("caf0da"))
    poly([311,104,411,93,445,76,536,61,486,116],GLASS)
    poly([331,108,363,95,406,97,442,104,479,99,484,115],TIRE)
    poly([411,38,456,18,525,9,584,11,627,20,671,43,600,26,553,18,492,19],Color("ff9f41"))
    poly([439,24,499,13,537,12,565,15,501,17],PAPER)
    poly([503,126,592,23,604,25,534,120],CORAL)
    poly([548,110,605,32,669,54,699,77],Color("285877"))
    poly([550,109,606,34,637,45,585,101],Color("428aa0"))
    poly([570,103,606,45,612,47,586,99],Color("a6d5d5"))
    poly([588,102,633,46,656,53,622,94],Color("164058"))
    poly([628,96,661,58,688,77],Color("0b2539"))
    path([527,131,610,107,733,77,807,72],3.4,Color("ffd074"))
    path([430,204,620,143,737,102,803,89],3.4,Color("fa9336"))
    # Two cream stripes trace the bonnet and drop over the nose.
    poly([103,213,160,176,252,136,342,108,387,111,304,146,219,188,180,225],PAPER)
    poly([189,226,218,196,261,172,406,112,418,114,294,171,246,201,208,228],PALE)
    poly([102,213,180,225,174,244,95,232],Color("f4c572"))
    poly([189,226,208,228,203,249,184,245],Color("f3c367"))
    poly([92,185,140,162,183,157,174,164,119,183],TIRE)
    poly([233,192,312,154,372,146,321,168],TIRE)
    path([246,188,316,158,345,154],3,ROCK)
    path([86,194,181,146,290,116,426,128],1.6,Color("e84928"))
    # Flush headlamps and the apron.
    poly([13,238,38,197,103,205,84,230,55,236],Color("bd2522"))
    poly([30,215,44,201,98,207,83,226,27,223],TIRE)
    poly([43,205,90,210,80,220,31,217],PAPER)
    poly([19,242,82,243,119,258,246,272,287,265,430,213,406,294,266,331,15,283],Color("c42524"))
    poly([242,223,269,207,365,180,419,165,376,211,302,240,253,248],Color("b11b21"))
    poly([249,222,280,206,407,173,375,204,308,233,253,241],TIRE)
    poly([265,220,291,207,397,180,374,194,308,219,265,230],PAPER)
    path([271,233,307,227,371,201],3,Color("ffbe5a"))
    poly([262,260,390,216,374,263,332,287,256,292],TIRE)
    poly([275,261,377,226,356,254,285,278],Color("242939"))
    stroke(281,265,373,233,4,INK)
    stroke(278,275,359,247,4,INK)
    poly([12,244,56,245,52,283,14,276],TIRE)
    poly([74,246,240,266,221,318,52,292],Color("7a1e28"))
    poly([75,251,232,270,213,309,57,287],TIRE)
    for j in 4:
        stroke(75,257+j*7,216,273+j*7,2.0,Color("314050"))
    poly([9,278,247,315,382,268,434,237,426,301,278,340,2,297],Color("e63c1e"))
    poly([0,286,270,323,411,272,410,302,275,347,0,303],TIRE)
    path([4,288,272,325,405,280],4,Color("ff963c"))
    path([5,301,274,343,409,298],3,Color("4a5a64"))
    poly([64,292,152,305,150,314,61,301],PALE)
    poly([164,307,182,310,179,319,162,317],PALE)
    # Wheel wells.
    oval(510,231,103,112,Color("8a1b21"))
    oval(515,235,97,108,TIRE)
    oval(786,177,64,85,Color("891c28"))
    oval(786,182,59,82,TIRE)

func _wheel(x: float,y: float,a: float,b: float) -> void:
    oval(x-21,y+2,a+12,b,TIRE)
    oval(x-8,y,a+8,b,Color("1e2639"))
    oval(x,y,a,b,Color("101b2d"))
    oval(x+8,y,a*0.78,b*0.79,Color("637587"))
    oval(x+10,y,a*0.74,b*0.75,TIRE)
    oval(x+10,y,a*0.63,b*0.65,Color("3a485d"))
    oval(x+9,y,a*0.54,b*0.57,Color("132339"))
    oval(x+a*0.52,y+b*0.05,a*0.17,b*0.33,FLAME)
    for j in 9:
        var rot := j*TAU/9.0+0.24
        var p := Vector2(x+10,y)
        var rim := p + Vector2.from_angle(rot)*Vector2(a*0.73,b*0.74)
        var elbow := p + Vector2.from_angle(rot-0.24)*Vector2(a*0.46,b*0.48)
        var lit := Color("dfdfc9") if j>4 else Color("9ba9aa")
        draw_line(p,elbow,Color("172338"),a*0.20,true)
        draw_line(p,elbow,lit,a*0.11,true)
        draw_line(elbow,rim,lit,a*0.08,true)
        var outer := p + Vector2.from_angle(rot+0.12)*Vector2(a*0.73,b*0.74)
        draw_line(elbow,outer,Color("718293"),a*0.045,true)
    oval(x+11,y,a*0.22,b*0.22,Color("253548"))
    oval(x+12,y,a*0.125,b*0.135,PALE)
    oval(x+12,y,a*0.08,b*0.08,Color("505b64"))
    for j in [0,1,2]:
        var arc := PackedVector2Array()
        for k in 16:
            arc.append(Vector2(x,y)+Vector2.from_angle(2.55+j*2.0+k*0.064)*Vector2(a*0.89,b*0.91))
        draw_polyline(arc,Color("718091"),2.8,true)


func _details() -> void:
    # Arch reflections, mirrors, door number and aero hardware.
    path([407,228,420,185,448,144,481,126,513,122,542,126,563,137],3.7,Color("ffc477"))
    path([730,144,750,110,775,94,800,95,815,103],3,Color("ffc477"))
    stroke(550,64,535,116,8,TIRE)
    poly([521,97,542,86,582,80,598,92,590,111,548,113,521,108],TIRE)
    poly([522,97,548,85,578,81,596,92,581,96,542,102],Color("fe692d"))
    poly([186,118,174,103,177,88,204,85,230,93,240,109,233,116],TIRE)
    poly([176,101,177,88,207,86,221,93,184,102],FLAME)
    path([614,107,605,148,603,226,657,208,679,131,688,91],1.5,Color("8e211f"))
    stroke(660,109,679,105,4.7,TIRE)
    poly([611,143,682,122,662,199,607,219],PAPER)
    poly([620,157,627,153,619,180,628,176,632,155,641,152,635,174,
        640,173,637,182,633,183,630,197,620,201,624,187,610,191],INK)
    poly([651,149,665,140,653,190,642,194,652,157,645,162],INK)
    for j in 3:
        poly([400+j*10,158-j*3,420+j*10,137-j*3,426+j*10,137-j*3,407+j*10,157-j*3],TIRE)
    stroke(851,95,865,103,6,Color("ffcb60"))
    stroke(316,249,341,241,4,PALE)
    stroke(30,233,56,234,3,PALE)
    # Headlight star.
    for l in [[296,211,1.0],[48,212,0.48]]:
        var x: float = l[0]
        var y: float = l[1]
        var a: float = l[2]
        poly([x-74*a,y+18*a,x-4*a,y-1,x-7*a,y-29*a,x+2,y-4,x+75*a,y-20*a,
            x+5,y+1,x+8*a,y+29*a,x-2,y+5],Color.WHITE)


func _matte() -> void:
    shade(0,0,834,810,NIGHT,Color("0b1d3500"),true)
    poly([0,0,640,0,477,810,0,810],Color("09192cf7"))
    poly([0,0,208,0,49,810,0,810],Color("10334b35"))
    poly([463,0,584,0,435,810,319,810],Color("16395138"))
    poly([603,0,605,0,442,810,440,810],Color("b0ecf036"))
    poly([640,0,653,0,616,177,604,177],FLAME)
    poly([661,0,672,0,648,113,638,113],PAPER)
    poly([525,572,533,572,485,810,477,810],SUN)
    poly([0,779,521,779,513,810,0,810],FLAME)
    for i in 6:
        slant(455+i*13,779,6,31,NIGHT,7.0)
    shade(510,725,930,85,Color("0b192b00"),Color("071628a9"))
