extends AcceptDialog

var ui
var entries: Array
var scroll := ScrollContainer.new()
var index := VBoxContainer.new()
var buttons: Array[Button] = []
var detail := VBoxContainer.new()
var back := Button.new()
var heading := Label.new()
var summary := Label.new()
var links := HFlowContainer.new()
var documents := OptionButton.new()
var notice := RichTextLabel.new()
var current := 0

func setup(desktop):
    ui = desktop
    entries = ui.lab.credits.components
    exclusive = true
    transient = true
    # Both views scroll inside the dialog, even while a wrapped summary is first laid out.
    wrap_controls = false
    for style in ["panel", "embedded_border"]:
        var frame := get_theme_stylebox(style).duplicate() as StyleBoxFlat
        if frame:
            frame.bg_color = Color("20242b")
            frame.border_color = Color("414852")
            frame.set_corner_radius_all(9 if style == "embedded_border" else 0)
            add_theme_stylebox_override(style, frame)
    var body := MarginContainer.new()
    for edge in ["left", "top", "right", "bottom"]:
        body.add_theme_constant_override("margin_" + edge, 12)
    add_child(body)
    body.add_child(scroll)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.follow_focus = true
    index.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(index)
    index.add_theme_constant_override("separation", 7)
    index.add_child(ui._name(ui._label("", ui.TEXT, 18), "Open-source licenses"))
    for i in entries.size():
        var entry: Dictionary = entries[i]
        var button := Button.new()
        button.text = entry.name + "    ·    " + entry.license
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.add_theme_color_override("font_color", ui.MINT)
        button.custom_minimum_size.y = 32
        button.pressed.connect(_open.bind(i))
        index.add_child(button)
        buttons.append(button)
        var label: Label = ui._name(ui._label("", ui.MUTED), entry.summary)
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        index.add_child(label)
    body.add_child(detail)
    detail.add_theme_constant_override("separation", 9)
    detail.hide()
    back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    back.pressed.connect(_back)
    detail.add_child(ui._name(back, "Back to list"))
    heading.add_theme_font_size_override("font_size", 20)
    detail.add_child(heading)
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    summary.add_theme_color_override("font_color", ui.TEXT)
    detail.add_child(summary)
    links.add_theme_constant_override("h_separation", 20)
    detail.add_child(links)
    documents.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    documents.item_selected.connect(_read)
    detail.add_child(documents)
    notice.size_flags_vertical = Control.SIZE_EXPAND_FILL
    notice.selection_enabled = true
    notice.focus_mode = Control.FOCUS_ALL
    notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    notice.add_theme_constant_override("line_separation", 4)
    notice.add_theme_color_override("default_color", ui.TEXT)
    var panel := StyleBoxFlat.new()
    panel.bg_color = Color("111316")
    panel.set_content_margin_all(12)
    panel.set_corner_radius_all(7)
    notice.add_theme_stylebox_override("normal", panel)
    detail.add_child(notice)
    visibility_changed.connect(func():
        if not visible:
            ui.credits_button.grab_focus.call_deferred())

func refresh():
    title = ui._t("Credits")
    ok_button_text = ui._t("Close")
    documents.accessibility_name = ui._t("License or notice")
    for i in buttons.size():
        buttons[i].accessibility_description = ui._t(entries[i].summary)
    if visible and detail.visible:
        _open(current, documents.selected)

func show_list():
    detail.hide()
    scroll.show()
    scroll.scroll_vertical = 0
    popup_centered_clamped(Vector2i(680, 600))
    buttons[0].grab_focus()
    scroll.set_deferred("scroll_vertical", 0)

func _back():
    detail.hide()
    scroll.show()
    buttons[current].grab_focus()
    scroll.ensure_control_visible.call_deferred(buttons[current])

func _open(component: int, selected_doc := 0):
    current = component
    var entry: Dictionary = entries[current]
    scroll.hide()
    detail.show()
    heading.text = entry.name
    summary.text = ui._t(entry.summary)
    for child in links.get_children():
        child.free()
    for key in entry.links:
        var link: LinkButton = ui.make_link(ui._t(key), entry.links[key])
        link.add_theme_color_override("font_color", ui.MINT)
        links.add_child(link)
    documents.clear()
    for key in entry.documents:
        documents.add_item(ui._t(key))
    documents.visible = documents.item_count > 1
    documents.select(selected_doc)
    _read(selected_doc)
    back.grab_focus()

func _read(document: int):
    notice.accessibility_name = heading.text + " · " + documents.get_item_text(document)
    notice.text = ui.lab.notice(current, document)
    notice.get_v_scroll_bar().value = 0
