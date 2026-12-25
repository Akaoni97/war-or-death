class_name CpuInfezione
extends CpuRazze
## L'Ospite senza testa frusta appena arriva a due caselle. Cieco e Sporoso fanno i morti qualsiasi: quello che il Cieco non sa lo decidono le regole (BattagliaInfezione).


func _pensa(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	var o := b as BattagliaInfezione; var chi := o.frustabili(z) if o != null else [] as Array[Unit]
	return super(b, z) if chi.is_empty() else {type = "lash", unit = z.id, target = _il_piu_debole(chi)}
