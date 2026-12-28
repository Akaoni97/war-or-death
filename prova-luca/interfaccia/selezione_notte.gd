class_name SelezioneNotte
extends SelezioneMappa
## Che pacchetto si gioca: la stessa schermata di SelezioneMappa, coi pacchetti della SOPRAVVIVENZA ZOMBIE (CampiZombie). Online si sceglie ancora la mappa di una notte sola.

var online := false              # in due online il viaggio non c'e ancora
func _elenco() -> Array: return CampiZombie.elenco()
func apri(modo: String) -> void:
	super(modo); for i in _elenco().size(): carte[i].visible = online == CampiZombie.esiste(_elenco()[i].id)
	btn_casuale.visible = online or Campagna.BLOCCHI.size() > 1
	for l: Label in find_children("*", "Label", true, false): if l.text in ["SCEGLI LA MAPPA", "SCEGLI IL PACCHETTO"]: l.text = "SCEGLI LA MAPPA" if online else "SCEGLI IL PACCHETTO"
func _salvata() -> String: return CampiZombie.scelto() if online else CampiZombie.pacchetto()
func _salva(id: String) -> void: CampiZombie.imposta(id)
func _crea(id: String) -> Mappa: return CampiZombie.nuova(id)
func _foto(id: String) -> Texture2D: return super("notte_" + (str(Campagna.BLOCCHI[0].id) if id == "ripresa" else id))


func _vesti(m: Mappa, tutto: Node3D) -> void:
	if m is MappaPresidio: var a := AmbientePresidio.new(); tutto.add_child(a); a.prepara(m)
	elif m is MappaCampagna: var a := AmbienteCampagna.new(); tutto.add_child(a); a.prepara(m)
	else: super(m, tutto); var n := NotteZombie.new(); tutto.add_child(n); n.prepara(m)
