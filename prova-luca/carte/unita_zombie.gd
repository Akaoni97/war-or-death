class_name UnitaZombie
extends UnitaCarte
## Uno zombie. Il ruolo non conta: conta il tipo (Zombie.TIPI).

var tipo: Zombie.Tipo
var era := -1                  # se era un soldato della squadra, il suo ruolo
var meta := Vector2i(-1, -1)   # dove sta andando: l'ultimo rumore, o l'ultimo che ha visto
var fermo := false             # per questo turno ha finito
var pausa := 0                 # turni prima di rifare la sua mossa speciale (Bestiario)
var tasche := {}               # cosa gli si trova addosso di sicuro: {colpi, benda, antidoto, stecca} del soldato che era
var carica := Vector2i.ZERO    # il carrellista ha preso la mira da quella parte: al prossimo turno parte
var stordito := false          # ha sbattuto: il prossimo turno lo perde
var finge := false             # il finto morto sta fra i cadaveri, ma non e morto
var smascherato := false       # il finto morto si e scoperto: adesso si vede chi e
var finito := false            # morto sul serio: non puo piu fingere
var aperto := false            # l'ospite e gia morto una volta: niente testa, frusta
var arso := false              # morto nel fuoco: non esce niente, ne la cosa ne le spore
var inizio := Vector2i.ZERO    # dov'era a inizio turno (Presa)
var corsi := 0                # caselle fatte in questo turno, e quante curve
var curve := 0
var scomposto := false        # si e fatto male arrivando
var persona := 0               # chi era da vivo: faccia e vestiti (PedinaMorto.FILE). Non cambia se si spezza o si rialza
var attacco := -1             # attaccato al Colosso: in quale dei tre posti
var maturo := false            # non e piu un bozzo: e un mutante, e sta per essere tirato


func _init(unit_id: int, quale: Zombie.Tipo, dove: Vector2i) -> void:
	super(unit_id, 1, Unit.Role.ASSAULT, dove); tipo = quale; max_hp = Zombie.TIPI[tipo].vita; hp = max_hp; scudo = 0; dardi = 0; persona = unit_id; inizio = dove


## Chi lo sopprime gli fa perdere la rincorsa.
func start_turn() -> void:
	if soppresso: carica = Vector2i.ZERO
	super(); inizio = cell; corsi = 0; curve = 0; scomposto = false; fermo = false; pausa = maxi(0, pausa - 1)
	if stordito: stordito = false; ap = 0


## Quello che si vede: il finto morto sembra un vagante finche non si scopre.
func aspetto() -> Zombie.Tipo: return Zombie.Tipo.VAGANTE if tipo == Zombie.Tipo.FINTO and not smascherato else tipo
func nome() -> String: return "Infetto" if era >= 0 else "Mutante" if maturo and tipo == Zombie.Tipo.BOZZO else Zombie.TIPI[aspetto()].nome
func boss() -> bool: return era < 0 and Zombie.TIPI[tipo].get("boss", false)
func dice() -> String: return Bestiario.OSPITE_DICE if aperto else Zombie.TIPI[aspetto()].dice if era < 0 else "era dei vostri"
