class_name UnitaCarte
extends Unit
## Operatore con vita diversa per ruolo, scudo ed effetti delle carte.

const VITA := {Role.ASSAULT: 6, Role.MEDIC: 7, Role.HEAVY: 7, Role.SNIPER: 5, Role.ENGINEER: 6, Role.SCOUT: 5, Role.HANDLER: 6, Role.GRENADIER: 6, Role.DOG: 4, Role.SHADOW: 5, Role.COMMANDER: 6, Role.BREACHER: 7, Role.FIELD_MEDIC: 6, Role.RESCUER: 6}
const SCUDO := {Role.HEAVY: 3}

var mano: Array[int] = []      # le sue carte
var ha_zaino := false         # Zaino: uno a testa, si trova in giro
var zaino: Array[int] = []    # cosa c'e dentro
var doti := {}                # i potenziamenti della campagna zombie (Campagna.DOTI): mira, danno, azione, passo. Vuoto ovunque altrove
var max_hp: int
var scudo: int
var mira: int = 0             # punti in piu sul prossimo tiro (Mira stabile, Occhio di falco)
var danno_piu := 0            # danni in piu sul prossimo tiro (Colpo pesante)
var portata := 0              # caselle di gittata in piu sul prossimo tiro (Canna lunga)
var silenzio := false         # il prossimo tiro non si sente (Silenziatore)
var scarponi := false         # una casella in piu a ogni movimento
var perforante := false
var scatto := 0
var giubbotto := 0            # turni di squadra rimasti (2 per round)
var dardi := 0
var a_terra := 0              # turni della sua squadra rimasti per rianimarlo
var sangue := 0               # turni di emorragia rimasti
var guardia := false          # spara al primo che entra nel suo tiro
var reazione := 0             # si e preparato a essere preso di mira (Reazione)
var soppresso := false        # al prossimo turno ha un'azione in meno
var mosse := 0                # movimenti fatti in questo turno
var andatura := 0             # come si e mosso l'ultima volta (Andatura), fino al suo prossimo turno
var fiato := 0                # fresco, affannato, sfiancato
var trema := false            # e arrivato fin li con Scatto o Bibita
var sforzi := 0               # movimenti non cauti in questo turno
var arma := 0                 # colpi rimasti dell'arma speciale
var colpi: Array[int] = [0, 0, 0]   # del lanciagranate, uno per tipo (Lanciagranate): solo il Granatiere
var verso := Vector2i.ZERO    # da che parte guarda (Vista); ZERO = tutto intorno
var attorno := false          # si e guardato attorno: vede ovunque finche non si muove o finisce il turno
var accoltellato := false     # ha gia usato il coltello in questo turno
var nascosto := false         # sparito: il nemico non lo vede (Ombra)
var comandato := false        # ha gia dato il suo ordine in questo turno (Comando)
var medicato := false         # ha gia curato a mano in questo turno: conta solo per il Soccorritore (Soccorso)
var tiri_da: Array = []       # chi gli ha sparato in questo turno: [id, casella]
var altra := ""               # l'arma sulla schiena, trovata in una cassa o lasciata per quella (BattagliaArmi); vuoto = ne ha una sola
var scambiato := false        # ha gia cambiato arma in questo turno
var caricatore := 0           # colpi per i suoi fucili (BattagliaMunizioni)
var pistola := ""             # quella nella fondina; vuoto = quella di servizio (Munizioni)
var in_pugno := false         # ha in mano quella invece del fucile


func _init(unit_id: int, unit_team: int, unit_role: Role, start: Vector2i) -> void:
	super(unit_id, unit_team, unit_role, start)
	max_hp = VITA[unit_role]; hp = max_hp; scudo = SCUDO.get(unit_role, 0); dardi = Carte.DARDI if unit_role == Role.MEDIC else 0


## Finche ha colpi dell'arma speciale spara con quella.
func imbracciata() -> Dictionary:
	if arma > 0: return Armeria.speciale(armamento, role)
	return Munizioni.pistola(pistola) if in_pugno else _arma

func arma_nome() -> String: return Munizioni.modello(pistola) if in_pugno else super()


func gittata() -> int: return super() + portata
func passo() -> int: return super() + (Carte.SCARPONI_CASELLE if scarponi else 0) + doti.get("passo", 0)
## Il tiro e partito, o lui e caduto.
func spegni() -> void: mira = 0; danno_piu = 0; portata = 0; silenzio = false


func start_turn() -> void:
	super(); ap += doti.get("azione", 0); if soppresso: ap -= 1
	Andatura.respira(self)
	soppresso = false; guardia = false; reazione = 0; mosse = 0; accoltellato = false; comandato = false; medicato = false; scambiato = false


## Lo scudo si consuma per primo e non ricresce. Restituisce {vita, scudo} persi.
func subisci(danno: int) -> Dictionary:
	var parato := mini(danno, scudo); scudo -= parato
	var perso := mini(danno - parato, hp); hp -= perso
	return {vita = perso, scudo = parato}


# --- mano e zaino insieme: da 0 le carte in mano, da Zaino.DA le caselle dello zaino

func carta(pos: int) -> int:
	if pos >= 0 and pos < mano.size(): return mano[pos]
	var q := Zaino.caselle(zaino); return q[pos - Zaino.DA][0] if pos >= Zaino.DA and pos - Zaino.DA < q.size() else -1


func leva(pos: int) -> void:
	if pos < Zaino.DA: mano.remove_at(pos)
	else: zaino.erase(carta(pos))


func posizioni() -> Array[int]:
	var out: Array[int] = []; out.assign(range(mano.size())); for i in Zaino.caselle(zaino).size(): out.append(Zaino.DA + i)
	return out


## Dove tiene quella carta, -1 se non ce l'ha.
func trova(id: int) -> int:
	for p in posizioni(): if carta(p) == id: return p
	return -1
