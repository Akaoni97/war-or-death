class_name Superfici
## Le due texture dei materiali con mappe/superfici.gdshaderinc, fatte una volta quando si apre la mappa.

const FITTO := 8   # punti per casella


## Il materiale di una mappa: numeri a caso gia pronti (leggerli costa molto meno che rifarli per ogni punto) e ombra al piede dei muri.
static func su(m: ShaderMaterial, mappa: Mappa, bordi := []) -> ShaderMaterial:
	if not mappa.has_meta("superfici"): mappa.set_meta("superfici", [grana(), piede(mappa.dimensione, mappa.walls + (mappa.get("finestre") if mappa.get("finestre") is Array else []) + bordi)])
	var t: Array = mappa.get_meta("superfici"); m.set_shader_parameter("grana", t[0]); m.set_shader_parameter("piede", t[1]); return m


static func grana() -> ImageTexture:
	var r := RandomNumberGenerator.new(); r.seed = 41; var d := PackedByteArray(); d.resize(256 * 256)
	for i in d.size(): d[i] = r.randi() % 256
	return ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_R8, d))


## Quanto si e lontani dal muro piu vicino: 0 contro, 1 da mezza casella in la. bordi: coppie di caselle vicine.
static func piede(dim: Vector2i, bordi: Array) -> ImageTexture:
	var g := dim * FITTO; var d := PackedByteArray(); d.resize(g.x * g.y); d.fill(255)
	for w in bordi:
		var a := (Vector2(w[0]) + Vector2(w[1])) / 2.0 + Vector2(0.5, 0.5); var l := Vector2(0.5, 0) if w[0].x == w[1].x else Vector2(0, 0.5)
		for y in range(maxi(int((a.y - 1.1) * FITTO), 0), mini(int((a.y + 1.1) * FITTO), g.y)): for x in range(maxi(int((a.x - 1.1) * FITTO), 0), mini(int((a.x + 1.1) * FITTO), g.x)):
			var q := Vector2(x + 0.5, y + 0.5) / FITTO; var v := clampf((q.distance_to(Geometry2D.get_closest_point_to_segment(q, a - l, a + l)) - 0.06) / 0.5, 0, 1)
			d[y * g.x + x] = mini(d[y * g.x + x], int(v * 255))
	return ImageTexture.create_from_image(Image.create_from_data(g.x, g.y, false, Image.FORMAT_R8, d))
