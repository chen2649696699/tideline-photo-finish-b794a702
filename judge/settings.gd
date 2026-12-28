extends SceneTree
## Read effective settings after import. Godot supplies defaults, resolves
## feature overrides, and indexes uid:// scenes in the staged project.
func _initialize() -> void:
    var scene: String = str(ProjectSettings.get_setting("application/run/main_scene",""))
    if scene.begins_with("uid://"):
        var ident := ResourceUID.text_to_id(scene)
        scene = ResourceUID.get_id_path(ident) if ResourceUID.has_id(ident) else ""
    print("PROJECT ",JSON.stringify({"scene":scene,"physics":Engine.physics_ticks_per_second}))
    quit()
