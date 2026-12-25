class_name EffettiVetrina
extends Effetti
## Gli effetti dello sparo dentro una vetrina: l'ARMERIA (scelta_arma.gd) e la finestra dell'arma nuova (vetrina_arma.gd).
## Li la vista e trasparente e vicina. La luce che si somma perderebbe il colore, e la vampa bianca coprirebbe l'arma: qui resta di fuoco, e piu piccola.

const MISURA := 0.46                   # quanto e grande la vampa rispetto alla partita, vista da lontano
const FUOCO := preload("res://interfaccia/vampa_vetrina.gdshader")

var misura := MISURA
var _fuochi := {}


func sparo(bocca: Vector3, dir: Vector3, grosso := 1.0, da := Vector3.ZERO, cartuccia := false) -> void:
	super(bocca, dir, grosso * misura, Vector3.INF, cartuccia)
	if da.is_finite(): bossoli(da, dir, 1, grosso, cartuccia)   # i bossoli restano grandi come in partita


func _guizzo(pos: Vector3, t: Texture2D, c: Color, forza: float, da: float, a: float, vita: float) -> void:
	var k := [t, forza]
	if not _fuochi.has(k): var m := ShaderMaterial.new(); m.shader = FUOCO; m.set_shader_parameter("forma", t); m.set_shader_parameter("forza", forza); _fuochi[k] = m
	_getto(pos, _q(), _fuochi[k], 1, vita, Vector3.UP, 0, Vector2.ZERO, Vector2(a, a), 0, _rampa([[0.0, c], [1.0, Color(c, 0)]]), Vector2(da / a, 1))
