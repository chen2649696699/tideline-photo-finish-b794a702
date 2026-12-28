extends Node2D
## A small vector drawing kit shared by the poster, the circuit and timing views.
## Points are in a 1440 x 810 design space unless a local transform is set.
const PAPER = Color("fff6dc")
const SUN = Color("ffda61")
const INK = Color("102038")
const NIGHT = Color("091929")
const MINT = Color("77f8d6")
const AQUA = Color("16dfc8")
const FLAME = Color("ff5133")
const EMBER = Color("de321e")
const FOG = Color("a6c0c9")
const SEA = Color("009caa")
const BOARD = Vector2(1440,810)

static var normal: Font
static var bold: Font
static var italic: Font
static var mono: Font
static var chinese: Font
static var han_available := false
static var zh := false


static func init_fonts() -> void:
    if normal != null:
        return
    normal = ThemeDB.fallback_font
    var heavy := FontVariation.new()
    heavy.base_font = normal
    heavy.variation_embolden = 0.78
    bold = heavy
    var tilted := FontVariation.new()
    tilted.base_font = normal
    tilted.variation_embolden = 0.96
    tilted.variation_transform = Transform2D(Vector2(1.06,0.19), Vector2(0,1), Vector2.ZERO)
    italic = tilted
    var fixed := SystemFont.new()
    fixed.font_names = ["Menlo", "Consolas", "DejaVu Sans Mono", "Liberation Mono"]
    mono = fixed
    var host := SystemFont.new()
    host.font_names = ["PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC", "Heiti SC",
        "Source Han Sans SC", "WenQuanYi Micro Hei", "Noto Sans SC", "Droid Sans Fallback"]
    host.font_weight = 600
    chinese = host
    han_available = host.has_char("赛".unicode_at(0)) and host.has_char("练".unicode_at(0))
    zh = han_available


func lang(cn: String, en: String) -> String:
    return cn if zh else en


func tx(x: float, y: float, s: String, size: int, col: Color = PAPER, style := 0, anchor := 0, cap := 0.0) -> void:
    if s.is_empty():
        return
    var face: Font = [normal, bold, italic, mono, chinese][style]
    if zh:
        for j in s.length():
            if s.unicode_at(j) > 0x2fff:
                face = chinese
                break
    var wide := face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
    if cap > 0 and wide > cap:
        size = maxi(10, floori(size * cap / wide))
        wide = face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
    if anchor == 1:
        x -= wide * 0.5
    elif anchor == 2:
        x -= wide
    draw_string(face,Vector2(roundf(x),roundf(y)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)


func spaced(x: float,y: float,s: String, size: int, gap: float, col := PAPER) -> void:
    for ch in s:
        tx(x,y,ch,size,col,1)
        x += bold.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x + gap


func box(x: float, y: float, w: float, h: float, col: Color) -> void:
    draw_rect(Rect2(x,y,w,h),col)


func slant(x: float,y: float,w: float,h: float,col: Color,k := 14.0) -> void:
    poly([x+k,y,x+w+k,y,x+w,y+h,x,y+h],col)


func stroke(x: float,y: float,x2: float,y2: float,w: float,col: Color) -> void:
    draw_line(Vector2(x,y),Vector2(x2,y2),col,w,true)


func dot(x: float,y: float,r: float,col: Color) -> void:
    draw_circle(Vector2(x,y),r,col,true,-1,true)


func oval(x: float,y: float,w: float,h: float,col: Color, sides := 32) -> void:
    var pts := PackedVector2Array()
    for i in sides:
        pts.append(Vector2(x,y) + Vector2.from_angle(TAU*i/sides)*Vector2(w,h))
    draw_colored_polygon(pts,col)


func points(flat: Array) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in range(0,flat.size(),2):
        pts.append(Vector2(flat[i],flat[i+1]))
    return pts


func poly(flat: Array, col: Color) -> void:
    var pts := points(flat)
    draw_colored_polygon(pts,col)
    if col.a > 0.98:
        pts.append(pts[0])
        draw_polyline(pts,col,0.48,true)


func path(flat: Array, width: float, col: Color, aa := true) -> void:
    draw_polyline(points(flat),col,width,aa)


func shade(x: float, y: float, w: float, h: float, top: Color, bottom: Color, sideways := false) -> void:
    var colors := PackedColorArray([top,bottom,bottom,top] if sideways else [top,top,bottom,bottom])
    draw_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)]), colors)


func flag(x: float, y: float, s: float, cols := 5, rows := 3, c1 := PAPER, c2 := INK) -> void:
    for row in rows:
        for col in cols:
            box(x+s*col,y+s*row,s+0.1,s+0.1,c1 if (row + col)%2 == 0 else c2)


func chevron(x: float, y: float, size: float, col: Color) -> void:
    poly([x-size*0.5,y-size*0.62,x+size*0.12,y-size*0.62,x+size*0.64,y,
        x+size*0.12,y+size*0.62,x-size*0.5,y+size*0.62,x,y],col)


func reset_stylus() -> void:
    draw_set_transform(Vector2.ZERO)


func keycap(x: float,y: float,w: float,label: String,bright := false) -> void:
    var fill := PAPER if bright else Color("163044")
    box(x,y,w,30,fill)
    draw_rect(Rect2(x,y,w,30), Color("6a8792") if not bright else PAPER,false,1.2)
    tx(x+w/2.0,y+21,label,16,INK if bright else PAPER,1,1,w-6)


func mark(x: float,y: float,s := 1.0,col := FLAME) -> void:
    draw_set_transform(Vector2(x,y),0,Vector2(s,s))
    poly([8,0,52,0,46,10,33,10,18,36,6,36,21,10,2,10],col)
    poly([38,14,49,14,36,36,25,36],col)
    reset_stylus()
