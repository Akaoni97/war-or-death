class_name Tratto
extends RefCounted
## Linee e figure disegnate sullo schermo a partire da punti della mappa.
## Un punto quasi sul piano della telecamera finisce a milioni di pixel: una linea tratteggiata fino a li sono centinaia di migliaia di trattini,
## ogni trattino occupa memoria video, e quella memoria il motore non la restituisce. Il 29/12/2026 ha fatto chiudere il gioco sul Colosso.
## Percio sulla mappa i tratteggi si fanno SOLO con linea(): tests/prova_tratto.gd controlla che nessuno chiami draw_dashed_line altrove.

const LUNGA := 4000.0     # sotto questa misura non cambia niente; sopra, si disegna solo il pezzo che sta sullo schermo
const BORDO := 60.0       # quanto oltre lo schermo si continua
const DAVANTI := 0.25     # metri davanti alla telecamera: piu vicino di cosi non si disegna


static func linea(su: CanvasItem, a: Vector2, b: Vector2, c: Color, spessore: float, passo: float, allineata := true, morbida := false) -> void:
	var t := taglia(a, b, su.get_viewport_rect())
	if t.size() == 2: su.draw_dashed_line(t[0], t[1], c, spessore, passo, allineata, morbida)


## I due capi da disegnare davvero, o niente se sullo schermo non passa.
static func taglia(a: Vector2, b: Vector2, schermo: Rect2) -> PackedVector2Array:
	if not a.is_finite() or not b.is_finite(): return PackedVector2Array()
	if maxf(absf(a.x - b.x), absf(a.y - b.y)) <= LUNGA: return PackedVector2Array([a, b])
	var r := schermo.grow(BORDO); var d := b - a; var da := 0.0; var fino := 1.0
	for k: Array in [[-d.x, a.x - r.position.x], [d.x, r.end.x - a.x], [-d.y, a.y - r.position.y], [d.y, r.end.y - a.y]]:
		var p: float = k[0]; var q: float = k[1]
		if is_zero_approx(p):
			if q < 0.0: return PackedVector2Array()
		elif p < 0.0: da = maxf(da, q / p)
		else: fino = minf(fino, q / p)
	if da >= fino: return PackedVector2Array()
	var x := (a + d * da).clamp(r.position, r.end); var y := (a + d * fino).clamp(r.position, r.end)
	return PackedVector2Array([x, y])


## Il punto sta abbastanza davanti alla telecamera da poterlo portare sullo schermo.
static func davanti(cam: Camera3D, p: Vector3) -> bool: return -(cam.get_camera_transform().affine_inverse() * p).z > DAVANTI


## I punti della mappa sullo schermo. Vuoto se anche uno solo e dietro, o quasi, la telecamera: la figura verrebbe storta e fuori dallo schermo.
static func sullo_schermo(cam: Camera3D, punti: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector3 in punti:
		if not davanti(cam, p): return PackedVector2Array()
		out.append(cam.unproject_position(p))
	return out
