class_name SelezioneNotte
extends SelezioneMappa
## Dove si passa la notte: la stessa schermata di SelezioneMappa, con le mappe della SOPRAVVIVENZA ZOMBIE (CampiZombie).

var online := false              # in due online la campagna non c'e ancora
func _elenco() -> Array: return CampiZombie.elenco()
func apri(modo: String) -> void:
	super(modo); for i in _elenco().size(): carte[i].visible = not online or CampiZombie.esiste(_elenco()[i].id)
func _salvata() -> String: return CampiZombie.scelto() if online else CampiZombie.salvato()
func _salva(id: String) -> void: CampiZombie.imposta(id)
func _crea(id: String) -> Mappa: return CampiZombie.nuova(id)
func _foto(id: String) -> Texture2D: return super("notte_" + id.replace("ripresa", "campagna"))


func _vesti(m: Mappa, tutto: Node3D) -> void:
	if m is MappaPresidio: var a := AmbientePresidio.new(); tutto.add_child(a); a.prepara(m)
	elif m is MappaCampagna: var a := AmbienteCampagna.new(); tutto.add_child(a); a.prepara(m)
	else: super(m, tutto); var n := NotteZombie.new(); tutto.add_child(n); n.prepara(m)
