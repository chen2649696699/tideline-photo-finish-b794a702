extends Node
## Local non-musical sound effects. Buffers are built once. Muting also stops
## active one-shots. No stream is started until a menu or driving input arrives.
const Run = preload("res://core/drive.gd")
const RATE = 24000
var muted := false
var offline := false
var loops := {}
var clips := {}
var sound: AudioStreamPlayer
const IDLE_RPM = 0.72
var rpm := IDLE_RPM
var last_impact := -1.0


func _ready() -> void:
    offline = DisplayServer.get_name()=="headless"
    if offline:
        return
    for label in ["engine","air","skid"]:
        var channel := AudioStreamPlayer.new()
        channel.stream = bake(label,0.5,true)
        channel.volume_db = -50.0
        add_child(channel)
        loops[label] = channel
    sound = AudioStreamPlayer.new()
    add_child(sound)
    for label in ["gate","impact","finish","tap","error","ready"]:
        clips[label] = bake(label,0.44 if label == "finish" else 0.19,false)


static func bake(label: String, duration: float, repeat: bool) -> AudioStreamWAV:
    var samples := PackedByteArray()
    var length := roundi(duration * RATE)
    samples.resize(length*2)
    var source := RandomNumberGenerator.new()
    source.seed = 532614
    var smooth := 0.0
    var last := 0.0
    for i in length:
        var t := float(i)/RATE
        var phase := t*TAU
        var u := float(i)/length
        var noise := source.randf_range(-1,1)
        smooth = 0.91*smooth + 0.09*noise
        var tone := 0.0
        match label:
            "engine":
                var f := phase*64.0 + 0.15*sin(phase*12.0)
                tone = 0.25*sin(f) + 0.26*sin(2*f+0.2) + 0.15*sin(3*f) + 0.06*sin(6*f)
                tone += 0.12*sin(phase*32) + 0.18*smooth + 0.032*(noise-last)
            "air":
                tone = smooth
            "skid":
                tone = 0.48*smooth + noise*0.17+sin(phase*620+sin(t*121)*1.8)*0.23
            "impact":
                tone = (smooth*1.4+noise*0.28+0.48*sin((125-42*u)*phase))*exp(-7*u)
            "gate":
                tone = sin((920+210*u)*phase)*exp(-5.4*u)*0.66
            "error":
                tone = tanh(2.4*sin(phase*(220-55*u)))*exp(-2*u)*0.5
            "tap":
                tone = (noise*0.3+0.62*sin(phase*480))*exp(-30*u)
            "ready":
                tone = 0.48*sin(phase*(420+160*u))*exp(-3*u)
            "finish":
                tone = (sin(phase*(480+275*u))+sin(phase*960)*0.24+smooth*0.25)*exp(-3*u)*0.67
        last = noise
        var env := minf(1.0,minf(i/72.0,(length-1-i)/96.0))
        if repeat and label == "engine":
            env = 1.0
        samples.encode_s16(i*2,roundi(clampf(tone*env,-0.97,0.97)*32767))
    var wave := AudioStreamWAV.new()
    wave.format = AudioStreamWAV.FORMAT_16_BITS
    wave.mix_rate = RATE
    wave.data = samples
    if repeat:
        wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
        wave.loop_end = length
    return wave


func stop_all() -> void:
    if offline:
        return
    for channel in loops.values():
        if channel.playing:
            channel.stop()
    sound.stop()
    rpm = IDLE_RPM


func effect(label: String) -> void:
    if muted or offline:
        return
    sound.stop()
    sound.stream = clips[label]
    sound.volume_db = -15.0 if label == "impact" else -19.0
    sound.play()


func mix_drive(driver,delta: float,at: float) -> void:
    if muted or offline:
        return
    var v := absf(float(driver.velocity)/Run.TOP)
    var gas: bool = not driver.moves.is_empty() and (driver.moves.back() & Run.GAS) != 0
    rpm = lerpf(rpm,IDLE_RPM+v*1.66+(0.13 if gas else 0.0),1-exp(-delta*9))
    loops.engine.pitch_scale = rpm
    var slip := 0.0
    if driver.surface & Run.IMPACT and at-last_impact>0.68:
        last_impact = at
        effect("impact")
    if driver.surface & (Run.SLIDE|Run.DIRT):
        slip = v*0.10
    var weights := {"engine": (0.064+v*0.07) if gas else 0.046, "air": v*v*0.13, "skid": slip}
    for label in loops:
        var channel: AudioStreamPlayer = loops[label]
        var amp := lerpf(db_to_linear(channel.volume_db),float(weights[label]),1-exp(-delta*13))
        if amp > 0.002:
            channel.volume_db = linear_to_db(amp)
            if not channel.playing:
                channel.play()
        else:
            channel.volume_db = -64
            channel.stop()

func shutdown() -> void:
    if offline:
        return
    muted = true
    stop_all()
    for channel in loops.values():
        channel.stream = null
    sound.stream = null
    loops.clear()
    clips.clear()
    offline = true


func _exit_tree() -> void:
    shutdown()
