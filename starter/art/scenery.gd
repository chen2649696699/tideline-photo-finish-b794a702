extends RefCounted
## Bake flat, ordered vector shapes into one untextured mesh per circuit.
## A vertex carries its own color. No screen-sized cache or runtime image loads.
var vertices := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var frame := Transform2D.IDENTITY
var labels := []


func set_frame(p: Vector2,angle := 0.0,ratio := Vector2.ONE) -> void:
    frame = Transform2D(angle,ratio,0.0,p)


func reset() -> void:
    frame = Transform2D.IDENTITY


func bake() -> ArrayMesh:
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_COLOR] = colors
    arrays[Mesh.ARRAY_INDEX] = indices
    var result := ArrayMesh.new()
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return result


func vertex(p: Vector2,ink: Color) -> void:
    vertices.append(frame*p)
    colors.append(ink)


func triangle(a: int,b: int,c: int) -> void:
    indices.append(a)
    indices.append(b)
    indices.append(c)


func quad(a: Vector2,b: Vector2,c: Vector2,d: Vector2,ink: Color) -> void:
    var k := vertices.size()
    vertex(a,ink)
    vertex(b,ink)
    vertex(c,ink)
    vertex(d,ink)
    triangle(k,k+1,k+2)
    triangle(k,k+2,k+3)


func box(x: float,y: float,w: float,h: float,ink: Color) -> void:
    quad(Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h),ink)


func face(path_points: PackedVector2Array,ink: Color) -> void:
    var tris := Geometry2D.triangulate_polygon(path_points)
    if tris.is_empty():
        push_error("Non-simple scenery polygon")
        return
    var k := vertices.size()
    for p in path_points:
        vertex(p,ink)
    for j in tris:
        indices.append(k+j)


func poly(coords: Array,ink: Color) -> void:
    var v := PackedVector2Array()
    for i in range(0,coords.size(),2):
        v.append(Vector2(coords[i],coords[i+1]))
    face(v,ink)


func oval(x: float,y: float,w: float,h: float,ink: Color,segments := 24) -> void:
    var start := vertices.size()
    for i in segments:
        vertex(Vector2(x,y)+Vector2.from_angle(TAU*i/segments)*Vector2(w,h),ink)
    for i in range(1,segments-1):
        triangle(start,start+i,start+i+1)


func circle(p: Vector2,r: float,ink: Color) -> void:
    oval(p.x,p.y,r,r,ink,clampi(ceili(PI*sqrt(r*1.5)),7,72))


func dot(x: float,y: float,r: float,ink: Color) -> void:
    circle(Vector2(x,y),r,ink)


func segment(p: Vector2,q: Vector2,width: float,ink: Color) -> void:
    var v := (q-p).normalized().orthogonal()*(width*0.5)
    quad(p-v,p+v,q+v,q-v,ink)


func stroke(x: float,y: float,x2: float,y2: float,width: float,ink: Color) -> void:
    segment(Vector2(x,y),Vector2(x2,y2),width,ink)


func dashes(pts: PackedVector2Array,ink: Color,width: float) -> void:
    for i in range(0,pts.size(),2):
        segment(pts[i],pts[i+1],width,ink)


func strip(pts: PackedVector2Array, ink: Color, width: float) -> void:
    # Share adjacent edge vertices, including the join across the start line.
    var loop: bool = pts[0]==pts[-1]
    var count := pts.size()-int(loop)
    var first := vertices.size()
    for i in count:
        var a := pts[i]-pts[(i+count-1)%count]
        var b := pts[(i+1)%count]-pts[i]
        if not loop and i==0:
            a = b
        if not loop and i==count-1:
            b = a
        var u := a.normalized().orthogonal()
        var v := b.normalized().orthogonal()
        var miter := (u+v)*((width*0.5)/maxf(1.0+u.dot(v),0.48))
        vertex(pts[i]-miter,ink)
        vertex(pts[i]+miter,ink)
        if i>0 or loop:
            var prev := first+2*((i+count-1)%count)
            var curr := first+2*i
            triangle(prev,prev+1,curr)
            triangle(curr,prev+1,curr+1)


func path(coords: Array,width: float,ink: Color) -> void:
    var v := PackedVector2Array()
    for i in range(0,coords.size(),2):
        v.append(Vector2(coords[i],coords[i+1]))
    strip(v,ink,width)


func flag(x: float,y: float,s: float,cols: int,rows: int,c1: Color,c2: Color) -> void:
    for j in rows:
        for i in cols:
            box(x+s*i,y+s*j,s+0.1,s+0.1,c1 if (i+j)%2==0 else c2)


func chevron(x: float,y: float,s: float,ink: Color) -> void:
    poly([x-s*0.5,y-s*0.62,x+s*0.12,y-s*0.62,x+s*0.64,y,
        x+s*0.12,y+s*0.62,x-s*0.5,y+s*0.62,x,y],ink)
