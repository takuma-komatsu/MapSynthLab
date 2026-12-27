extends SubViewportContainer

const MODEL_SHADER = preload("res://pbr.gdshader")
const BACKDROP = preload("res://studio.gdshader")
const PreviewMesh = preload("res://PreviewMesh.gd")
const Shape = PreviewMesh.Shape
const MODELS = PreviewMesh.MODELS
var meshes := {}
var wireframe := false
var object_size := 1.0
var proportions := {}
var target := MeshInstance3D.new()
var camera := Camera3D.new()
var rig := Node3D.new()
var key := DirectionalLight3D.new()
var surface := ShaderMaterial.new()
var backdrop := ColorRect.new()
var tile := TextureRect.new()
var textures: Array[ImageTexture] = []
var shape := 0
var channel := -1
var repeat_count := 1
var pitch := 0.0
var yaw := 0.0
var zoom := 1.0
var view_distance := 4.35
const MIN_ZOOM := 0.05
const MAX_ZOOM := 16.0
var pan := Vector2.ZERO
var dragging := false
var spinning := false
const KEY_ANGLE := -46.0
const KEY_COLOR := Color("fff2d9")
const KEY_ENERGY := 2.05

func _ready():
    $View.transparent_bg = true
    backdrop.material = ShaderMaterial.new()
    backdrop.material.shader = BACKDROP
    backdrop.mouse_filter = MOUSE_FILTER_IGNORE
    get_parent().add_child.call_deferred(backdrop)
    get_parent().move_child.call_deferred(backdrop, 0)
    tile.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
    tile.stretch_mode = TextureRect.STRETCH_TILE
    tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tile.mouse_filter = MOUSE_FILTER_IGNORE
    tile.hide()
    $View.add_child(tile)
    $View.add_child(rig)
    rig.add_child(camera)
    camera.current = true
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("dce5ff")
    env.ambient_light_energy = 0.34
    camera.environment = env
    $View.add_child(target)
    target.visible = false
    surface.shader = MODEL_SHADER
    target.material_override = surface
    _light(key, KEY_COLOR, KEY_ENERGY, Vector3(-38,KEY_ANGLE,0))
    set_light(KEY_ANGLE)
    set_parallax(true)
    set_parallax_height(1.0)
    _light(DirectionalLight3D.new(), Color("d1e1ff"), 0.50, Vector3(-8,68,0))
    _light(DirectionalLight3D.new(), Color("e1edff"), 2.65, Vector3(-26,138,0))
    resized.connect(_layout)
    item_rect_changed.connect(_layout)
    set_shape(0)
    _layout.call_deferred()

func _light(lamp: DirectionalLight3D, color: Color, energy: float, angle: Vector3):
    rig.add_child(lamp)
    lamp.light_color = color
    lamp.light_energy = energy
    lamp.rotation_degrees = angle

func set_shape(index: int):
    if index < 0 or index >= MODELS.size():
        return
    shape = index
    backdrop.material.set_shader_parameter("grounded", shape not in [Shape.WALL, Shape.FLAT, Shape.HILLS])
    _default_view()
    _update_mesh()
    show_channel(-1)

func set_object_size(value: float):
    object_size = clampf(value, 1.0, 10.0)
    target.scale = Vector3.ONE * object_size
    _layout()

func set_proportion(value: float):
    var factor := clampf(value, 0.6, 1.4)
    if MODELS[shape][1].is_empty() or is_equal_approx(factor, proportions.get(shape, 1.0)):
        return
    proportions[shape] = factor
    meshes.erase(shape)
    _update_mesh()

func set_wireframe(enabled: bool):
    wireframe = enabled
    surface.set_shader_parameter("wireframe", enabled)
    _update_mesh()

func _update_mesh():
    if not meshes.has(shape):
        meshes[shape] = PreviewMesh.new(shape, proportions.get(shape, 1.0))
    target.mesh = meshes[shape].wire_mesh() if wireframe else meshes[shape]
    _layout()

func set_light(value: float):
    key.rotation_degrees.y = value
    backdrop.material.set_shader_parameter("light_angle", sin(deg_to_rad(value)))

func set_energy(value: float):
    key.light_energy = clampf(value, 0.0, 5.0)

func set_color(value: Color):
    key.light_color = value

func set_parallax(enabled: bool):
    surface.set_shader_parameter("parallax", enabled)

func set_parallax_height(value: float):
    surface.set_shader_parameter("parallax_height", clampf(value, 0.0, 2.0))

func set_tiles(count: int):
    repeat_count = count
    surface.set_shader_parameter("repeat_uv", float(count))
    pan = Vector2.ZERO
    _layout()

func present(images: Array[Image]):
    var reuse := not textures.is_empty() and textures[0].get_size() == Vector2(images[0].get_size())
    if not reuse:
        textures.clear()
    var uniforms = ["base", "bump", "microsurface", "elevation"]
    for i in range(4):
        var image := images[i].duplicate() as Image
        image.generate_mipmaps()
        if reuse:
            textures[i].update(image)
        else:
            var texture := ImageTexture.create_from_image(image)
            textures.append(texture)
            surface.set_shader_parameter(uniforms[i], texture)
    show_channel(channel)

func show_channel(index: int):
    if index != channel:
        pan = Vector2.ZERO
    channel = index
    if textures.is_empty():
        return
    target.visible = channel == -1
    tile.visible = channel != -1
    tile.texture = textures[channel] if channel >= 0 else null
    _layout()

func reset():
    _default_view()
    zoom = 1.0
    pan = Vector2.ZERO
    _layout()

func _default_view():
    # Pitch, yaw and framing distance. Keep the optical zoom on shape changes.
    var view := Vector3(0.10, -0.24, 4.35)
    match shape:
        Shape.CUBE: view = Vector3(0.36, -0.58, 5.45)
        Shape.CYLINDER: view = Vector3(0.45, -0.25, 4.85)
        Shape.WALL: view = Vector3(0.21, -0.44, 4.90)
        Shape.TRUNK: view = Vector3(0.39, -0.32, 5.25)
        Shape.FLAT, Shape.HILLS: view = Vector3(0.57, -0.42, 20.35)
    pitch = view.x
    yaw = view.y
    view_distance = view.z

func _layout():
    if size.y < 1.0 or size.x < 1.0:
        return
    var aspect := size.x / size.y
    var fit := minf(1.0, aspect / (1.45 if shape in [Shape.FLAT, Shape.HILLS] else 1.0))
    if OS.has_feature("web"):
        # Leave space between the two overlay toolbars on short canvases.
        var canvas_scale := minf(2.0, DisplayServer.screen_get_scale())
        fit = minf(fit, clampf((1.0 - 112.0 * canvas_scale / size.y) / 0.77, 0.68, 1.0))
    backdrop.position = position
    backdrop.size = size
    backdrop.material.set_shader_parameter("aspect", aspect)
    backdrop.material.set_shader_parameter("zoom", zoom * fit)
    var height: float = proportions.get(shape, 1.0) if MODELS[shape][1] == "Height" else 1.0
    backdrop.material.set_shader_parameter("model_scale", Vector2(1.0, height) * object_size)
    # Move back for wide views and keep at least half the framing distance
    # per unit of model scale, outside every orbit. Compensate optically so
    # the span at the pivot depends only on zoom, even below a 1 degree FOV.
    var distance := view_distance * maxf(1.0 / zoom, maxf(1.0, object_size * 0.5))
    camera.position.z = distance
    var near_plane := distance * 0.05
    var span := 2.0 * view_distance * tan(deg_to_rad(17.5)) / (zoom * fit)
    camera.set_frustum(span * near_plane / distance, Vector2.ZERO, near_plane, distance * 2.0)
    _orbit()
    if channel >= 0 and tile.texture:
        var edge := minf(size.x,size.y) / repeat_count
        tile.scale = Vector2.ONE * edge / tile.texture.get_width()
        tile.position = (pan + size * 0.5 - Vector2.ONE * edge * 0.5).posmod(edge) - Vector2.ONE * edge
        tile.size = (size - tile.position + Vector2.ONE) / tile.scale

func _orbit():
    # Orbit the studio lights with the camera so the key stays on the lit side.
    rig.basis = Basis.from_euler(Vector3(-pitch, -yaw, 0))

func _process(delta):
    if spinning and channel == -1 and not dragging:
        yaw += delta * 0.33
        _orbit()

func _gui_input(event):
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            dragging = event.pressed
            if event.double_click:
                reset()
        if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and channel == -1:
            zoom = clampf(zoom * (1.09 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.09), MIN_ZOOM, MAX_ZOOM)
            print("LAB zoom ", zoom)
            _layout()
    elif event is InputEventMouseMotion and dragging:
        if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
            dragging = false
            return
        if channel >= 0:
            pan += event.relative
        else:
            yaw += event.relative.x * 0.009
            pitch = clampf(pitch + event.relative.y * 0.009, -1.5, 1.5)
        _layout()
