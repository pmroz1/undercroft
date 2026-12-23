class_name Geometry
extends RefCounted

# Small flat-shaded mesh builder. All pieces share one draw per material per batch.
const UP := Vector3.UP
const RIGHT := Vector3.RIGHT
const BACK := Vector3.BACK
var transform := Transform3D.IDENTITY
var _tool := SurfaceTool.new()
var _faces := 0


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func place(at: Vector3, yaw := 0.0) -> void:
	transform = Transform3D(Basis(UP, yaw), at)


func bake(parent: Node3D, label: String, glow := 0.0, metal := 0.0) -> MeshInstance3D:
	if _faces == 0:
		return null
	var node := MeshInstance3D.new()
	node.name = label
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.84 - metal * 0.6
	mat.metallic = metal
	if glow > 0.0:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_energy_multiplier = glow
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.mesh = _tool.commit()
	node.material_override = mat
	parent.add_child(node)
	return node


func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, outward: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-16:
		return
	var flip := n.dot(outward) < 0
	if flip:
		n = -n
	_tool.set_normal((transform.basis * n).normalized())
	_tool.set_color(color)
	_tool.add_vertex(transform * a)
	_tool.add_vertex(transform * (c if flip else b))
	_tool.add_vertex(transform * (b if flip else c))
	_faces += 1


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, outward: Vector3) -> void:
	tri(a, b, c, color, outward)
	tri(a, c, d, color, outward)


func box(at: Vector3, size: Vector3, color: Color, rotation := Basis.IDENTITY) -> void:
	var x := rotation.x * size.x * 0.5
	var y := rotation.y * size.y * 0.5
	var z := rotation.z * size.z * 0.5
	for s in [-1.0, 1.0]:
		var p: Vector3 = at + x * s
		quad(p - y - z, p + y - z, p + y + z, p - y + z, color, x * s)
		p = at + y * s
		quad(p - x - z, p + x - z, p + x + z, p - x + z, color, y * s)
		p = at + z * s
		quad(p - x - y, p + x - y, p + x + y, p - x + y, color, z * s)


func bar(a: Vector3, b: Vector3, width: float, color: Color, thickness := -1.0) -> void:
	var y := (b - a).normalized()
	var z := y.cross(RIGHT if absf(y.z) > 0.95 else BACK).normalized()
	box(
		(a + b) * 0.5,
		Vector3(width, a.distance_to(b), width if thickness < 0 else thickness),
		color,
		Basis(y.cross(z), y, z)
	)


func cone(
	at: Vector3,
	bottom: float,
	top: float,
	height: float,
	color: Color,
	sides := 8,
	tilt := Vector3.ZERO,
	rot := Basis.IDENTITY
) -> void:
	var foot := at - rot.y * height * 0.5
	var peak := at + rot.y * height * 0.5 + tilt
	for i in sides:
		var a := rot * Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides))
		var b := rot * Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides))
		quad(foot + a * bottom, foot + b * bottom, peak + b * top, peak + a * top, color, a + b)
		if bottom > 0:
			tri(foot, foot + a * bottom, foot + b * bottom, color, -rot.y)
		if top > 0:
			tri(peak, peak + a * top, peak + b * top, color, rot.y)


func arc(
	center: Vector3,
	r: float,
	width: float,
	depth: float,
	start: float,
	end: float,
	color: Color,
	segments := 24
) -> void:
	for i in segments:
		var angle := lerpf(start, end, (i + 0.5) / segments)
		var rot := Basis(BACK, angle)
		var len := 2.0 * r * tan((end - start) / segments / 2)
		box(center + rot.x * r, Vector3(width, len, depth), color, rot)
