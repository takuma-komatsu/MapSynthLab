extends Control

const CHANNELS := ["albedo", "normal", "roughness", "height"]
var catalog: Array
var i18n
var credits: Dictionary
var recipes := {}
var staged: Array[Image] = []
var maps: Array[Image] = []
var busy := false
var last_source := ""
var base_name := ""
var bridge
var callback
var desktop
var capturing := false

func _ready():
    catalog = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
    i18n = preload("res://Translations.gd").new(catalog)
    credits = JSON.parse_string(FileAccess.get_file_as_string("res://credits.json"))
    var platform := "web" if OS.has_feature("web") else "windows"
    credits.components = credits.components.filter(func(entry): return entry.get("platform", platform) == platform)
    for entry in credits.components:
        entry.links.merge(entry.get(platform + "_links", {}))
    var swatches: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://swatches.json"))
    for category in catalog:
        for group in category.groups:
            for item in group.items:
                item.source = FileAccess.get_file_as_string("res://recipes/" + item.id + ".lua")
                item.preview = swatches.get(item.id, "")
                recipes[item.id] = item
    if OS.has_feature("web"):
        bridge = JavaScriptBridge.get_interface("mapLab")
        callback = JavaScriptBridge.create_callback(_message)
        bridge.mount(callback, JSON.stringify(catalog), JSON.stringify(i18n.locales, "", false), JSON.stringify($Studio.MODELS),
            JSON.stringify(credits, "", false))
    else:
        desktop = preload("res://Desktop.gd").new()
        add_child(desktop)
        desktop.setup(self)
    print("LAB ready")

# Read only the requested document. The bridge accepts indices into the bundled list.
func notice(component: int, document: int) -> String:
    if component < 0 or component >= credits.components.size():
        return ""
    var files: Array = credits.components[component].documents.values()
    if document < 0 or document >= files.size():
        return ""
    var source: String = files[document]
    match source:
        "engine:license":
            return Engine.get_license_text()
        "engine:copyright":
            return _component_notices()
        "engine:licenses":
            var licenses := Engine.get_license_info()
            var names := licenses.keys()
            names.sort()
            var sections := PackedStringArray()
            for key in names:
                # The 4.7.2 catalog double-encodes the FreeType copyright sign.
                var body: String = licenses[key]
                if key == "FTL":
                    body = body.replace("Â©", "©")
                sections.append("— %s —\n\n%s" % [key, body])
            return "\n\n".join(sections)
    return FileAccess.get_file_as_string("res://licenses/" + source)

func _component_notices() -> String:
    var components := Engine.get_copyright_info()
    components.sort_custom(func(a, b): return a.name.naturalnocasecmp_to(b.name) < 0)
    var sections := PackedStringArray()
    for component in components:
        var lines := PackedStringArray(["— %s —" % component.name])
        for part in component.parts:
            lines.append("[" + part.license + "]")
            for holder in part.copyright:
                lines.append("© " + holder)
            for path in part.files:
                lines.append("    " + path)
            lines.append("")
        sections.append("\n".join(lines))
    # Godot 4.7.2 omits the COPYRIGHT.txt stanza without a Comment field.
    sections.append(FileAccess.get_file_as_string("res://licenses/Godot-pitch-shift.txt"))
    return "\n".join(sections)

func _message(args):
    var action := str(args[0])
    match action:
        "run": generate(str(args[1]), int(args[2]), int(args[3]))
        "shape": $Studio.set_shape(int(args[1]))
        "object_size": $Studio.set_object_size(float(args[1]))
        "proportion": $Studio.set_proportion(float(args[1]))
        "channel": $Studio.show_channel(int(args[1]))
        "light": $Studio.set_light(float(args[1]))
        "energy": $Studio.set_energy(float(args[1]))
        "color": $Studio.set_color(Color(str(args[1])))
        "parallax": $Studio.set_parallax(bool(args[1]))
        "parallax_height": $Studio.set_parallax_height(float(args[1]))
        "wireframe": $Studio.set_wireframe(bool(args[1]))
        "tiles": $Studio.set_tiles(int(args[1]))
        "spin": $Studio.spinning = bool(args[1])
        "reset": $Studio.reset()
        "export": export_map(int(args[1]))
        "notice": bridge.notice(notice(int(args[1]), int(args[2])))

func generate(source: String, seed: int, resolution: int):
    if busy:
        return
    busy = true
    staged.clear()
    progress("Checking recipe", 4)
    # Return control to the browser before the first synchronous core call.
    await get_tree().process_frame
    await get_tree().process_frame
    $Baker.Generate(source, seed, resolution)

func progress(label: String, percent: int):
    if label == "roughness":
        label = "Adjusting roughness"
    if bridge:
        bridge.progress(label, percent)
    else:
        desktop.progress(label)

func stage_map(index: int, resolution: int, rgba: PackedByteArray):
    if index == staged.size():
        staged.append(Image.create_from_data(resolution, resolution, false, Image.FORMAT_RGBA8, rgba))

func rejected(message: String):
    busy = false
    staged.clear()
    if bridge:
        var diagnostics := {}
        for id in i18n.locales:
            diagnostics[id] = i18n.diagnostic(id, message)
        bridge.rejected(message, JSON.stringify(diagnostics))
    else:
        desktop.rejected(message)

func finished(id: String, seed: int, resolution: int, compute: int, elapsed: int, source: String):
    if staged.size() != 4 or staged.has(null):
        rejected("Incomplete map set. Regenerate the material.")
        return
    maps = staged
    staged = []
    last_source = source
    base_name = "%s-%d-%d" % [id, seed, resolution]
    $Studio.present(maps)
    busy = false
    if bridge:
        for i in range(4):
            var thumb := maps[i].duplicate() as Image
            thumb.resize(288,288,Image.INTERPOLATE_BILINEAR)
            bridge.thumbnail(i, Marshalls.raw_to_base64(thumb.save_jpg_to_buffer(0.91)))
        bridge.finished(id, seed, resolution, compute, elapsed)
    else:
        desktop.finished(id, resolution, compute, elapsed)
        if "--capture-native" in OS.get_cmdline_user_args() and not capturing:
            capturing = true
            await RenderingServer.frame_post_draw
            await RenderingServer.frame_post_draw
            var check := "--check-studio" in OS.get_cmdline_user_args()
            var path := ProjectSettings.globalize_path("res://../artifacts/screens/native.png")
            if check:
                path = ProjectSettings.globalize_path("res://../artifacts/expansion/screens/native.png")
            if not OS.has_feature("editor"):
                path = OS.get_executable_path().get_base_dir().path_join("../screens/windows.png")
            var error := get_viewport().get_texture().get_image().save_png(path)
            if error == OK and check:
                if not await preload("res://StudioSmoke.gd").run(self, path.get_basename()):
                    error = FAILED
            if error == OK and "--check-large" in OS.get_cmdline_user_args():
                if not await preload("res://StudioSmoke.gd").large_maps(self, path.get_basename()):
                    error = FAILED
            get_tree().quit(error)

func export_map(index: int):
    if busy or maps.is_empty():
        return
    var data: PackedByteArray
    var filename := base_name
    var mime := "image/png"
    if index == -2:
        filename += ".lua"
        mime = "text/plain"
        data = last_source.to_utf8_buffer()
    elif index == -1:
        filename += ".zip"
        mime = "application/zip"
        var path := "user://mapsynth-%s.zip" % Time.get_ticks_usec()
        var error := _pack(path)
        if error == OK:
            data = FileAccess.get_file_as_bytes(path)
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
        if error != OK or data.is_empty():
            if bridge:
                bridge.exportError("Could not create archive. Download maps individually.")
            else:
                desktop.rejected("Could not create archive.")
            return
    elif index >= 0 and index < 4:
        filename += "-" + CHANNELS[index] + ".png"
        data = maps[index].save_png_to_buffer()
    else:
        return
    if bridge:
        JavaScriptBridge.download_buffer(data, filename, mime)
    else:
        desktop.save(data, filename)

func _pack(path: String) -> Error:
    var zip := ZIPPacker.new()
    var error := zip.open(path)
    if error != OK:
        return error
    for i in range(5):
        error = zip.start_file("recipe.lua" if i == 4 else CHANNELS[i] + ".png")
        if error == OK:
            error = zip.write_file(last_source.to_utf8_buffer() if i == 4 else maps[i].save_png_to_buffer())
        if error == OK:
            error = zip.close_file()
        if error != OK:
            zip.close()
            return error
    return zip.close()
