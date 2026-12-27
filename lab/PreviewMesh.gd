extends ArrayMesh

# Shape order and the optional second dimension are shared by both UIs.
enum Shape { SPHERE, CUBE, CYLINDER, WALL, ROCK, TRUNK, FLAT, HILLS }
const MODELS := [
    ["Sphere", ""], ["Cube", ""], ["Cylinder", "Height"], ["Wall", "Width"],
    ["Rock", ""], ["Tree", "Height"], ["Flat ground", ""], ["Rolling ground", ""]
]
const GROUND_TILES := 4

func _init(shape: int, proportion := 1.0):
    match shape:
        Shape.SPHERE, Shape.ROCK:
            _round_body(shape == Shape.ROCK)
        Shape.CUBE, Shape.WALL:
            _box(shape == Shape.WALL, proportion)
        Shape.CYLINDER:
            _stem(0.64, 1.80, false, proportion)
        Shape.TRUNK:
            _stem(0.39, 2.04, true, proportion)
            # The branch starts inside the trunk and has its own longitudinal UVs.
            var direction := Vector3(0.76, 0.61, 0.24).normalized()
            _stem(0.127, 0.64, true, 1.0, Transform3D(Basis(Quaternion(Vector3.UP, direction)),
                Vector3(0.10, 0.08 * proportion, 0.04) + direction * 0.32))
        Shape.FLAT, Shape.HILLS:
            _ground(shape == Shape.HILLS)

# The wire shader needs three independent corners per triangle. Keep the
# indexed mesh for normal use and expand its actual indices only on demand.
func wire_mesh() -> ArrayMesh:
    var result := ArrayMesh.new()
    for i in get_surface_count():
        var surface := SurfaceTool.new()
        surface.create_from(self, i)
        surface.deindex()
        surface.commit(result)
    return result

# UV2 is a local 0..1 chart for fading parallax at cuts. Use 0.5 on
# continuous axes so wrapped texture seams have no artificial flat strip.
func _box(wall: bool, proportion: float):
    var box := BoxMesh.new()
    box.size = Vector3(2.68 * proportion, 1.72, 0.16) if wall else Vector3.ONE * 1.55
    var a := box.get_mesh_arrays()
    var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
    var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
    var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
    var tangents: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
    var chart := PackedVector2Array()
    var half_size := box.size * 0.5
    for i in uv.size():
        # Unfold from the front, keeping texel density on the thin wall edges.
        # The only vertical cut is at the back left.
        var n := normals[i]
        var p := vertices[i]
        var local := p / box.size + Vector3.ONE * 0.5
        var edge := Vector2(local.x, local.y)
        var face := Vector2(p.x + half_size.x, half_size.y - p.y)
        if absf(n.y) > 0.5:
            edge.y = local.z
            face.y = (p.z - half_size.z) * signf(n.y)
            tangents[i * 4] = 1.0
        elif absf(n.x) > 0.5:
            edge.x = local.z
            face.x = box.size.x + half_size.z - p.z if n.x > 0 else p.z - half_size.z
        elif n.z < -0.5:
            face.x = box.size.x + box.size.z + half_size.x - p.x
        chart.append(edge)
        uv[i] = face / box.size.y
    a[Mesh.ARRAY_TEX_UV] = uv
    a[Mesh.ARRAY_TANGENT] = tangents
    a[Mesh.ARRAY_TEX_UV2] = chart
    add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

func _round_body(rock: bool):
    var sphere := SphereMesh.new()
    sphere.radius = 1.0
    sphere.height = 2.0
    sphere.radial_segments = 96 if rock else 80
    sphere.rings = sphere.radial_segments / 2 - 1
    var a := sphere.get_mesh_arrays()
    var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
    var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
    var chart := PackedVector2Array()
    for i in vertices.size():
        var p := vertices[i]
        uv[i].x *= 2.0
        chart.append(Vector2(0.5, (1.0 - absf(p.y)) * 0.5))
        if rock:
            var r := 1.0 + 0.11 * sin(p.y * 4 + p.z * 3) * cos(p.x * 4.2) \
                + 0.055 * cos(p.z * 7.2 - p.x * 3.5 + p.y * 1.8) + 0.03 * sin(p.x * 11 + p.z * 8)
            r = minf(r, 0.83 / maxf(0.1, p.dot(Vector3(0.3, 1, 0.2).normalized())))
            r = minf(r, 0.87 / maxf(0.1, p.dot(Vector3(-0.83, 0.36, 0.42).normalized())))
            r = minf(r, 0.91 / maxf(0.1, p.dot(Vector3(0.67, -0.28, 0.68).normalized())))
            vertices[i] = p * r * Vector3(1.12, 0.94, 0.95)
            vertices[i].y = maxf(vertices[i].y, -0.86 + p.x * 0.06)
    a[Mesh.ARRAY_VERTEX] = vertices
    a[Mesh.ARRAY_TEX_UV] = uv
    a[Mesh.ARRAY_TEX_UV2] = chart
    if rock:
        _frames(a, sphere.radial_segments + 1, true)
    add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

func _ground(hills: bool):
    var plane := PlaneMesh.new()
    plane.size = Vector2.ONE * 2.38 * GROUND_TILES
    if hills:
        plane.subdivide_width = 55
        plane.subdivide_depth = 55
    var a := plane.get_mesh_arrays()
    var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
    var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
    a[Mesh.ARRAY_TEX_UV2] = uv.duplicate()
    for i in uv.size():
        uv[i] *= GROUND_TILES
    a[Mesh.ARRAY_TEX_UV] = uv
    if hills:
        for i in vertices.size():
            # Preserve the original hill profile and slopes over the larger span.
            var p := vertices[i] / GROUND_TILES
            var ridge := 0.20 * sin(3.8 * p.x + 1.4 * p.z) * cos(2.9 * p.z - p.x) \
                + 0.092 * sin(5.3 * p.z - p.x * 2.7) + 0.036 * cos(7.1 * p.x + 4.9 * p.z)
            var border := plane.size.x * 0.5 / GROUND_TILES - maxf(absf(p.x), absf(p.z))
            vertices[i].y = GROUND_TILES * lerpf(-0.09, ridge, smoothstep(0.0, 0.46, border))
        a[Mesh.ARRAY_VERTEX] = vertices
        _frames(a, plane.subdivide_width + 2, false)
    add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

func _stem(radius: float, length: float, wood: bool, proportion: float, placement := Transform3D.IDENTITY):
    var branch := placement != Transform3D.IDENTITY
    var tube := CylinderMesh.new()
    tube.top_radius = radius
    tube.bottom_radius = radius
    tube.height = length * proportion
    tube.radial_segments = 48 if branch else 96
    tube.rings = (7 if branch else 15) if wood else 0
    tube.cap_top = false
    tube.cap_bottom = false
    var a := tube.get_mesh_arrays()
    var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
    var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
    var chart := PackedVector2Array()
    for i in vertices.size():
        var p := vertices[i]
        var v := 0.5 - p.y / tube.height
        if wood:
            var angle := atan2(p.x, p.z)
            var ridges := 0.5 + 0.5 * cos(5 * angle + 0.7 * v + sin(3 * angle))
            var taper := 0.84 + 0.26 * v + (0.16 + 0.56 * ridges) * pow(v, 5)
            var fluting := 0.057 * sin(7 * angle + 1.7 * v) + 0.028 * cos(13 * angle - v * 4)
            var bend := Vector2(0.14 * sin(v * 5 - 0.8), 0.09 * sin(v * 6)) * radius
            p.x = p.x * (taper + fluting) + bend.x
            p.z = p.z * (taper + fluting) + bend.y
        vertices[i] = placement * p
        uv[i] = Vector2(uv[i].x * (1 if wood else 2), v * proportion)
        chart.append(Vector2(0.5, v))
    a[Mesh.ARRAY_VERTEX] = vertices
    a[Mesh.ARRAY_TEX_UV] = uv
    a[Mesh.ARRAY_TEX_UV2] = chart
    var stride := tube.radial_segments + 1
    _frames(a, stride, true)
    add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
    for top in [true, false]:
        var start := 0 if top else vertices.size() - stride
        _cap(vertices.slice(start, start + stride), placement, top, radius, wood)

func _cap(rim: PackedVector3Array, placement: Transform3D, top: bool, radius: float, wood: bool):
    var center := Vector3.ZERO
    for i in rim.size() - 1:
        center += rim[i]
    center /= rim.size() - 1
    var normal := placement.basis.y if top else -placement.basis.y
    var tangent := placement.basis.x
    var cap := SurfaceTool.new()
    cap.begin(Mesh.PRIMITIVE_TRIANGLES)
    rim.append(center)
    for point in rim:
        var delta := point - center
        var pos := Vector2(delta.dot(tangent), delta.dot(tangent.cross(normal))) / (radius * 2.0)
        cap.set_normal(normal)
        cap.set_tangent(Plane(tangent, 1.0))
        cap.set_uv(pos + Vector2(0.5, 0.5))
        cap.set_uv2(Vector2(0, 2 if wood else 0)) # Sawn wood has its own end grain.
        cap.add_vertex(point)
    for i in rim.size() - 2:
        cap.add_index(rim.size() - 1)
        cap.add_index(i + 1 if top else i)
        cap.add_index(i if top else i + 1)
    cap.commit(self)

# Rebuild the tangent frame after changing the base geometry. The first and
# last column share neighbors across the wrap, but keep separate texture UVs.
func _frames(a: Array, stride: int, wrap: bool):
    var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
    var tangents: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
    for i in p.size():
        var x := i % stride
        var left := i - 1 if x else (i + stride - 2 if wrap else i)
        var right := i + 1 if x < stride - 1 else (i - stride + 2 if wrap else i)
        var u := p[right] - p[left]
        var v := p[i + stride if i + stride < p.size() else i] - p[i - stride if i >= stride else i]
        if u.length_squared() < 1e-12:
            continue # Keep the sphere's original tangent at each pole.
        if not wrap:
            # PlaneMesh enumerates both axes in descending UV order.
            u = -u
            v = -v
        normals[i] = v.cross(u).normalized()
        var t := u.normalized()
        tangents[i * 4] = t.x
        tangents[i * 4 + 1] = t.y
        tangents[i * 4 + 2] = t.z
    a[Mesh.ARRAY_NORMAL] = normals
    a[Mesh.ARRAY_TANGENT] = tangents
