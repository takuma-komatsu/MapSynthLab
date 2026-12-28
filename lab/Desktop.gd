extends PanelContainer

const MINT := Color("b7ed97")
const TEXT := Color("dde1e6")
const MUTED := Color("a2abb6")
var lab
var studio
var code := CodeEdit.new()
var status := Label.new()
var seed_input := LineEdit.new()
var sizes := OptionButton.new()
var run := Button.new()
var output := MenuButton.new()
var models := OptionButton.new()
var maps := OptionButton.new()
var examples := Button.new()
var save_dialog := FileDialog.new()
var file_bytes: PackedByteArray
var column := VBoxContainer.new()

var language_file := "user://language.txt"
const FILES := ["All maps + recipe", "Recipe", "Albedo", "Normal", "Roughness", "Height"]
const MODELS = preload("res://PreviewMesh.gd").MODELS
const CHANNELS := ["3D preview", "Albedo", "Normal", "Roughness", "Height"]
const RESOLUTIONS := [256, 512, 1024, 2048]
var lang := "en"
var labels := {}
var tips := {}
var selected := "rock_face"
var drafts := {}
var language := OptionButton.new()
var mono := FontVariation.new()
var restore := Button.new()
var library := ConfirmationDialog.new()
var search := LineEdit.new()
var tree := Tree.new()
var icons := {}
var guide := AcceptDialog.new()
var credits_button := Button.new()
var credits := preload("res://Credits.gd").new()
var article := RichTextLabel.new()
var angle := HSlider.new()
var energy := HSlider.new()
var power := Label.new()
var tint := ColorPickerButton.new()
var parallax := CheckButton.new()
var wireframe := CheckButton.new()
var parallax_height := HSlider.new()
var reset_height := Button.new()
var object_size := HSlider.new()
var proportion := HSlider.new()
var dimension: Label
var reset_size := Button.new()
var tiles := OptionButton.new()
var message := ""
var summary := ""
var timings := []

func _t(text: String) -> String:
    return lab.i18n.text(lang, text)

func _name(node, text: String):
    labels[node] = text
    return node

func _read_language() -> String:
    if language_file and FileAccess.file_exists(language_file):
        var file := FileAccess.open(language_file, FileAccess.READ)
        if file:
            return lab.i18n.resolve(file.get_as_text())
    return "en"

func _select_language(index: int):
    lang = language.get_item_metadata(index)
    if language_file:
        var file := FileAccess.open(language_file, FileAccess.WRITE)
        if file:
            file.store_string(lang)
            file.close()
    _translate()

func _fonts():
    var fonts: Array[Font] = []
    var names := [lab.i18n.locales[lang].font]
    for locale in lab.i18n.locales.values():
        if locale.font not in names:
            names.append(locale.font)
    for family in names:
        var font := SystemFont.new()
        font.font_names = PackedStringArray([family])
        fonts.append(font)
    var primary := fonts.pop_front() as Font
    primary.fallbacks = fonts
    theme.default_font = primary
    mono.fallbacks = [primary]

func _translate():
    TranslationServer.set_locale(lang.replace("-", "_"))
    _fonts()
    language.select(lab.i18n.locales.keys().find(lang))
    _layout.call_deferred()
    for node in labels:
        node.text = _t(labels[node])
    for node in tips:
        node.tooltip_text = _t(tips[node])
        node.accessibility_name = node.text if labels.has(node) else node.tooltip_text
    for i in MODELS.size():
        models.set_item_text(i, _t(MODELS[i][0]))
    _sync_size()
    for i in CHANNELS.size():
        maps.set_item_text(i, _t(CHANNELS[i]))
    for i in FILES.size():
        output.get_popup().set_item_text(i, _t(FILES[i]) + ["  (.zip)", "  (.lua)", "", "", "", ""][i])
    code.accessibility_name = _t("Lua source")
    seed_input.accessibility_name = _t("Seed")
    sizes.accessibility_name = _t("Resolution")
    maps.accessibility_name = _t("Texture maps")
    search.accessibility_name = _t("Search recipes")
    tree.accessibility_name = _t("All recipes")
    output.text = _t("Export") + "  ↓"
    run.text = _t("Generating…") if lab.busy else _t("Regenerate") + "      Ctrl + Enter"
    examples.text = lab.recipes[selected].names[lang] + "  ▾"
    library.title = _t("Browse recipes")
    library.ok_button_text = _t("Load & bake")
    library.cancel_button_text = _t("Cancel")
    guide.title = _t("Lua API guide")
    search.placeholder_text = _t("Search recipes")
    save_dialog.title = _t("Save a File")
    guide.ok_button_text = _t("Close")
    credits.refresh()
    article.clear()
    for row in lab.i18n.locales[lang].guide:
        var key: String = row[0]
        if key == "code":
            article.append_text("[color=#b7ed97]" + row[1] + "[/color]\n\n")
            continue
        var text: String = row[1]
        if key == "#":
            text = "[font_size=20]" + text + "[/font_size]"
        elif key:
            article.append_text("[color=#b7ed97]" + key + "[/color]\n")
        article.append_text(text.replace("`", "") + "\n\n")
    if library.visible:
        _filter(search.text)
    _status()

func _dialogs():
    var body := VBoxContainer.new()
    library.add_child(body)
    body.add_child(search)
    body.add_child(tree)
    tree.hide_root = true
    tree.select_mode = Tree.SELECT_ROW
    tree.size_flags_vertical = SIZE_EXPAND_FILL
    tree.item_selected.connect(func():
        library.get_ok_button().disabled = tree.get_selected().get_metadata(0) == null)
    tree.item_activated.connect(_choose)
    library.confirmed.connect(_choose)
    search.text_changed.connect(_filter)
    search.clear_button_enabled = true
    add_child(library)
    guide.add_child(article)
    article.bbcode_enabled = true
    add_child(guide)
    for dialog in [library, guide]:
        dialog.exclusive = true
        dialog.transient = true

func _browse():
    drafts[selected] = [code.text, code.get_caret_line(), code.get_caret_column(), code.scroll_vertical, code.scroll_horizontal]
    search.clear()
    _filter("")
    library.popup_centered_clamped(Vector2i(530, 640))
    search.grab_focus()

func _filter(query: String):
    library.get_ok_button().disabled = true
    tree.clear()
    var root := tree.create_item()
    query = query.strip_edges().to_lower()
    var count := 0
    for category in lab.catalog:
        var branch := tree.create_item(root)
        branch.set_text(0, category.names[lang])
        branch.collapsed = query.is_empty()
        for group in category.groups:
            var sub := tree.create_item(branch)
            sub.set_text(0, group.names[lang])
            for item in group.items:
                if query and not item.terms.contains(query):
                    continue
                var leaf := tree.create_item(sub)
                count += 1
                leaf.set_metadata(0, item.id)
                var edited: bool = drafts.has(item.id) and drafts[item.id][0] != item.source
                leaf.set_text(0, item.names[lang] + ("  · " + _t("Edited") if edited else ""))
                if item.id == selected:
                    branch.collapsed = false
                    leaf.set_custom_color(0, MINT)
                if not icons.has(item.id) and item.preview:
                    var image := Image.new()
                    if image.load_jpg_from_buffer(Marshalls.base64_to_raw(item.preview)) == OK:
                        image.resize(32, 32, Image.INTERPOLATE_LANCZOS)
                        icons[item.id] = ImageTexture.create_from_image(image)
                if icons.has(item.id):
                    leaf.set_icon(0, icons[item.id])
            if not sub.get_child_count():
                sub.free()
        if not branch.get_child_count():
            branch.free()
    if not count:
        var none := tree.create_item(root)
        none.set_text(0, _t("No recipes found"))
        none.set_selectable(0, false)

func _choose():
    var item := tree.get_selected()
    if not item:
        return
    if item.get_child_count():
        item.collapsed = not item.collapsed
    elif item.get_metadata(0):
        library.hide()
        _load(item.get_metadata(0))

func _load(id: String):
    selected = id
    examples.text = lab.recipes[id].names[lang] + "  ▾"
    var draft: Array = drafts.get(id, [lab.recipes[id].source, 0, 0, 0, 0])
    code.text = draft[0]
    code.set_caret_line(draft[1])
    code.set_caret_column(draft[2])
    code.scroll_vertical = draft[3]
    code.scroll_horizontal = draft[4]
    _run()

func _restore():
    drafts.erase(selected)
    _load(selected)

func _reset_light():
    angle.value = studio.KEY_ANGLE
    energy.value = studio.KEY_ENERGY
    tint.color = studio.KEY_COLOR
    studio.set_color(tint.color)

func _slider(line: HBoxContainer, slider: HSlider, change: Callable, percent_span := 0):
    var percent := percent_span > 0
    var readout := _label("100%" if percent else "1.0")
    readout.custom_minimum_size.x = 40
    readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    slider.min_value = 100 - percent_span if percent else 1
    slider.max_value = 100 + percent_span if percent else 10
    slider.step = 5.0 if percent else 0.1
    slider.value = 100 if percent else 1
    slider.size_flags_horizontal = SIZE_EXPAND_FILL
    slider.size_flags_vertical = SIZE_SHRINK_CENTER
    slider.value_changed.connect(func(value):
        readout.text = "%d%%" % value if percent else "%.1f" % value
        change.call(value / 100.0 if percent else value))
    line.add_child(slider)
    line.add_child(readout)

func _sizing():
    var line := _row()
    line.add_child(_name(_label("", MUTED), "Size"))
    tips[object_size] = "Object size"
    _slider(line, object_size, studio.set_object_size)
    object_size.size_flags_stretch_ratio = 0.55
    var extra := HBoxContainer.new()
    extra.size_flags_horizontal = SIZE_EXPAND_FILL
    extra.add_theme_constant_override("separation", 8)
    line.add_child(extra)
    dimension = _label("", MUTED)
    extra.add_child(dimension)
    _slider(extra, proportion, studio.set_proportion, 40)
    reset_size.text = "↺"
    tips[reset_size] = "Reset size"
    reset_size.pressed.connect(func():
        object_size.value = 1
        proportion.value = 100)
    line.add_child(reset_size)

func _sync_size():
    var axis: String = MODELS[studio.shape][1]
    dimension.get_parent().visible = not axis.is_empty()
    dimension.text = _t(axis)
    proportion.tooltip_text = dimension.text
    proportion.accessibility_name = dimension.text
    proportion.value = studio.proportions.get(studio.shape, 1.0) * 100
    object_size.editable = studio.channel == -1
    proportion.editable = object_size.editable
    reset_size.disabled = not object_size.editable
    parallax.disabled = not object_size.editable
    wireframe.disabled = not object_size.editable
    parallax_height.editable = object_size.editable
    reset_height.disabled = not object_size.editable

func _parallax():
    var line := _row()
    line.add_child(_name(parallax, "Parallax"))
    parallax.button_pressed = true
    parallax.toggled.connect(studio.set_parallax)
    tips[parallax] = "Parallax uses the height map for apparent depth. Normal mapping stays on."
    line.add_child(_name(_label("", MUTED), "Height"))
    tips[parallax_height] = "Parallax height"
    _slider(line, parallax_height, studio.set_parallax_height, 100)
    reset_height.text = "↺"
    tips[reset_height] = "Reset parallax height"
    reset_height.pressed.connect(func(): parallax_height.value = 100)
    line.add_child(reset_height)

func _lights():
    var line := _row()
    line.add_child(_name(_label("", MUTED), "Light"))
    tint.edit_alpha = false
    tint.custom_minimum_size.x = 42
    tint.color_changed.connect(studio.set_color)
    tips[tint] = "Light color"
    line.add_child(tint)
    line.add_child(_name(_label("", MUTED), "Angle"))
    angle.min_value = -160
    angle.max_value = 160
    angle.value_changed.connect(studio.set_light)
    tips[angle] = "Light direction"
    line.add_child(angle)
    var relight := Button.new()
    relight.text = "↺"
    relight.pressed.connect(_reset_light)
    tips[relight] = "Reset light"
    line.add_child(relight)
    line = _row()
    line.add_child(_name(_label("", MUTED), "Strength"))
    energy.max_value = 5
    energy.step = 0.05
    energy.value_changed.connect(studio.set_energy)
    energy.value_changed.connect(func(value): power.text = "%.2f" % value)
    tips[energy] = "Light strength"
    for slider in [angle, energy]:
        slider.size_flags_horizontal = SIZE_EXPAND_FILL
        slider.size_flags_vertical = SIZE_SHRINK_CENTER
    line.add_child(energy)
    line.add_child(power)
    _reset_light()
    var reset := Button.new()
    reset.pressed.connect(studio.reset)
    line.add_child(_name(reset, "Reset view"))
    line = _row()
    var spin := CheckButton.new()
    spin.toggled.connect(func(value): studio.spinning = value)
    line.add_child(_name(spin, "Auto rotate"))
    wireframe.toggled.connect(studio.set_wireframe)
    line.add_child(_name(wireframe, "Wireframe"))
    tips[reset] = "Drag to orbit or pan · Scroll to zoom"

func _label(text: String, color: Color = TEXT, points: int = 14) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_color_override("font_color", color)
    label.add_theme_font_size_override("font_size", points)
    return label

func _row() -> HBoxContainer:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    column.add_child(row)
    return row

func _items(button: OptionButton, labels: Array):
    for item in labels:
        button.add_item(item)
    button.size_flags_horizontal = SIZE_EXPAND_FILL
    button.custom_minimum_size.y = 34

func make_link(caption: String, url: String) -> LinkButton:
    var link := LinkButton.new()
    link.text = caption + " ↗"
    link.uri = url
    link.tooltip_text = url
    link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
    link.focus_mode = Control.FOCUS_ALL
    link.size_flags_vertical = SIZE_SHRINK_CENTER
    link.add_theme_font_size_override("font_size", 14)
    link.add_theme_color_override("font_color", MUTED)
    link.add_theme_color_override("font_hover_color", MINT)
    return link

func _footer():
    column.add_child(HSeparator.new())
    var row := _row()
    row.add_theme_constant_override("separation", 16)
    var github := make_link("GitHub", lab.credits.github)
    var godot := make_link("Made with Godot", lab.credits.godot)
    tips[github] = "MapSynth Lab on GitHub"
    tips[godot] = "Visit Godot Engine"
    row.add_child(github)
    row.add_child(godot)
    row.add_spacer(false)
    credits_button.flat = true
    credits_button.add_theme_color_override("font_color", MINT)
    row.add_child(_name(credits_button, "Credits"))
    add_child(credits)
    credits.setup(self)
    credits_button.pressed.connect(credits.show_list)

func setup(root):
    lab = root
    studio = root.get_node("Studio")
    theme = Theme.new()
    theme.default_font_size = 15
    if "--capture-native" in OS.get_cmdline_user_args():
        language_file = ""
    lang = _read_language()
    _dialogs()
    var panel := StyleBoxFlat.new()
    panel.bg_color = Color("171a20")
    panel.set_content_margin_all(16)
    add_theme_stylebox_override("panel", panel)
    column.add_theme_constant_override("separation", 9)
    add_child(column)
    var header := _row()
    header.add_theme_constant_override("separation", 7)
    var title := _label("MapSynth Lab", MINT, 19)
    title.size_flags_horizontal = SIZE_EXPAND_FILL
    header.add_child(title)
    for id in lab.i18n.locales:
        language.add_item(lab.i18n.locales[id].name)
        language.set_item_metadata(language.item_count - 1, id)
    language.fit_to_longest_item = false
    language.item_selected.connect(_select_language)
    tips[language] = "Language"
    header.add_child(language)
    var help := Button.new()
    help.pressed.connect(func(): guide.popup_centered_clamped(Vector2i(610, 630)))
    header.add_child(_name(help, "API guide"))
    output.disabled = true
    header.add_child(output)
    for item in FILES:
        output.get_popup().add_item(item)
    output.get_popup().index_pressed.connect(func(i): lab.export_map([-1,-2,0,1,2,3][i]))
    add_child(save_dialog)
    save_dialog.access = FileDialog.ACCESS_FILESYSTEM
    save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
    save_dialog.use_native_dialog = true
    save_dialog.file_selected.connect(_write)
    save_dialog.canceled.connect(func(): file_bytes = PackedByteArray())
    var line := _row()
    line.add_child(_name(_label("", MUTED), "Lua recipe"))
    restore.text = "↺"
    tips[restore] = "Restore example"
    restore.pressed.connect(_restore)
    line.add_child(restore)
    examples.size_flags_horizontal = SIZE_EXPAND_FILL
    examples.pressed.connect(_browse)
    tips[examples] = "Browse recipes"
    line.add_child(examples)
    code.text = lab.recipes[selected].source
    code.text_changed.connect(func(): restore.disabled = code.text == lab.recipes[selected].source)
    code.size_flags_vertical = SIZE_EXPAND_FILL
    code.gutters_draw_line_numbers = true
    code.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
    code.add_theme_font_size_override("font_size", 15)
    code.add_theme_constant_override("line_spacing", 5)
    code.add_theme_color_override("font_color", TEXT)
    mono.base_font = load("res://fonts/JetBrainsMono-Regular.ttf")
    mono.opentype_features = {"liga": 0, "calt": 0}
    code.add_theme_font_override("font",mono)
    var high := CodeHighlighter.new()
    high.number_color = Color("eaba83")
    high.function_color = Color("96d6ff")
    high.symbol_color = MUTED
    high.add_color_region("--","", Color("859684"),true)
    high.add_color_region('"','"',MINT)
    for word in ["local","return","if","then","else","end","do","for","while"]:
        high.add_keyword_color(word,Color("cfafff"))
    high.add_keyword_color("mapsynth",MINT)
    code.syntax_highlighter = high
    column.add_child(code)
    line = _row()
    line.add_child(_name(_label("", MUTED), "Seed"))
    seed_input.text = "42"
    seed_input.max_length = 9
    seed_input.size_flags_horizontal = SIZE_EXPAND_FILL
    line.add_child(seed_input)
    line.add_child(_name(_label("", MUTED), "Resolution"))
    _items(sizes, RESOLUTIONS.map(func(edge): return "%d px" % edge))
    sizes.select(1)
    line.add_child(sizes)
    run.custom_minimum_size.y = 42
    run.add_theme_color_override("font_color",MINT)
    run.pressed.connect(_run)
    column.add_child(run)
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.custom_minimum_size.y = 38
    column.add_child(status)
    line = _row()
    _items(models, MODELS.map(func(model): return model[0]))
    tips[models] = "Model"
    line.add_child(models)
    _items(maps, CHANNELS)
    line.add_child(maps)
    _items(tiles,["1×","2×","3×","4×"])
    tips[tiles] = "Texture repeats"
    tiles.select(1)
    studio.set_tiles(2)
    line.add_child(tiles)
    models.item_selected.connect(func(i):
        studio.set_shape(i)
        maps.select(0)
        _sync_size())
    maps.item_selected.connect(func(i):
        studio.show_channel(i-1)
        _sync_size())
    tiles.item_selected.connect(func(i): studio.set_tiles(i+1))
    _sizing()
    _parallax()
    _lights()
    _footer()
    _translate()
    root.resized.connect(_layout)
    get_window().min_size = Vector2i(900,680)
    _layout()
    _run()

func _layout():
    size = Vector2(clampf(lab.size.x*0.35,440,560), lab.size.y)
    studio.offset_left = size.x

func _input(event):
    if library.visible or guide.visible or credits.visible or save_dialog.visible:
        return
    if event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed and event.keycode == KEY_ENTER:
        get_viewport().set_input_as_handled()
        _run()

func _run():
    if lab.busy:
        return
    if not seed_input.text.is_valid_int() or seed_input.text.to_int() < 0:
        rejected("Enter a seed from 0 to 999999999.")
        return
    lab.generate(code.text, seed_input.text.to_int(), RESOLUTIONS[sizes.selected])

func _lock(value: bool):
    run.disabled = value
    output.disabled = value or lab.maps.is_empty()
    examples.disabled = value
    restore.disabled = value or code.text == lab.recipes[selected].source
    run.text = _t("Generating…") if value else _t("Regenerate") + "      Ctrl + Enter"
    code.editable = not value
    seed_input.editable = not value
    sizes.disabled = value

func _status():
    if lab.busy:
        status.text = _t(message) + "…"
    elif message:
        status.text = lab.i18n.diagnostic(lang, message)
    elif timings:
        status.text = _t("%d²   ·   %d ms CPU   ·   %d ms") % timings
    else:
        status.text = summary

func progress(text: String):
    _lock(true)
    status.modulate = MUTED
    message = text.left(1).to_upper() + text.substr(1)
    _status()

func rejected(reason: String):
    _lock(false)
    status.modulate = Color("ff9b88")
    message = reason
    _status()

func finished(_id: String, resolution: int, compute: int, elapsed: int):
    _lock(false)
    status.modulate = MINT
    message = ""
    timings = [resolution, compute, elapsed]
    _status()

func save(data: PackedByteArray, filename: String):
    file_bytes = data
    save_dialog.current_file = filename
    save_dialog.popup_centered_ratio(0.65)

func _write(path: String):
    var file := FileAccess.open(path,FileAccess.WRITE)
    if not file or not file.store_buffer(file_bytes):
        file_bytes = PackedByteArray()
        rejected("Cannot save to that path.")
        return
    file.close()
    message = ""
    timings.clear()
    summary = "✓ " + path.get_file()
    _status()
    file_bytes.clear()
