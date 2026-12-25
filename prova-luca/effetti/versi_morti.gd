class_name VersiMorti
## Quale campione suona per ogni verso dei morti: registrazioni vere, CC0 (docs/CREDITI-AUDIO.md). Mai due volte di fila lo stesso.
## I mostri con una voce loro (cane, vedova, boss) restano ai file morti_*.

const DIR := "res://audio/effetti/"
const QUANTI := {lamento = 8, rantolo = 5, ringhio = 8, grosso = 4, morso = 3, pasto = 2, fine = 4, passo = 4, striscia = 3, orda = 1}
static var _ultimo := {}


static func e_un_verso(nome: String) -> bool: return QUANTI.has(nome)


static func scegli(verso: String) -> String:
	if QUANTI[verso] == 1: return "morto_" + verso
	var k := randi_range(1, QUANTI[verso] - 1)
	if k >= _ultimo.get(verso, 99): k += 1
	_ultimo[verso] = k; return "morto_%s_%d" % [verso, k]
