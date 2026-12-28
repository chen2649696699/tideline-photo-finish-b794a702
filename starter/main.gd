extends "res://art/brush.gd"
## Editable workshop. You can drive and inspect both circuits immediately.
## Replace this sandbox with the requested time trial, review and practice flow.
const Course = preload("res://core/course.gd")
const Drive = preload("res://core/drive.gd")
const Car = preload("res://art/coupe.gd")
const Island = preload("res://art/island.gd")

var world := Node2D.new()
var road
var car
var driver
var map_view := false
var panel: Node2D


func _ready() -> void:
    init_fonts()
    add_child(world)
    panel = Node2D.new()
    panel.draw.connect(_instructions)
    add_child(panel)
    reset(true)


func reset(practice: bool) -> void:
    if road:
        road.queue_free()
        car.queue_free()
    driver = Drive.new(Course.new(practice))
    road = Island.new(driver.track)
    car = Car.new()
    world.add_child(road)
    world.add_child(car)
    map_view = false
    place()


func place() -> void:
    car.position = Vector2(driver.pos) / Course.SCALE
    car.rotation = driver.yaw * TAU / 4096.0
    car.lights(Input.is_key_pressed(KEY_S),driver.steering)
    if map_view:
        world.rotation = 0.0
        world.scale = Vector2.ONE * (0.255 if driver.track.practice else 0.158)
        world.position = Vector2(284,467) if driver.track.practice else Vector2(747,630)
    else:
        world.rotation = -PI/2.0 - car.rotation
        world.scale = Vector2.ONE * 0.88
        world.position = Vector2(720,565) - world.transform.basis_xform(car.position)
    panel.queue_redraw()


func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_1:
                reset(true)
            KEY_2:
                reset(false)
            KEY_R:
                reset(driver.track.practice)
            KEY_TAB:
                map_view = not map_view
                place()
            KEY_L:
                if han_available:
                    zh = not zh
                    panel.queue_redraw()


func _physics_process(_delta: float) -> void:
    if map_view:
        return
    var mask := 0
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        mask |= Drive.GAS
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        mask |= Drive.BRAKE
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        mask |= Drive.LEFT
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        mask |= Drive.RIGHT
    driver.step(mask)
    place()


func _instructions() -> void:
    panel.draw_rect(Rect2(40,37,530,108),NIGHT)
    panel.draw_rect(Rect2(40,37,8,108),FLAME)
    panel.draw_string(italic,Vector2(74,86),"TIDELINE    /    WORKSHOP",HORIZONTAL_ALIGNMENT_LEFT,-1,32,PAPER)
    var sub := lang("起始工程    仅自由驾驶，计时与过门待实现","Free drive only. Scoring and timing are open tasks.")
    panel.draw_string(chinese if zh else normal,Vector2(74,124),sub,HORIZONTAL_ALIGNMENT_LEFT,-1,19,MINT)
    var label := lang("1  练习场      2  环线      WASD  驾驶      R  复位      TAB  查看路线      L  EN",
        "1  DOCK     2  CIRCUIT     WASD  DRIVE     R  RESET     TAB  MAP     L  LANGUAGE")
    panel.draw_rect(Rect2(40,721,1020,55),NIGHT)
    panel.draw_string(chinese if zh else bold,Vector2(74,756),label,HORIZONTAL_ALIGNMENT_LEFT,-1,21,PAPER)
