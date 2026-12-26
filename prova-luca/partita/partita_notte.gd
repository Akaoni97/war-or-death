extends "res://partita/partita_mana.gd"
## La SOPRAVVIVENZA ZOMBIE sulla mappa scelta (CampiZombie). Le regole e la schermata sono quelle di sempre; al Presidio cambiano ingressi e uscita (BattagliaPresidio) e l'aria.


func _init() -> void: super(); map.free(); map = CampiZombie.nuova()
func _vetrate() -> FinestreVista: return map.vetrate if map is MappaCostruita else super()


func _notte(seme: int) -> void:
	if map is MappaPresidio: battle = BattagliaPresidio.crea(map, map.board, seme, squadre[0]); cpu = CpuOndate.new(seme)
	else: super(seme)


func _atmosfera() -> void:
	if map is MappaPresidio: var a := AmbientePresidio.new(); add_child(a); a.prepara(map)
	super()
