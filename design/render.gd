extends SceneTree
## Optional graphical acceptance pass. Give absolute paths after --:
## <laps.csv> <new-output-directory> <zh|en>. Only a fresh folder is used.
const Brush = preload("res://art/brush.gd")
const Entry = preload("res://main.tscn")
var game
var output: String
var held := 0
var laps := {}
var failures := 0
var snapshots := 0


func _initialize() -> void:
    start.call_deferred()


func check(valid: bool, label: String) -> void:
    if not valid:
        failures += 1
        print("VISUAL CHECK FAILED ",label)


func key(code: int, down: bool) -> void:
    var e := InputEventKey.new()
    e.keycode = code
    e.pressed = down
    root.push_input(e,true)


func tap(code: int) -> void:
    key(code,true)
    key(code,false)


func click(p: Vector2,down: bool) -> void:
    var e := InputEventMouseButton.new()
    e.button_index = MOUSE_BUTTON_LEFT
    e.pressed = down
    e.position = p
    root.push_input(e,true)


func move(p: Vector2) -> void:
    var e := InputEventMouseMotion.new()
    e.button_mask = MOUSE_BUTTON_MASK_LEFT
    e.position = p
    root.push_input(e,true)


func controls(mask: int) -> void:
    for i in 4:
        if (held^mask) & (1<<i):
            key([KEY_W,KEY_S,KEY_A,KEY_D][i],bool(mask&(1<<i)))
    if mask & 16:
        tap(KEY_F)
    held = mask & 15


func save_frame(tag: String) -> void:
    for i in 3:
        await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    check(image.save_png(output.path_join(tag+".png"))==OK,tag)
    snapshots+=1


func drive(route: String, marks: Dictionary) -> void:
    var steps: Array = laps[route]
    for tick in steps.size():
        controls(int(steps[tick]))
        game._physics_process(1.0/60.0)
        if game.page=="drive":
            game.stage.present(1.0/60.0,1.0,game.ghost_on)
        if marks.has(tick):
            await save_frame(marks[tick])
    controls(0)
    check(game.page=="result" and game.driver.complete(),route+" finished")


func read_controls(path: String) -> void:
    var input := FileAccess.open(path,FileAccess.READ)
    input.get_csv_line()
    while not input.eof_reached():
        var row := input.get_csv_line()
        if row.size()!=4:
            continue
        if not laps.has(row[0]):
            laps[row[0]] = []
        check(laps[row[0]].size()==int(row[1]),"input sequence")
        for k in int(row[2]):
            laps[row[0]].append(int(row[3]))
    input.close()


func start() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size()!=3 or DisplayServer.get_name()=="headless" or not FileAccess.file_exists(args[0]):
        print("Need a graphics window and: -- <laps.csv> <fresh folder> <zh|en>")
        quit(2)
        return
    output = args[1]
    if not output.is_absolute_path() or DirAccess.dir_exists_absolute(output) or DirAccess.make_dir_recursive_absolute(output)!=OK:
        print("Use an absolute path for a new folder.")
        quit(2)
        return
    read_controls(args[0])
    game = Entry.instantiate()
    var starter: bool = game.get("vault")==null
    if not starter:
        game.vault.path = output.path_join("capture.record")
    root.add_child(game)
    game.set_physics_process(false)
    if Brush.zh != (args[2]=="zh") and Brush.han_available:
        tap(KEY_L)
    if starter:
        await save_frame("workshop")
        tap(KEY_2)
        tap(KEY_TAB)
        await save_frame("map")
    else:
        await save_frame("cover")
        click(Vector2(204,559),true)
        click(Vector2(204,559),false)
        check(game.page=="help","mouse guide")
        await save_frame("help")
        tap(KEY_ESCAPE)
        tap(KEY_3)
        await save_frame("photo41")
        click(Vector2(146,252),true)
        click(Vector2(146,252),false)
        check(game.photo.focus==0,"first lane")
        await save_frame("photo40")
        click(Vector2(99,599),true)
        move(Vector2(1275,599))
        click(Vector2(1275,599),false)
        check(game.photo.focus==-1 and not game.dragging and game.photo.passed(0),"mouse drag")
        tap(KEY_ESCAPE)
        tap(KEY_1)
        await save_frame("grid")
        await drive("dock",{208:"missing"})
        await save_frame("training")
        tap(KEY_ENTER)
        await drive("base",{222:"bend",605:"point"})
        await save_frame("first")
        tap(KEY_R)
        await drive("chase",{212:"ghost",702:"coast"})
        await save_frame("best")
        tap(KEY_SPACE)
        await save_frame("finish")
        tap(KEY_2)
        await save_frame("finish2")
        tap(KEY_R)
        var edge: Array = laps["chase"].duplicate()
        edge[-1] = 0
        laps["close"] = edge
        await drive("close",{})
        tap(KEY_SPACE)
        check(game.photo.magnified and game.photo.winner==1,"narrow duel")
        check(game.booth.cars[0].position.x < game.booth.X-40,"visible separation")
        await save_frame("close")
        tap(KEY_ESCAPE)
        tap(KEY_ENTER)
        tap(KEY_ESCAPE)
        await save_frame("pause")
    print("RENDER ",root.size," ",args[2]," frames=",snapshots," failures=",failures)
    if failures or starter:
        quit(1 if failures else 0)
    else:
        game.close_game()
