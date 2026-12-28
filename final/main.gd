extends Node2D
## Input and shell. Command names are shared between the keyboard and visible buttons.
const Course = preload("res://core/course.gd")
const Run = preload("res://core/drive.gd")
const Clock = preload("res://core/timing.gd")
const Vault = preload("res://core/record.gd")
const Replay = preload("res://core/replay.gd")
const Straight = preload("res://core/straight.gd")
const Brush = preload("res://art/brush.gd")
const Poster = preload("res://art/poster.gd")
const Stage = preload("res://art/stage.gd")
const Motor = preload("res://art/motor.gd")
const Interface = preload("res://ui/interface.gd")
const Booth = preload("res://ui/booth.gd")
const KEYS = {
    KEY_W: Run.GAS, KEY_UP: Run.GAS, KEY_S: Run.BRAKE, KEY_DOWN: Run.BRAKE,
    KEY_A: Run.LEFT, KEY_LEFT: Run.LEFT, KEY_D: Run.RIGHT, KEY_RIGHT: Run.RIGHT
}
const SHORTCUTS = [KEY_H,KEY_L,KEY_M,KEY_R,KEY_P,KEY_F,KEY_G,KEY_J,KEY_K,
    KEY_1,KEY_2,KEY_3,KEY_4]
const OPTIONS = ["practice","trial","strip","help"]

var page := "home"
var previous := "home"
var selected := 0
var ghost_on := true
var pill := ""
var pill_until := -1.0
var seconds := 0.0
var held := {}
var rescue := false
var dragging := false
var started := false
var best_written := false
var save_error := false
var driver
var photo
var ghost := {}
var best := {}
var courses := []
var vault := Vault.new()

var closing := false
var stage
var motor
var poster
var ui
var booth


func _ready() -> void:
    if DisplayServer.get_name()!="headless":
        get_tree().auto_accept_quit = false
    Brush.init_fonts()
    courses = [Course.new(true),Course.new(false)]
    best = vault.best(courses[1])
    if not best.is_empty():
        selected = 1
    poster = Poster.new()
    add_child(poster)
    stage = Stage.new()
    add_child(stage)
    stage.hide()
    motor = Motor.new()
    add_child(motor)
    ui = Interface.new()
    ui.app = self
    add_child(ui)
    booth = Booth.new()
    booth.app = self
    add_child(booth)
    booth.hide()
    change("home")
    if vault.recovered:
        note(words("已从备份恢复个人纪录","Recovered a verified backup"))


func words(cn: String, en: String) -> String:
    return cn if Brush.zh else en


func note(text: String, duration := 1.9) -> void:
    pill = text
    pill_until = seconds+duration


func change(to: String) -> void:
    previous = page
    page = to
    dragging = false
    held.clear()
    rescue = false
    pill_until = -1.0
    motor.stop_all()
    stage.visible = page in ["drive","pause","result","expired"]
    poster.visible = page in ["home","help"]
    booth.visible = page=="photo"
    ui.visible = not booth.visible
    ui.hot = ""
    ui.zones.clear()
    if page=="photo":
        booth.install(photo)
    else:
        ui.queue_redraw()


func start(practice: bool) -> void:
    selected = 0 if practice else 1
    driver = Run.new(courses[0 if practice else 1])
    ghost = {} if practice else best
    stage.mount(driver,ghost)
    started = false
    best_written = false
    save_error = false
    photo = null
    change("drive")
    motor.effect("ready")


func strip() -> void:
    selected = 2
    photo = Replay.new(Straight.duel(),true)
    change("photo")
    motor.effect("tap")


func finish() -> void:
    var attempts := [driver.tape()]
    if not ghost.is_empty():
        attempts.append(ghost)
    photo = Replay.new(attempts,false,driver.track.target(driver.track.gates.size()-1).x,driver.track.gates.back())
    if not driver.track.practice:
        best_written = vault.save_if_better(driver)
        save_error = vault.failed
        if best_written:
            best = driver.tape()
    stage.present(0,1.0,ghost_on)
    change("result")
    motor.effect("finish")


func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
        close_game()
        return
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
        held.clear()
        dragging = false
        if page == "drive" and started:
            change("pause")
        elif page == "photo":
            photo.playing = false


func close_game() -> void:
    if closing:
        return
    closing = true
    set_physics_process(false)
    set_process(false)
    set_process_input(false)
    motor.shutdown()
    # AudioServer retires playback handles on its mixing thread. Give it time
    # without blocking the main loop or depending on the current render speed.
    var until := Time.get_ticks_msec()+120
    while Time.get_ticks_msec()<until:
        await get_tree().process_frame
    get_tree().quit()


func _process(delta: float) -> void:
    seconds += delta
    if page == "drive":
        stage.present(delta,Engine.get_physics_interpolation_fraction(),ghost_on)
        if started:
            motor.mix_drive(driver,delta,seconds)
    if page == "photo":
        photo.advance(delta)
        booth.update_view()
    else:
        ui.queue_redraw()


func _physics_process(_delta: float) -> void:
    if page != "drive":
        return
    var mask := 0
    for k in held:
        mask |= KEYS[k]
    if not started:
        if not (mask & (Run.GAS|Run.BRAKE)):
            return
        started = true
    if rescue:
        mask |= Run.RESCUE
        rescue = false
        note(words("返回上道门，计时继续","Reset to last gate. Clock still running"),1.2)
    var old: int = driver.splits.size()
    var warned: bool = driver.missed
    driver.step(mask)
    if driver.complete():
        finish()
    elif driver.tick >= Run.LIMIT:
        change("expired")
    elif driver.splits.size() > old:
        motor.effect("gate")
    elif driver.missed and not warned:
        motor.effect("error")


func _input(event: InputEvent) -> void:
    if event is InputEventKey:
        if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
            if event.pressed:
                return
        var code: int = event.keycode
        # Keep recognized layout keys. Fall back to the physical key position
        # if the event carries a non-Latin character or no translated symbol.
        if not KEYS.has(code) and code not in SHORTCUTS:
            var physical: int = event.physical_keycode
            if KEYS.has(physical) or physical in SHORTCUTS:
                code = physical
        if not event.pressed:
            held.erase(code)
            return
        var echo: bool = event.echo
        if page == "drive" and KEYS.has(code):
            if not echo:
                held[code] = true
            return
        if echo and not (page == "photo" and code in [KEY_LEFT, KEY_RIGHT, KEY_J, KEY_K]):
            return
        var action := key_action(code)
        if not action.is_empty():
            command(action)
            get_viewport().set_input_as_handled()
    elif event is InputEventMouseMotion:
        if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
            dragging = false
        if dragging and page=="photo":
            booth.scrub(event.position.x)
        elif page=="home":
            ui.hot = ui.hit(event.position)
            var idx := OPTIONS.find(ui.hot)
            if idx >= 0:
                selected = idx
        elif page=="photo":
            booth.hot = booth.hit(event.position)
        else:
            ui.hot = ui.hit(event.position)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        dragging = false
        if not event.pressed:
            return
        var action: String = booth.hit(event.position) if page=="photo" else ui.hit(event.position)
        if action=="seek":
            dragging = true
            booth.scrub(event.position.x)
        elif not action.is_empty():
            command(action)


func key_action(code: int) -> String:
    var accept := code in [KEY_ENTER,KEY_KP_ENTER]
    if code == KEY_M:
        return "mute"
    if code == KEY_L:
        return "language"
    if code == KEY_ESCAPE:
        return "back"
    if page == "home":
        if accept or code == KEY_SPACE:
            return OPTIONS[selected]
        return {KEY_1:"practice",KEY_2:"trial",KEY_3:"strip",KEY_4:"help",
            KEY_H:"help",KEY_F1:"help",KEY_TAB:"strip",KEY_UP:"prev",KEY_DOWN:"next",
            KEY_W:"prev",KEY_S:"next"}.get(code,"")
    if page == "help":
        if accept or code in [KEY_H,KEY_SPACE,KEY_F1]:
            return "back"
        return {KEY_1:"practice",KEY_2:"trial",KEY_3:"strip"}.get(code,"")
    if page == "photo":
        if accept:
            return "back"
        return {KEY_1:"first",KEY_2:"second",KEY_LEFT:"earlier",KEY_RIGHT:"later",
            KEY_SPACE:"play",KEY_J:"fine_left",KEY_K:"fine_right",
            KEY_HOME:"begin",KEY_END:"end",KEY_TAB:"back",KEY_R:"retry"}.get(code,"")
    if code == KEY_R:
        return "retry"
    if page == "result":
        if accept:
            return "trial" if driver.track.practice else "retry"
        if code == KEY_SPACE:
            return "review"
    if page == "expired" and accept:
        return "retry"
    if page == "pause" and (accept or code in [KEY_SPACE,KEY_P]):
        return "resume"
    if page == "drive":
        return {KEY_F:"rescue",KEY_G:"ghost",KEY_SPACE:"pause",KEY_P:"pause"}.get(code,"")
    return ""


func command(action: String) -> void:
    match action:
        "next","prev":
            selected = posmod(selected + (1 if action=="next" else -1), OPTIONS.size())
            ui.hot = ""
            motor.effect("tap")
        "mute":
            motor.muted = not motor.muted
            motor.stop_all()
            motor.effect("tap")
            note(words("音效关闭","Sound off") if motor.muted else words("音效开启","Sound on"))
        "language":
            if Brush.han_available:
                Brush.zh = not Brush.zh
                pill_until = -1.0
            else:
                note("No Chinese system font detected")
        "practice","trial":
            start(action=="practice")
        "help":
            selected = 3
            change("help")
        "home":
            change("home")
        "strip":
            strip()
        "back":
            if page=="drive":
                change("pause")
            elif page=="photo" and not photo.strip:
                change("result")
            elif page!="home":
                change("home")
        "pause":
            change("pause")
        "resume":
            change("drive")
        "retry":
            if page=="photo" and photo.strip:
                photo.seek(photo.start)
                photo.toggle()
            elif driver != null:
                start(driver.track.practice)
        "review":
            change("photo")
        "rescue":
            if started:
                rescue = true
        "ghost":
            if not ghost.is_empty():
                ghost_on = not ghost_on
                note(words("幽灵已显示","Ghost visible") if ghost_on else words("幽灵已隐藏","Ghost hidden"))
            else:
                note(words("在计时赛跑完一圈，即可挑战个人纪录","Finish a time trial to create a ghost"))
        "first","second":
            photo.jump(0 if action=="first" else 1)
        "play":
            if photo.focus >= 0 and not photo.playing:
                photo.seek(photo.start)
            photo.toggle()
        "earlier","later":
            var offset := -1.0 if action=="earlier" else 1.0
            photo.seek(photo.cursor + offset * photo.coarse_step)
        "fine_left","fine_right":
            photo.seek(photo.cursor + (-1.0 if action=="fine_left" else 1.0)*photo.fine_step)
        "begin","end":
            photo.seek(photo.start if action=="begin" else photo.stop)
