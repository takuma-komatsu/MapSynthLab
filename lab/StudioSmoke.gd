extends RefCounted

# Feed the normal input pipeline of the capture process, including focus traversal.
static func _key(lab, key: Key, unicode := 0):
    for pressed in [true, false]:
        var event := InputEventKey.new()
        event.keycode = key
        event.unicode = unicode if pressed else 0
        event.pressed = pressed
        Input.parse_input_event(event)
        await lab.get_tree().process_frame

static func _click(lab, control: Control, point: Vector2, double_click := false, button := MOUSE_BUTTON_LEFT):
    var screen_point := control.get_screen_transform() * point
    var position: Vector2 = lab.get_viewport().get_screen_transform().affine_inverse() * screen_point
    for pressed in [true, false]:
        var event := InputEventMouseButton.new()
        event.position = position
        event.button_index = button
        event.pressed = pressed
        event.double_click = pressed and double_click
        Input.parse_input_event(event)
        await lab.get_tree().process_frame

static func _browse(lab, query: String, keys: Array) -> bool:
    var ui = lab.desktop
    var active = ui.selected
    var source = ui.code.text
    var map = lab.maps[0]
    for i in 6:
        if ui.examples.has_focus():
            break
        await _key(lab, KEY_TAB)
    if not ui.examples.has_focus():
        push_error("Tab did not reach the recipe button")
        return false
    await _key(lab, KEY_ENTER)
    if not ui.library.visible or not ui.search.has_focus():
        push_error("Enter did not open recipe search")
        return false
    for character in query:
        await _key(lab, KEY_NONE, character.unicode_at(0))
    await _key(lab, KEY_TAB)
    if ui.search.text != query or not ui.tree.has_focus() or not ui.library.get_ok_button().disabled:
        push_error("Search or Tab into tree failed ", ui.search.text)
        return false
    for key in keys:
        await _key(lab, key)
        if not ui.library.visible or lab.busy or lab.maps[0] != map or ui.selected != active or ui.code.text != source:
            push_error("Browsing committed a recipe on ", OS.get_keycode_string(key), " for ", query)
            return false
        var row = ui.tree.get_selected()
        if not row or ui.library.get_ok_button().disabled != (row.get_metadata(0) == null):
            push_error("Load button must be enabled only for a recipe")
            return false
    return true

static func _loaded(lab, id: String, source: String, base: String) -> bool:
    while lab.busy:
        await lab.get_tree().process_frame
    var ui = lab.desktop
    var expected := base + "-42-256"
    if ui.library.visible or ui.selected != id or lab.base_name != expected or ui.code.text != source or not lab.last_source.ends_with(source):
        push_error("Expected activation of ", id, ", got ", ui.selected, " ", lab.base_name)
        return false
    return true

static func _select(menu: OptionButton, index: int):
    menu.select(index)
    menu.item_selected.emit(index)

static func _capture(lab, path: String) -> bool:
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    return lab.get_viewport().get_texture().get_image().save_png(path + ".png") == OK

static func _height(studio) -> float:
    return studio.surface.get_shader_parameter("parallax_height")

static func _pixels(studio) -> PackedByteArray:
    var image: Image = studio.get_node("View").get_texture().get_image()
    image.convert(Image.FORMAT_RGBA8)
    return image.get_data()

static func _same_frame(a: PackedByteArray, b: PackedByteArray) -> bool:
    if a == b:
        return true
    # MSAA can round a few color channels differently between draws.
    var changed := 0
    for i in a.size():
        if a[i] != b[i]:
            if i % 4 == 3 or absi(a[i] - b[i]) > 1:
                return false
            changed += 1
    return changed < a.size() / 1000

static func _parallax(lab, path: String) -> bool:
    var ui = lab.desktop
    var studio = ui.studio
    var camera: Transform3D = studio.camera.global_transform
    var span: float = studio.camera.size
    var mesh: Mesh = studio.target.mesh
    var model: Transform3D = studio.target.transform
    var bump = studio.surface.get_shader_parameter("bump")
    if not bump or studio.wireframe or _height(studio) != 1.0 or not await _capture(lab, path):
        return false
    var standard := _pixels(studio)
    ui.parallax_height.value = 0
    if _height(studio) != 0.0 or not studio.surface.get_shader_parameter("parallax") or not await _capture(lab, path + "-zero"):
        return false
    var zero := _pixels(studio)
    ui.parallax_height.value = 200
    if _height(studio) != 2.0 or not await _capture(lab, path + "-high"):
        return false
    var high := _pixels(studio)
    if high == zero or standard == high or standard == zero:
        push_error("No visible height change")
        return false
    for i in range(3, zero.size(), 4):
        if high[i] != zero[i] or standard[i] != zero[i]:
            push_error("Parallax changed silhouette coverage")
            return false
    ui.parallax.button_pressed = false
    if studio.surface.get_shader_parameter("parallax") or _height(studio) != 2.0 or not await _capture(lab, path + "-off"):
        return false
    if not _same_frame(_pixels(studio), zero):
        return false
    if studio.shape == studio.Shape.WALL:
        # Prove normal mapping still contributes when parallax is off.
        var neutral := Image.create(2, 2, false, Image.FORMAT_RGBA8)
        neutral.fill(Color(0.5, 0.5, 1.0))
        studio.surface.set_shader_parameter("bump", ImageTexture.create_from_image(neutral))
        if not await _capture(lab, path + "-neutral-normal") or _pixels(studio) == zero:
            return false
        studio.surface.set_shader_parameter("bump", bump)
        print("LAB PASS normal map active with parallax off")
    ui.parallax.button_pressed = true
    if not studio.surface.get_shader_parameter("parallax") or _height(studio) != 2.0 or not await _capture(lab, path + "-restored"):
        return false
    if not _same_frame(_pixels(studio), high) or studio.target.mesh != mesh:
        return false
    ui.wireframe.button_pressed = true
    if not await _capture(lab, path + "-wire") or _pixels(studio) == high:
        return false
    ui.wireframe.button_pressed = false
    if studio.target.mesh != mesh:
        return false
    ui.reset_height.pressed.emit()
    return _height(studio) == 1.0 and studio.surface.get_shader_parameter("bump") == bump \
        and studio.target.transform == model and studio.camera.global_transform == camera \
        and studio.camera.size == span and studio.surface.get_shader_parameter("repeat_uv") == 2.0

static func _models(lab, path: String) -> bool:
    var ui = lab.desktop
    var studio = ui.studio
    var maps: Array = lab.maps.duplicate()
    var source: String = ui.code.text
    var exported: String = lab.last_source
    var pngs := maps.map(func(image): return image.save_png_to_buffer())
    var labels := ["sphere", "cube", "cylinder", "wall", "rock", "trunk", "flat", "hills"]
    var meshes := []
    for i in labels.size():
        _select(ui.models, i)
        var mesh: Mesh = studio.target.mesh
        if not mesh or mesh in meshes or studio.shape != i or studio.channel != -1:
            push_error("Expected distinct preview mesh ", labels[i])
            return false
        meshes.append(mesh)
        if not await _parallax(lab, path + "-" + labels[i]):
            push_error("Parallax or preview state on ", labels[i])
            return false
        print("LAB PASS ", labels[i], " 100/0/200%, identical alpha, off/restore within 1 RGB level, wire on/off, reset")
    if meshes[3].get_aabb().size.z >= 0.2 or meshes[6].get_aabb().size.y > 0.001 or meshes[7].get_aabb().size.y < 0.4:
        push_error("Expected upright wall, horizontal plane and distinct rolling terrain")
        return false
    # Choose a shape through the real popup as well as exercising each signal.
    _select(ui.models, 1)
    ui.models.grab_focus()
    await _key(lab, KEY_ENTER)
    if not ui.models.get_popup().visible:
        push_error("Open model menu")
        return false
    await _key(lab, KEY_DOWN)
    await _key(lab, KEY_ENTER)
    if studio.shape != 2 or ui.models.selected != 2:
        push_error("Keyboard model selection ", studio.shape)
        return false
    var camera: Transform3D = studio.camera.global_transform
    var span: float = studio.camera.size
    ui.parallax.grab_focus()
    await _key(lab, KEY_SPACE)
    await _key(lab, KEY_TAB)
    await _key(lab, KEY_RIGHT)
    if not ui.parallax_height.has_focus() or studio.surface.get_shader_parameter("parallax") \
            or not is_equal_approx(_height(studio), 1.05):
        push_error("Native keyboard height adjustment while off")
        return false
    ui.parallax.button_pressed = true
    await _click(lab, ui.object_size, ui.object_size.size * Vector2(0.10, 0.5))
    ui.proportion.value = 125
    var scale: Vector3 = studio.target.scale
    if scale.x <= 1 or not scale.is_equal_approx(Vector3.ONE * ui.object_size.value) \
            or not is_equal_approx(studio.target.mesh.get_aabb().size.y, 1.80 * 1.25) \
            or studio.camera.global_transform != camera or studio.camera.size != span or studio.repeat_count != 2:
        push_error("Physical preview size changed the view or tiles ", scale)
        return false
    _select(ui.tiles, 2)
    await _click(lab, studio, studio.size / 2, false, MOUSE_BUTTON_WHEEL_UP)
    if studio.camera.size >= span or studio.repeat_count != 3 or not studio.target.scale.is_equal_approx(scale) \
            or not is_equal_approx(_height(studio), 1.05):
        push_error("Expected independent zoom, size and tiling")
        return false
    var zoomed: float = studio.camera.size
    await _click(lab, ui.parallax_height, ui.parallax_height.size * Vector2(0.75, 0.5))
    var chosen := _height(studio)
    if chosen <= 1.05 or studio.camera.size != zoomed or studio.camera.global_transform != camera \
            or not studio.target.scale.is_equal_approx(scale) or studio.repeat_count != 3:
        push_error("Parallax height changed zoom, camera, model scale or repeats")
        return false
    if not await _capture(lab, path + "-sizing"):
        return false
    studio.reset()
    if not studio.target.scale.is_equal_approx(scale) or studio.repeat_count != 3 or studio.camera.size != span:
        return false
    _select(ui.maps, 1)
    if ui.object_size.editable or ui.parallax_height.editable or not ui.reset_height.disabled or not ui.wireframe.disabled or studio.channel != 0:
        return false
    _select(ui.models, 3)
    if not ui.object_size.editable or ui.maps.selected or ui.proportion.value != 100:
        return false
    _select(ui.models, 2)
    if ui.proportion.value != 125:
        return false
    # Returning from a map re-enables controls and queues a container layout.
    await RenderingServer.frame_post_draw
    await _click(lab, ui.reset_size, ui.reset_size.size / 2)
    if not studio.target.scale.is_equal_approx(Vector3.ONE) or ui.proportion.value != 100 \
            or studio.repeat_count != 3 or not is_equal_approx(_height(studio), chosen):
        push_error("Native size reset ", studio.target.scale, " ", ui.proportion.value, " ", studio.repeat_count,
            " ", _height(studio), " expected ", chosen)
        return false
    ui.parallax_height.grab_focus()
    await _key(lab, KEY_TAB)
    await _key(lab, KEY_ENTER)
    if not ui.reset_height.has_focus() or _height(studio) != 1.0 or studio.repeat_count != 3:
        push_error("Native reset parallax height")
        return false
    _select(ui.tiles, 1)
    _select(ui.models, studio.Shape.HILLS)
    ui.object_size.value = 10
    if studio.target.scale != Vector3.ONE * 10 or studio.zoom != 1.0 or ui.dimension.is_visible_in_tree():
        return false
    for limit in [studio.MIN_ZOOM, studio.MAX_ZOOM]:
        studio.zoom = limit
        studio._layout()
        if not await _capture(lab, path + ("-far" if limit < 1.0 else "-close")):
            return false
        if studio.get_node("View").get_texture().get_image().get_used_rect().size == Vector2i.ZERO:
            push_error("Empty ground at zoom ", limit)
            return false
    studio.reset()
    ui.object_size.value = 1
    print("LAB PASS 10.0 rolling ground at both zoom limits")
    _select(ui.models, 0)
    ui.examples.grab_focus()
    if lab.busy or lab.maps != maps or ui.code.text != source or lab.last_source != exported:
        push_error("Changing preview changed the material")
        return false
    for i in pngs.size():
        if pngs[i] != lab.maps[i].save_png_to_buffer():
            push_error("Preview controls changed PNG ", i)
            return false
    print("LAB PASS keyboard height while off, slider, reset, four exact PNGs, saved Lua and pending draft")
    print("LAB PASS eight meshes, parallax, independent physical scale, proportions, zoom, tiling, resets and retained maps")
    return true

static func _credits(lab, path: String, id: String) -> bool:
    var ui = lab.desktop
    var dialog = ui.credits
    var footer = ui.credits_button.get_parent()
    if footer.get_child(0).uri != "https://github.com/takuma-komatsu/MapSynthLab" or footer.get_child(1).uri != "https://godotengine.org/":
        return false
    ui.credits_button.grab_focus()
    await _key(lab, KEY_ENTER)
    if not dialog.visible or dialog.title != ui._t("Credits") or not dialog.buttons[0].has_focus():
        push_error("Credits did not open or focus the first item")
        return false
    if not await _capture(lab, path + "-credits-" + id):
        return false
    if id == "en":
        var count := 0
        for i in dialog.entries.size():
            var entry: Dictionary = dialog.entries[i]
            if entry.get("platform", "windows") != "windows":
                return false
            for j in entry.documents.size():
                if entry.documents.values()[j].begins_with("engine:"):
                    continue
                var text: String = lab.notice(i, j)
                if text.length() < 600 or text != FileAccess.get_file_as_string("res://licenses/" + entry.documents.values()[j]):
                    push_error("Missing notice ", entry.name)
                    return false
                count += 1
        print("LAB PASS native bundled notices ", count)
    await _key(lab, KEY_TAB)
    await _key(lab, KEY_ENTER)
    if not dialog.detail.visible or dialog.heading.text != "MapSynth-CSharp" or not dialog.notice.text.contains("Mozilla Public License"):
        push_error("MPL detail or keyboard selection")
        return false
    if dialog.links.get_child(0).uri != "https://github.com/takuma-komatsu/MapSynth-CSharp/tree/964011755772766949d45f6d1521e8de83a3e803":
        return false
    if not await _capture(lab, path + "-license-" + id):
        return false
    if dialog.position.y + dialog.size.y > lab.get_window().size.y:
        push_error("Offscreen credits ", dialog.position, dialog.size)
        return false
    dialog.notice.grab_focus()
    await _key(lab, KEY_PAGEDOWN)
    if dialog.notice.get_v_scroll_bar().value <= 0:
        push_error("Keyboard scroll in notice")
        return false
    _select(dialog.documents, 1)
    if not dialog.notice.text.contains("xirtus/Mapsynth") or dialog.notice.get_v_scroll_bar().value != 0:
        return false
    dialog.back.grab_focus()
    await _key(lab, KEY_ENTER)
    if not dialog.buttons[1].has_focus():
        return false
    await _key(lab, KEY_TAB)
    await _key(lab, KEY_ENTER)
    if dialog.documents.item_count != 3 or dialog.notice.text != Engine.get_license_text():
        return false
    if dialog.documents.get_item_text(1) != ui._t("Component copyrights") or dialog.documents.get_item_text(2) != ui._t("Third-party licenses"):
        return false
    if not await _capture(lab, path + "-godot-" + id):
        return false
    _select(dialog.documents, 1)
    var copyrights: String = dialog.notice.text
    if not copyrights.contains("Stephan M. Bernsee") or not copyrights.contains("libpng"):
        return false
    for component in Engine.get_copyright_info():
        if not copyrights.contains(component.name):
            return false
        for part in component.parts:
            for value in Array(part.files) + Array(part.copyright) + [part.license]:
                if not copyrights.contains(value):
                    return false
    if not await _capture(lab, path + "-components-" + id):
        return false
    _select(dialog.documents, 2)
    var licenses := Engine.get_license_info()
    for key in licenses:
        if not dialog.notice.text.contains(key) or not dialog.notice.text.contains(licenses[key].replace("Â©", "©")):
            return false
    if not dialog.notice.text.contains("The Wide Open License") or not await _capture(lab, path + "-licenses-" + id):
        return false
    print("LAB PASS engine ", id, " MIT=", Engine.get_license_text().sha256_text(), " copyrights=", copyrights.sha256_text(), " licenses=", dialog.notice.text.sha256_text())
    dialog.notice.grab_focus()
    await _key(lab, KEY_END)
    if dialog.notice.get_v_scroll_bar().value < 1000 or not await _capture(lab, path + "-notices-" + id):
        return false
    await _key(lab, KEY_ESCAPE)
    await lab.get_tree().process_frame
    if dialog.visible or not ui.credits_button.has_focus():
        push_error("Credits did not return focus")
        return false
    print("LAB PASS credits ", id, " links, keyboard, scroll, MPL, NOTICE, Godot copyright and Escape")
    return true

static func _languages(lab, path: String) -> bool:
    var ui = lab.desktop
    var source = ui.code.text
    var original = lab.maps[0]
    var baked = lab.last_source
    var window := lab.get_window() as Window
    var size := window.size
    var caret = ui.code.get_caret_column()
    var locales: Dictionary = lab.i18n.locales
    if ui.language.item_count != locales.size() or lab.i18n.resolve(" JA ") != "ja" or lab.i18n.resolve("unknown") != "en":
        return false
    ui.language_file = path + "-language.txt"
    window.size = window.min_size
    ui.language.grab_focus()
    await _key(lab, KEY_ENTER)
    if not ui.language.get_popup().visible:
        return false
    await _key(lab, KEY_DOWN)
    await _key(lab, KEY_ENTER)
    if ui.lang != locales.keys()[1] or ui._read_language() != ui.lang:
        push_error("Native keyboard language selection ", ui.lang)
        return false
    for index in locales.size():
        var id: String = locales.keys()[index]
        _select(ui.language, index)
        if ui._read_language() != id or ui.lang != id or ui.language.text != locales[id].name or ui.language.accessibility_name != ui._t("Language"):
            return false
        if not ui.article.get_parsed_text().contains(locales[id].guide[2][1]) or not ui.status.text.contains("CPU"):
            return false
        if not await _capture(lab, path + "-locale-" + id) or ui.size.y > window.size.y or ui.size.x > window.size.x / 2:
            push_error("Compact layout ", id, " ", ui.size)
            return false
        if not await _credits(lab, path, id):
            push_error("Credits ", id)
            return false
        for query in [" CELADON ", "青磁", "开片", "開片"]:
            ui._filter(query)
            var item = ui.tree.get_root().get_first_child().get_first_child().get_first_child()
            if item.get_metadata(0) != "celadon" or item.get_text(0) != lab.recipes.celadon.names[id]:
                return false
        if ui.code.text != source or ui.code.get_caret_column() != caret or lab.maps[0] != original or lab.last_source != baked or lab.busy:
            return false
        var font: Font = ui.code.get_theme_font("font")
        if font.get_font_name() != "JetBrains Mono" or font.get_string_size("iiii").x != font.get_string_size("WWWW").x:
            push_error("Expected monospaced JetBrains Mono in CodeEdit")
            return false
        for character in "下書き注释註解":
            if not font.has_char(character.unicode_at(0)):
                push_error("Missing editor fallback glyph ", id, " ", character)
                return false
        print("LAB PASS CodeEdit ", id, " ", font.get_font_name(), " and CJK fallback")
        var glyphs := {}
        var content := JSON.stringify(locales[id]) + FileAccess.get_file_as_string("res://i18n/%s.json" % id)
        for character in content:
            var point := character.unicode_at(0)
            if point > 127 and not glyphs.has(point):
                if not ui.theme.default_font.has_char(point):
                    push_error("Missing glyph ", id, " ", character)
                    return false
                glyphs[point] = true
        print("LAB PASS compact ", id, " picker, persistence, guide, search, status, retained draft and bake, glyphs ", glyphs.size())
    ui.rejected("years must be an integer from 1 to 80.")
    for index in locales.size():
        _select(ui.language, index)
        if not ui.status.text.contains("years") or not ui.status.text.contains("80"):
            return false
    ui.language_file = ""
    ui.message = ""
    ui.status.modulate = ui.MINT
    window.size = size
    _select(ui.language, locales.keys().find("ja"))
    ui.examples.grab_focus()
    return true

# Opt in with --capture-native --check-large. Keep large jobs out of the startup smoke.
static func large_maps(lab, path: String) -> bool:
    var ui = lab.desktop
    var studio = ui.studio
    ui.language_file = path + "-large-language.txt"
    # Exercise the export menu and save handler without opening an OS file chooser.
    ui.save_dialog.use_native_dialog = false
    if ui.sizes.item_count != 4 or ui.sizes.get_item_text(3) != "2048 px":
        return false
    var files := ["material.zip", "recipe.lua", "albedo.png", "normal.png", "roughness.png", "height.png"]
    for id in ["cracked_clay", "bark"]:
        var key: String = id + "-2048"
        var source: String = lab.recipes[id].source
        var folder := path + "-large/" + key
        if DirAccess.make_dir_recursive_absolute(folder) != OK:
            return false
        for replay in 2:
            var base := folder + ("/replay-" if replay else "/")
            _select(ui.sizes, 0 if replay else 3)
            ui.seed_input.text = "79" if replay else "42"
            if replay:
                ui.code.text = FileAccess.get_file_as_string(folder + "/recipe.lua")
                ui.run.grab_focus()
                await _key(lab, KEY_ENTER)
            else:
                ui._load(id)
            if not lab.busy or not ui.output.disabled:
                return false
            while lab.busy:
                await lab.get_tree().process_frame
            if ui.output.disabled or ui.message or lab.last_source != "local seed, size = 42, 2048\n" + source:
                return false
            for i in 4:
                if lab.maps[i].get_size() != Vector2i(2048, 2048) or studio.textures[i].get_width() != 2048:
                    return false
            if not replay:
                _select(ui.maps, 0)
                if not await _capture(lab, path + "-" + key + "-on"):
                    return false
                var on := _pixels(studio)
                ui.parallax.button_pressed = false
                if not await _capture(lab, path + "-" + key + "-off") or on == _pixels(studio):
                    return false
                ui.parallax.button_pressed = true
                if not await _capture(lab, path + "-" + key + "-restored") or not _same_frame(on, _pixels(studio)):
                    return false
                _select(ui.maps, 2 if id == "cracked_clay" else 4)
            if studio.tile.texture != studio.textures[ui.maps.selected - 1] or not await _capture(lab, base + "channel"):
                return false
            for i in (1 if replay else files.size()):
                var started := Time.get_ticks_msec()
                ui.output.get_popup().index_pressed.emit(i)
                if not ui.save_dialog.visible or ui.file_bytes.is_empty():
                    return false
                ui.save_dialog.hide()
                ui.save_dialog.file_selected.emit(base + files[i])
                if not ui.file_bytes.is_empty() or not FileAccess.file_exists(base + files[i]):
                    return false
                print("LAB saved ", key, " replay=", replay, " ", files[i], " ms=", Time.get_ticks_msec() - started)
            var zip := ZIPReader.new()
            if zip.open(base + "material.zip") != OK or zip.get_files().size() != 5:
                return false
            for name in files.slice(1):
                if zip.read_file(name) != FileAccess.get_file_as_bytes(folder + "/" + name):
                    push_error("Export mismatch ", key, " replay=", replay, " ", name)
                    return false
            zip.close()
            print("LAB PASS large ", key, " replay=", replay, " full-size PNGs and Lua match ZIP")
    var previous = lab.maps[0]
    ui.code.text = "return mapsynth.bark():bake(3072)"
    ui.run.pressed.emit()
    while lab.busy:
        await lab.get_tree().process_frame
    for i in lab.i18n.locales.size():
        _select(ui.language, i)
        if not ui.status.text.contains("2048") or not ui.article.get_parsed_text().contains("2048"):
            return false
        if lab.maps[0] != previous or ui.output.disabled or ui.run.disabled:
            return false
        print("LAB PASS ", ui.lang, " ", ui.status.text)
        if not await _capture(lab, path + "-size-error-" + ui.lang):
            return false
    _select(ui.sizes, 0)
    ui._load("rock_face")
    while lab.busy:
        await lab.get_tree().process_frame
    if lab.maps[0].get_width() != 256 or studio.tile.texture.get_width() != 256 or not await _capture(lab, path + "-recovery"):
        return false
    print("LAB PASS large map recovery")
    return true

# Called only by the automated capture. Don't change the user's language file.
static func run(lab, path: String) -> bool:
    var ui = lab.desktop
    if ui.sizes.selected != 1 or ui.sizes.item_count != 4:
        return false
    var studio = ui.studio
    var original = lab.maps[0]
    ui.code.text += "\n-- 下書き"
    var draft = ui.code.text
    # Enter on a category folds or unfolds it. Escape cancels even on a leaf.
    if not await _browse(lab, "", [KEY_DOWN, KEY_ENTER, KEY_DOWN, KEY_ENTER, KEY_DOWN, KEY_DOWN]):
        return false
    if ui.icons.size() != 100 or ui.icons.size() != lab.recipes.size() or ui.tree.get_root().get_child_count() != lab.catalog.size():
        push_error("Native tree size")
        return false
    if ui.tree.get_selected().get_metadata(0) != "bark":
        push_error("Expected bark after crossing categories")
        return false
    await RenderingServer.frame_post_draw
    if lab.get_viewport().get_texture().get_image().save_png(path + "-branches.png") != OK:
        return false
    await _key(lab, KEY_ESCAPE)
    if ui.library.visible or lab.busy or lab.maps[0] != original or ui.code.text != draft or ui.selected != "rock_face":
        push_error("Cancel changed the active recipe")
        return false
    print("LAB PASS Enter folds and expands categories, Escape keeps the draft and original bake")
    if not await _models(lab, path):
        return false
    if not await _languages(lab, path):
        push_error("Native language picker")
        return false
    if ui.code.text != draft or ui.models.get_item_text(4) != "岩" or not ui.article.get_parsed_text().contains("ベース素材"):
        push_error("Native translations or editor contents")
        return false
    ui.parallax.button_pressed = false
    ui.parallax_height.value = 65
    ui.angle.value = 19
    ui.energy.value = 3.35
    ui.tint.color = Color("729aff")
    ui.tint.color_changed.emit(ui.tint.color)
    _select(ui.models, 7)
    if ui.models.text != "地面（起伏あり）" or ui.dimension.is_visible_in_tree() or studio.surface.get_shader_parameter("parallax") \
            or ui.wireframe.text != "ワイヤーフレーム" or ui.parallax.text != "パララックス" \
            or ui.parallax_height.accessibility_name != "パララックスの高さ" or ui.reset_height.tooltip_text != "パララックスの高さを戻す":
        push_error("Japanese terrain controls or parallax")
        return false
    if not is_equal_approx(studio.key.light_energy, 3.35) or not studio.key.light_color.is_equal_approx(ui.tint.color):
        push_error("Native key light ", studio.key.light_energy, studio.key.light_color)
        return false
    if not is_equal_approx(studio.key.rotation_degrees.y, 19.0) or lab.maps[0] != original or lab.busy:
        push_error("Native light angle or unchanged maps ", studio.key.rotation_degrees)
        return false
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    if lab.get_viewport().get_texture().get_image().save_png(path + "-ja.png") != OK:
        return false
    ui._reset_light()
    ui.parallax.button_pressed = true
    _select(ui.models, 0)
    if not studio.surface.get_shader_parameter("parallax") or not studio.key.light_color.is_equal_approx(studio.KEY_COLOR) \
            or not is_equal_approx(_height(studio), 0.65):
        push_error("Native reset")
        return false
    ui.sizes.select(0)
    # Multiple results. Browse past bark, collapse Broadleaf and move to Conifers.
    if not await _browse(lab, "樹皮", [KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_DOWN,
            KEY_UP, KEY_UP, KEY_LEFT, KEY_DOWN, KEY_DOWN]):
        return false
    if ui.tree.get_selected().get_metadata(0) != "cedar":
        push_error("Expected cedar after navigating search results")
        return false
    await RenderingServer.frame_post_draw
    if lab.get_viewport().get_texture().get_image().save_png(path + "-picker.png") != OK:
        return false
    await _key(lab, KEY_ENTER)
    if not await _loaded(lab, "cedar", lab.recipes.cedar.source, "bark"):
        return false
    _select(ui.models, 5)
    if not await _capture(lab, path + "-cedar"):
        return false
    var original_size: Vector2i = lab.get_window().size
    lab.get_window().size = lab.get_window().min_size
    if not await _capture(lab, path + "-compact"):
        return false
    lab.get_window().size = original_size
    var zip := ZIPReader.new()
    if lab._pack(path + ".zip") != OK or zip.open(path + ".zip") != OK:
        return false
    for i in lab.CHANNELS.size():
        if zip.read_file(lab.CHANNELS[i] + ".png") != lab.maps[i].save_png_to_buffer():
            push_error("Native archive map mismatch")
            return false
    if zip.read_file("recipe.lua").get_string_from_utf8() != lab.last_source:
        return false
    zip.close()
    print("LAB PASS native ZIP with four retained PNGs and recipe")
    print("LAB PASS Tab, search, arrows and group folding without bake, Enter loaded cedar")
    # Cross top-level branches, expand Stone, then explicitly load the edited rock.
    if not await _browse(lab, "", [KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_DOWN]):
        return false
    if ui.tree.get_selected().get_metadata(0) != "rock_face":
        push_error("Native catalog navigation")
        return false
    var load_button = ui.library.get_ok_button()
    await _click(lab, load_button, load_button.size / 2)
    if not await _loaded(lab, "rock_face", draft, "rock_face"):
        return false
    print("LAB PASS category navigation, explicit button activation and draft restoration")
    if not await _browse(lab, "赤杉", []):
        return false
    var leaf = ui.tree.get_root().get_first_child().get_first_child().get_first_child()
    var point = ui.tree.get_item_area_rect(leaf).get_center()
    var rock = lab.maps[0]
    await _click(lab, ui.tree, point)
    if not ui.library.visible or ui.tree.get_selected().get_metadata(0) != "cedar" or lab.busy or lab.maps[0] != rock:
        push_error("Single click must only select cedar")
        return false
    await _click(lab, ui.tree, point, true)
    if not await _loaded(lab, "cedar", lab.recipes.cedar.source, "bark"):
        return false
    print("LAB PASS single click selects, double-click loads cedar")
    ui.examples.grab_focus()
    if not await _browse(lab, "青磁", [KEY_DOWN, KEY_DOWN, KEY_DOWN]):
        return false
    if ui.tree.get_selected().get_metadata(0) != "celadon":
        push_error("Expected celadon in the added recipes")
        return false
    await _key(lab, KEY_ENTER)
    if not await _loaded(lab, "celadon", lab.recipes.celadon.source, "sand"):
        return false
    _select(ui.models, 0)
    if not is_equal_approx(_height(studio), 0.65) or not await _capture(lab, path + "-celadon"):
        return false
    print("LAB PASS 100 thumbnails, Japanese celadon search and bake with retained 65% height")
    print("LAB PASS native studio, Japanese, tree, drafts, lights and parallax")
    return true
