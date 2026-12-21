extends RefCounted
## Cheap antialiased shapes. The built-in antialiased draw_* calls each become
## a separate draw call with a fresh buffer upload, which drains phone
## batteries. Discs share one texture (so they batch) and outlines are meshes
## that are built once and reused.

const DISC_SIZE := 64
const DISC_RADIUS := 30.0
const FEATHER := 0.6

static var _disc: ImageTexture

static func draw_disc(item: CanvasItem, center: Vector2, radius: float, color: Color):
	var half := Vector2.ONE * radius * (DISC_SIZE * 0.5 / DISC_RADIUS)
	item.draw_texture_rect(_disc_texture(), Rect2(center - half, half * 2.0), false, color)

static func _disc_texture() -> ImageTexture:
	if _disc == null:
		var img := Image.create(DISC_SIZE, DISC_SIZE, false, Image.FORMAT_RGBA8)
		var middle := Vector2.ONE * (DISC_SIZE - 1) * 0.5
		for y in DISC_SIZE:
			for x in DISC_SIZE:
				var alpha := clampf(DISC_RADIUS + 0.5 - middle.distance_to(Vector2(x, y)), 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, alpha))
		img.generate_mipmaps()
		_disc = ImageTexture.create_from_image(img)
	return _disc

## White filled polygon; tint it with the modulate argument of draw_mesh().
static func fill_mesh(points: PackedVector2Array) -> ArrayMesh:
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(Color.WHITE)
	return _mesh(points, colors, Geometry2D.triangulate_polygon(points))

## White strokes with soft edges along any number of polylines, as one mesh.
static func stroke_mesh(polylines: Array[PackedVector2Array], width: float, closed := false) -> ArrayMesh:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var clear := Color(1, 1, 1, 0)
	var inner := maxf(width * 0.5 - FEATHER * 0.5, 0.0)
	var outer := inner + FEATHER
	for line in polylines:
		var n := line.size()
		var base := points.size()
		for i in n:
			var before := line[(i - 1 + n) % n] if closed or i > 0 else line[i]
			var after := line[(i + 1) % n] if closed or i < n - 1 else line[i]
			var d_in := (line[i] - before).normalized()
			var d_out := (after - line[i]).normalized()
			if d_in == Vector2.ZERO:
				d_in = d_out
			var normal := (d_in + d_out).normalized().orthogonal()
			if normal == Vector2.ZERO:
				normal = d_in.orthogonal()
			# Widen the joint so the stroke keeps its width, within reason.
			normal /= maxf(absf(normal.dot(d_in.orthogonal())), 0.5)
			points.append_array([line[i] - normal * outer, line[i] - normal * inner, line[i] + normal * inner, line[i] + normal * outer])
			colors.append_array([clear, Color.WHITE, Color.WHITE, clear])
		for i in (n if closed else n - 1):
			var a := base + i * 4
			var b := base + (i + 1) % n * 4
			for k in 3:
				indices.append_array([a + k, a + k + 1, b + k, b + k, a + k + 1, b + k + 1])
	return _mesh(points, colors, indices)

static func _mesh(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
