extends SceneTree
## Inject events in physical window coordinates, including letterbox offsets.
## This test does not move the desktop pointer or change the keyboard layout.
const Game = preload("res://main.tscn")
var host
var factor:=1.0
var origin:=Vector2.ZERO
var failed:=0

func _initialize():
    trial.call_deferred()

func verify(ok,label):
    if not ok:
        failed+=1
        print("FAIL ",label)

func mouse(point,down=true,move=false):
    var location=origin+point*factor
    var e
    if move:
        e=InputEventMouseMotion.new()
    else:
        e=InputEventMouseButton.new()
        e.button_index=MOUSE_BUTTON_LEFT
        e.pressed=down
    e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
    e.position=location
    e.global_position=location
    Input.parse_input_event(e)
    Input.flush_buffered_events()

func key(physical):
    for down in [true,false]:
        var evt=InputEventKey.new()
        evt.keycode=0x044F
        evt.physical_keycode=physical
        evt.pressed=down
        Input.parse_input_event(evt)
        Input.flush_buffered_events()

func trial():
    var args=OS.get_cmdline_user_args()
    if DisplayServer.get_name()=="headless" or args.size()!=1 or not args[0].is_absolute_path() or DirAccess.dir_exists_absolute(args[0]) or DirAccess.make_dir_recursive_absolute(args[0])!=OK:
        print("Use a graphics window and -- <fresh absolute output folder>")
        quit(2)
        return
    host=Game.instantiate()
    host.vault.path=args[0].path_join("test.pb")
    root.add_child(host)
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var vp=Vector2(root.size)
    factor=min(vp.x/1440.0,vp.y/810.0)
    origin=(vp-Vector2(1440,810)*factor)/2
    print("WINDOW ",vp," CONTENT ",origin," x",factor," ",root.get_final_transform())
    mouse(Vector2(204,559),false,true)
    verify(host.selected==3,"hover help")
    mouse(Vector2(204,559))
    mouse(Vector2(204,559),false)
    verify(host.page=="help","click help")
    if host.page!="help":
        host.command("help")
    host.command("back")
    host.strip()
    await RenderingServer.frame_post_draw
    mouse(Vector2(146,252))
    mouse(Vector2(146,252),false)
    verify(host.photo.focus==0,"choose lane")
    mouse(Vector2(92,599))
    verify(host.dragging and host.photo.cursor<51.70,"begin scrub")
    mouse(Vector2(1300,599),true,true)
    mouse(Vector2(1300,599),false)
    verify(not host.dragging and host.photo.passed(0),"end scrub")
    var t=host.photo.cursor
    key(KEY_J)
    verify(host.photo.cursor<t,"alternate J")
    host.start(false)
    host.started=true
    key(KEY_R)
    verify(not host.started,"alternate R")
    host.started=true
    key(KEY_F)
    verify(host.rescue,"alternate F")
    host.motor.mix_drive(host.driver,0.0,0.0)
    verify(host.motor.rpm>0 and host.motor.loops.engine.pitch_scale>0,"idle")
    print("INPUT completed failures=",failed)
    if failed:
        host.motor.shutdown()
        quit(1)
    else:
        host.close_game()
