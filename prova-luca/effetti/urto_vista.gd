class_name UrtoVista
## L'ONDA D'URTO, come si vede: chi viene spinto e le frecce prima di lanciare. Uguale nel DeathMatch (partita_fisica.gd) e nella Sopravvivenza zombie (partita_scossa.gd).
## `scena` e la partita: serve per pedine, camera, suoni e scritte.

const VOLO := 0.3              # quanto dura una spinta
const DOVE_SBATTE := {muro = "CONTRO IL MURO", riparo = "ADDOSSO AL RIPARO", soldato = "UNO ADDOSSO ALL'ALTRO", cade = "CADUTA"}


## e: l'evento push di Urto. centro: dove e scoppiato, nel mondo.
static func vola(scena: Node, e: Dictionary, seen: bool, centro: Vector3) -> void:
	var p: Pedina = scena.pieces[e.unit]
	if not seen or not p.visible: p.step(e.to, false); return
	var va: bool = e.esito in ["libero", "cade"]; var da := p.position; var verso := (p.position - centro) * Vector3(1, 0, 1) if centro.is_finite() else Vector3.ZERO
	var fine := Mappa.at(e.to) if va else da + verso.sign() * 0.32
	if e.esito == "fermo": return
	p.cell = e.to; var tw := scena.create_tween(); var alto := 0.45 if va else 0.12
	tw.tween_method(func(t: float) -> void: p.position = da.lerp(fine, t) + Vector3(0, sin(t * PI) * alto, 0), 0.0, 1.0, VOLO if va else VOLO / 2).set_ease(Tween.EASE_OUT if e.esito != "cade" else Tween.EASE_IN)
	await tw.finished
	scena.suoni.suona("mat_sacco", fine, -2.0); scena.effetti.polvere(fine, 1.1 if e.esito == "cade" else 0.6)
	if DOVE_SBATTE.has(e.esito): scena._pop(fine + Vector3(0, 0.4, 0), DOVE_SBATTE[e.esito], scena.GIALLO); scena.rig.scossa(0.25)
	if not va: tw = scena.create_tween(); tw.tween_property(p, "position", da, 0.12); await tw.finished
	p.position = Mappa.at(e.to); p.rest(scena.map.board)
	if Battle.lato(p.unit_id) == scena.viewer: scena._fog()


## Dove finisce chi viene spinto; se sbatte o cade, quanto gli costa. s: {id, da, esito}.
static func freccia(scena: Node, s: Dictionary) -> void:
	var over: Control = scena.over; var cam: Camera3D = scena.rig.cam
	var e: Dictionary = s.esito; var mio: bool = Battle.lato(s.id) == scena.viewer; var c: Color = scena.GIALLO if mio else scena.ROSSO; var va: bool = e.esito in ["libero", "cade"]; var su := Vector3(0, 0.12, 0)
	var da := Mappa.at(s.da) + su; var a := Mappa.at(e.to) + su if va else da + Vector3(e.to.x - s.da.x, 0, e.to.y - s.da.y) * 0.5
	if not Tratto.davanti(cam, da) or not Tratto.davanti(cam, a): return
	var p := cam.unproject_position(da); var q := cam.unproject_position(a); var d := (q - p).normalized()
	over.draw_line(p, q, Color(0, 0, 0, 0.6), 8, true); over.draw_line(p, q, c, 4, true); over.draw_colored_polygon(PackedVector2Array([q + d * 13, q + d.orthogonal() * 9, q - d.orthogonal() * 9]), c)
	if e.danno > 0: scena._scritta("-%d" % e.danno, q + Vector2(0, -12), c, 18)
