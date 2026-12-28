extends "res://art/brush.gd"
## Original short-tail racing coupe, nose at +x. Local datum (0,0) is the timer.
var blue := false
var brake := false
var beacon := false
var steering := 0.0
var comparison := false


func configure(cool := false) -> void:
    blue = cool
    queue_redraw()


func lights(on: bool, turn: int) -> void:
    var wheel := snappedf(turn * 0.0035,0.065)
    if brake != on or not is_equal_approx(wheel,steering):
        steering = wheel
        brake = on
        queue_redraw()


func _ready() -> void:
    init_fonts()


func _draw() -> void:
    var base := Color("08c6ce") if blue else Color("ff4425")
    var light := Color("4ef4ed") if blue else Color("ff8040")
    var dark := Color("196282") if blue else Color("a32121")
    var flash := Color("bcffff") if blue else Color("ffd47e")
    var rim := Color("9bffff") if blue else Color("ffe29f")
    var edge := Color("062438")
    if not comparison:
        oval(-3,4,57,28,Color("03232d52"))
        oval(-2,4,49,27,Color("07112288"))
    if blue and not comparison:
        poly([-50,-28,31,-28,50,-21,55,-10,55,10,50,21,31,28,-50,28],Color("88fff694"))
        for side in [-1,1]:
            path([-51,side*29,-29,side*29,-19,side*26,36,side*26,48,side*21],1.8,MINT)
    for side in [-1,1]:
        draw_set_transform(Vector2(28,20*side),steering)
        box(-11,-5,22,10,edge)
        box(-7,-4,12,8,Color("28313d"))
        reset_stylus()
        box(-40,15*side-8,22,16,edge)
    # Dark undertray and front splitter.
    poly([-47,-22,-31,-25,30,-24,47,-20,52,-13,52,13,47,20,30,24,-31,25,-47,22],edge)
    poly([-46,-22,-24,-24,-9,-21,18,-21,25,-23,38,-22,47,-17,50,-10,
        50,10,47,17,38,22,25,23,18,21,-9,21,-24,24,-46,22],dark)
    poly([-45,-20,-28,-23,-12,-21,19,-21,26,-23,38,-22,47,-16,49,-7,
        49,9,44,17,33,21,-20,21,-44,18],base)
    poly([-44,-20,-29,-23,-15,-21,19,-21,27,-23,37,-22,45,-17,32,-18,
        18,-16,-20,-16,-39,-14],light)
    poly([17,-13,34,-17,45,-13,48,-7,48,8,43,14,35,15,15,11],light)
    poly([23,-10,44,-12,48,-5,48,9,41,13,22,10],base)
    for side in [-1,1]:
        draw_set_transform(Vector2.ZERO,0,Vector2(1,side))
        poly([-17,20,-12,16,9,17,17,20,7,21,-7,20],dark)
        poly([-27,20,-20,17,-12,17,-17,21],INK)
        poly([31,14,43,11,48,10,46,16,38,19],INK)
        poly([34,15,45,12,44,15,40,17,36,17],PAPER)
        stroke(42,12,45,12,1.4,flash)
        stroke(23,9,34,7,1.25,dark)
        poly([23,6,29,5,31,7,25,8],edge)
        poly([7,16,13,17,10,25,7,25],edge)
        poly([8,21,12,21,11,27,7,26],light)
        stroke(-41,12,-44,19,2.8,INK)
        reset_stylus()
    # Cabin, glazing and asymmetric reflections.
    poly([-34,-10,-18,-16,7,-17,19,-14,24,-8,24,8,19,14,7,17,-18,16,-34,10],edge)
    poly([6,-11,17,-14,21,-8,21,9,17,13,6,10,9,3,9,-4],Color("28405a"))
    poly([7,-10,16,-13,20,-7,20,4,17,9,14,3],Color("9ed6cf"))
    poly([-29,-10,-19,-13,-15,-9,-15,10,-26,10,-31,7],Color("43637a"))
    for j in 4:
        stroke(-28+j*3,-9,-29+j*3,10,1.4,edge)
    poly([-18,-10,-8,-14,3,-12,8,-7,8,7,3,12,-10,13,-18,10],base)
    poly([-17,-10,-10,-13,2,-12,6,-9,-15,-7],light)
    path([-26,-11,-14,-16,5,-16,17,-14],1.2,flash)
    path([-18,12,3,13,17,15],1.3,dark)
    stroke(-14,-3,5,-3,5,PAPER)
    stroke(-14,2,5,2,1.4,SUN if not blue else AQUA)
    stroke(25,-3,48,-3,5,PAPER)
    stroke(25,2,48,2,1.4,SUN if not blue else AQUA)
    poly([-39,-16,-35,-14,-34,14,-39,16],dark)
    for side in [-1,1]:
        box(-45,side*13-4,3,8,Color("7c1622"))
        if brake:
            dot(-46,side*13,7,Color("ff312788"))
        stroke(-45,side*9,-45,side*17,3.0,Color("fff2bb") if brake else Color("ff7859"))
    # High mounted wing and end plates.
    poly([-48,-22,-42,-21,-39,-13,-39,13,-42,21,-48,22],edge)
    stroke(-44,-19,-44,19,1.6,Color("65808b"))
    box(-50,-24,10,3,rim)
    box(-50,21,10,3,rim)
    stroke(-34,-21,-24,-22,1.25,flash)
    if beacon:
        dot(0,0,4,NIGHT)
        dot(0,0,2.2,PAPER)
