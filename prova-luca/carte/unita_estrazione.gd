class_name UnitaEstrazione
extends UnitaCarte
## Un soldato dell'Estrazione, nostro o nemico: niente scudo, dardi o passo del ruolo. Conta solo cosa ha addosso.

var uscito := false              # e fuori, vivo: non sta piu sulla mappa
var modo := -1                   # Estrazione.Modo; -1 = e dei nostri
var gruppo := ""
var sacco := false               # Banca: ha un sacco di soldi in spalla
var ondata := -1                 # Banca: rinforzi. Finche non arrivano non stanno sulla mappa
var arrivato := true
var casa := Vector2i.ZERO        # il posto che tiene chi e appostato
var _scarsa := {}                # la sua arma, con la mira di chi non e un gran tiratore


func _init(unit_id: int, unit_team: int, unit_role: Role, start: Vector2i, vita := Estrazione.VITA) -> void:
	super(unit_id, unit_team, unit_role, start); max_hp = vita; hp = vita; scudo = 0; dardi = 0; casa = start


## I nemici usano le stesse armi con meno mira.
func imbracciata() -> Dictionary:
	var a := super()
	if modo < 0: return a
	if _scarsa.get("nome", "") != a.nome: _scarsa = a.duplicate(); _scarsa.mira = clampi(a.mira + Estrazione.NEMICO_MIRA, 5, 95)
	return _scarsa


## Con la pistola in pugno il fucile lo porta lo stesso: il passo resta quello.
func passo() -> int: return maxi(1, Estrazione.PASSO + _arma.passo + doti.get("passo", 0) - (Banca.SACCO_PASSO if sacco else 0))


## Quante cose puo tenere.
func tasche() -> int: return Estrazione.TASCHE - (Banca.SACCO_TASCA if sacco else 0)


## Vivo e ancora dentro. Chi e uscito tiene la sua vita, ma per le regole non c'e piu.
func is_alive() -> bool: return hp > 0 and not uscito and arrivato
