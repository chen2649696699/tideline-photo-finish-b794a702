extends "res://art/brush.gd"
## Hit regions are rebuilt alongside the text so mouse and keyboard call the same commands.
var app
var zones := []
var hot := ""


func _ready() -> void:
    init_fonts()


func zone(action: String,x: float,y: float,w: float,h: float) -> void:
    zones.append([action,Rect2(x,y,w,h)])


func hit(p: Vector2) -> String:
    for z in zones:
        if z[1].has_point(p):
            return z[0]
    return ""


func button(x: float,y: float,w: float,s: String,action: String,key: String,main := false) -> void:
    var glow := hot==action
    var bright := main or glow
    var color := (SUN if glow else PAPER) if bright else Color("20384a")
    var text_color := NIGHT if bright else PAPER
    slant(x,y+5,w,56,Color("02102265"),10.0)
    slant(x,y,w,56,color,10.0)
    var cap := 36.0 if key.length()<=1 else 65.0
    box(x+17,y+13,cap,30,NIGHT if bright else Color("365365"))
    tx(x+17+cap*0.5,y+34,key,15,PAPER,1,1,cap-5)
    tx(x+30+cap,y+36,s,22,text_color,1,0,w-42-cap)
    zone(action,x,y,w+9,56)


func utilities(x := 1174.0,y := 32.0) -> void:
    if han_available:
        slant(x+133,y,94,37,SUN if hot=="language" else NIGHT,8)
        tx(x+184,y+25,lang("L   EN","L   中文"),16,INK if hot=="language" else PAPER,1,1)
        zone("language",x+133,y,104,37)
    var on: bool = not app.motor.muted
    slant(x,y,123,37,SUN if hot=="mute" else NIGHT,8)
    var ink := NIGHT if hot=="mute" else PAPER
    tx(x+16,y+25,"M",16,ink,1)
    for i in 4:
        var n := 4+(i%3)*5 if on else 3
        box(x+36+i*4,y+26-n,2.8,n,(AQUA if on else FLAME) if hot!="mute" else INK)
    tx(x+62,y+24,lang("音效" if on else "静音","ON" if on else "OFF"),15,ink,1)
    zone("mute",x,y,130,37)


func toast(y := 700.0) -> void:
    if app.seconds < app.pill_until:
        slant(429,y,574,43,NIGHT)
        tx(720,y+29,app.pill,20,MINT,1,1,541)


func rules(x: float,y: float,w: float,alpha := 0.22) -> void:
    box(x,y,w,1,Color(FOG,alpha))
