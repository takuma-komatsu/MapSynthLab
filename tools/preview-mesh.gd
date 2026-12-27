extends SceneTree

const Preview = preload("res://PreviewMesh.gd")
const Studio = preload("res://Studio.gd")
const Shape = Preview.Shape
var failed := false

func _check(valid: bool, message: String):
    if not valid and not failed:
        failed = true
        push_error(message)

func _init():
    _run.call_deferred()

func _topology(mesh: Mesh) -> int:
    var wire: Mesh = mesh.wire_mesh()
    var triangles := 0
    for s in mesh.get_surface_count():
        var a := mesh.surface_get_arrays(s)
        var b := wire.surface_get_arrays(s)
        var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
        var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
        var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
        var chart: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
        var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
        var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
        _check(wire.surface_get_array_index_len(s) == 0 and wire.surface_get_array_len(s) == indices.size(),
            "Expected independent wire corners")
        for i in indices.size():
            var j := indices[i]
            _check(b[Mesh.ARRAY_VERTEX][i] == p[j] and b[Mesh.ARRAY_TEX_UV][i] == uv[j]
                and b[Mesh.ARRAY_TEX_UV2][i] == chart[j], "Wire triangle differs from its source")
        for i in p.size():
            var tangent := Vector3(t[i*4], t[i*4+1], t[i*4+2])
            _check(p[i].is_finite() and uv[i].is_finite() and n[i].is_normalized()
                and absf(n[i].dot(tangent)) < 0.001, "Invalid tangent frame")
            if s == 0:
                _check(chart[i].x >= -0.0001 and chart[i].y >= -0.0001 and chart[i].x <= 1.0001
                    and chart[i].y <= 1.0001, "Face chart must be independent of tiling")
        triangles += indices.size() / 3
    return triangles

func _dimensions(shape: int, factor: float, mesh: Mesh, original: Mesh):
    var a := mesh.surface_get_arrays(0)
    var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
    var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
    var bounds := mesh.get_aabb().size
    if shape in [Shape.FLAT, Shape.HILLS]:
        _check(is_equal_approx(bounds.x, 9.52) and is_equal_approx(bounds.z, 9.52), "Ground footprint")
        _check(bounds.y > 1.5 if shape == Shape.HILLS else bounds.y < 0.001, "Ground profile")
        for i in p.size():
            _check((uv[i] * 2.38).distance_to(Vector2(p[i].x, p[i].z) + Vector2.ONE * 4.76) < 0.0001,
                "Ground texel density")
    elif shape == Shape.WALL:
        _check(is_equal_approx(bounds.x, 2.68 * factor), "Wall width")
        var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
        for i in idx.size():
            var j := idx[i]
            var k := idx[i + 1 if i % 3 < 2 else i - 2]
            _check(absf(p[j].distance_to(p[k]) - uv[j].distance_to(uv[k]) * 1.72) < 0.0001,
                "Wall texel density on front, back or edges")
    elif shape in [Shape.CYLINDER, Shape.TRUNK]:
        var length := 1.8 if shape == Shape.CYLINDER else 2.04
        _check(is_equal_approx(p[0].y - p[-1].y, length * factor), "Stem length")
        for i in p.size():
            _check(absf(p[0].y - p[i].y - uv[i].y * length) < 0.0001, "Axial texel density")
        for s in range(1, mesh.get_surface_count()):
            var old := original.surface_get_arrays(s)
            var now := mesh.surface_get_arrays(s)
            var delta := Vector3.UP * 0.08 * (factor - 1.0)
            for i in now[Mesh.ARRAY_VERTEX].size():
                _check(now[Mesh.ARRAY_TEX_UV][i].distance_to(old[Mesh.ARRAY_TEX_UV][i]) < 0.0001, "Cap or branch UV")
                if s >= 3:
                    _check(now[Mesh.ARRAY_VERTEX][i].distance_to(old[Mesh.ARRAY_VERTEX][i] + delta) < 0.0001,
                        "Branch must translate rigidly with the attachment point")

func _run():
    var studio := Studio.new()
    var view := SubViewport.new()
    view.name = "View"
    studio.add_child(view)
    root.add_child(studio)
    studio.size = Vector2(840, 600)
    await process_frame
    var total := 0
    for shape in 8:
        studio.set_shape(shape)
        var original: Mesh = studio.target.mesh
        var triangles := _topology(original)
        total += triangles
        print(Preview.MODELS[shape][0], " ", triangles, " triangles ", original.get_aabb())
        var adjustable := shape in [Shape.WALL, Shape.CYLINDER, Shape.TRUNK]
        _check(Preview.MODELS[shape][1] != "" if adjustable else Preview.MODELS[shape][1] == "", "Unexpected axis")
        for factor in [0.6, 1.4, 1.0]:
            studio.set_proportion(factor)
            var mesh: Mesh = studio.target.mesh
            _check(adjustable or mesh == original, "Fixed shape rebuilt")
            _dimensions(shape, factor, mesh, original)
            var bounds := mesh.get_aabb()
            var radius := 0.0
            for i in 8:
                radius = maxf(radius, bounds.get_endpoint(i).length())
            for zoom in [Studio.MIN_ZOOM, 1.0, Studio.MAX_ZOOM]:
                studio.zoom = zoom
                for size in [1.0, 10.0]:
                    studio.set_object_size(size)
                    var camera := studio.camera
                    var distance := camera.position.z
                    _check(studio.target.scale == Vector3.ONE * size and studio.target.mesh == mesh
                        and studio.zoom == zoom, "Size, UV mesh and zoom coupled")
                    _check(distance - radius * size > camera.near and distance + radius * size < camera.far,
                        "Orbit can intersect mesh or clipping plane")
                    if zoom == Studio.MIN_ZOOM:
                        _check((distance - radius * size) * camera.size / camera.near > 2 * radius * size,
                            "Cannot fit largest mesh at minimum zoom")
    _check(total < 30000, "Preview triangle budget exceeded")
    if not failed:
        print("PASS ", total, " triangles, wire corners, frames, dimensions, UV density, branch, size and orbit bounds")
    quit(1 if failed else 0)
