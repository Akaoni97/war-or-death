class_name CovoMuri
extends ComandoMuri
## La stanza del Covo (Bottino, Luca 29/12/2026): un seminterrato di mattoni. Dal fondo, da sinistra: gli scaffali di giubbotti e kit, la bacheca dei colpi, la rastrelliera, i soldi. A destra il banco del mercato nero.
## Solo cio che sta fermo: le cose vere ce le mette covo_scena.gd.

const LATO := 5.75               # i muri di fianco
const ALTO := 3.0
const AVANTI := 2.9              # fin dove arriva il pavimento
const F := ComandoMuri.FONDO
const SCAFFALE := -5.45          # dove comincia, e quanto e larga ogni campata
const COLONNE := 3
const PASSO := 0.74
const PIANI := [0.36, 0.92, 1.48]
const RASTRELLIERA := Vector2(-1.30, 3.12)
const BANCO := Vector3(4.72, 0, 1.62)      # il mercato nero, girato verso la stanza
const BANCO_GRADI := -0.86
const BACHECA := Vector2(-2.98, -1.55)


func costruisci() -> void: _stanza(); _cose_ferme(); chiudi()


func _stanza() -> void:
	const CEMENTO := Color(0.30, 0.30, 0.29); const FERRO := Color(0.09, 0.09, 0.10)
	da_a(Vector3(-LATO - 0.25, -0.22, F - 0.25), Vector3(LATO + 0.25, 0.0, AVANTI), T.INTONACO, CEMENTO); da_a(Vector3(-LATO - 0.32, -0.42, F - 0.32), Vector3(LATO + 0.32, -0.20, AVANTI + 0.08), T.TINTA, Color(0.07, 0.07, 0.075))
	da_a(Vector3(-LATO, 0, F - 0.22), Vector3(LATO, ALTO, F), T.MATTONI)
	for x: float in [-1.0, 1.0]: da_a(Vector3(x * LATO, 0, F - 0.22), Vector3(x * (LATO + 0.22), ALTO, 0.55), T.MATTONI)
	da_a(Vector3(-LATO - 0.22, ALTO, F - 0.24), Vector3(LATO + 0.22, ALTO + 0.14, F + 0.16), T.INTONACO, CEMENTO)      # il cordolo, dove il soffitto e tagliato
	for x: float in [-1.0, 1.0]: da_a(Vector3(x * (LATO - 0.14), ALTO, F), Vector3(x * (LATO + 0.24), ALTO + 0.14, 0.55), T.INTONACO, CEMENTO)
	da_a(Vector3(-LATO, 0, F), Vector3(LATO, 0.10, F + 0.03), T.TINTA, FERRO)
	for x: float in [-3.62, 3.62]: da_a(Vector3(x - 0.13, 0, F), Vector3(x + 0.13, ALTO, F + 0.12), T.INTONACO, Color(0.36, 0.35, 0.33))      # due pilastri
	# tubi sotto il soffitto, e uno che scende
	for q: Array in [[2.52, 0.045, Color(0.34, 0.17, 0.08)], [2.38, 0.03, Color(0.22, 0.24, 0.25)]]: da_a(Vector3(-LATO, q[0] - q[1], F + 0.14), Vector3(LATO, q[0] + q[1], F + 0.14 + q[1] * 2), T.TINTA, q[2])
	da_a(Vector3(3.30, 0, F + 0.14), Vector3(3.39, 2.52, F + 0.23), T.TINTA, Color(0.34, 0.17, 0.08)); for x: float in [-4.2, -0.6, 2.4, 5.0]: da_a(Vector3(x, 2.33, F), Vector3(x + 0.05, 2.60, F + 0.25), T.TINTA, FERRO)
	# crepe e mattoni caduti dal bordo dei muri di fianco
	var r := RandomNumberGenerator.new(); r.seed = 11
	for x: float in [-1.0, 1.0]: for k in 9: blocco(Vector3(x * (LATO + 0.11), 0.16 + k * 0.29, 0.55), Vector3(0.21, r.randf_range(0.10, 0.22), r.randf_range(0.10, 0.34)), T.MATTONI)
	# un tappeto consumato in mezzo, e lo scolo
	da_a(Vector3(-1.75, 0.0, 0.05), Vector3(1.95, 0.012, 1.95), T.TINTA, Color(0.24, 0.07, 0.06)); da_a(Vector3(-1.62, 0.012, 0.18), Vector3(1.82, 0.016, 1.82), T.TINTA, Color(0.30, 0.22, 0.12)); da_a(Vector3(-1.52, 0.016, 0.28), Vector3(1.72, 0.020, 1.72), T.TINTA, Color(0.22, 0.065, 0.055))


func _cose_ferme() -> void:
	const FERRO := Color(0.12, 0.13, 0.14); const LEGNO := Color(0.30, 0.20, 0.12)
	# gli scaffali
	for k in COLONNE + 1: for z: float in [F + 0.06, F + 0.56]: da_a(Vector3(SCAFFALE + PASSO * k - 0.022, 0, z - 0.022), Vector3(SCAFFALE + PASSO * k + 0.022, 2.12, z + 0.022), T.TINTA, FERRO)
	for y: float in PIANI: da_a(Vector3(SCAFFALE, y - 0.03, F + 0.05), Vector3(SCAFFALE + PASSO * COLONNE, y, F + 0.58), T.ASSI, LEGNO); da_a(Vector3(SCAFFALE, y - 0.08, F + 0.56), Vector3(SCAFFALE + PASSO * COLONNE, y - 0.005, F + 0.59), T.TINTA, Color(0.42, 0.24, 0.07))
	# la bacheca dei colpi
	da_a(Vector3(BACHECA.x, 0.95, F), Vector3(BACHECA.y, 1.98, F + 0.03), T.TINTA, Color(0.36, 0.23, 0.12))
	for q: Array in [[Vector3(BACHECA.x - 0.05, 0.90, F), Vector3(BACHECA.y + 0.05, 0.95, F + 0.05)], [Vector3(BACHECA.x - 0.05, 1.98, F), Vector3(BACHECA.y + 0.05, 2.03, F + 0.05)], [Vector3(BACHECA.x - 0.05, 0.95, F), Vector3(BACHECA.x, 1.98, F + 0.05)], [Vector3(BACHECA.y, 0.95, F), Vector3(BACHECA.y + 0.05, 1.98, F + 0.05)]]: da_a(q[0], q[1], T.ASSI, Color(0.16, 0.10, 0.06))
	# la rastrelliera: pannello forato, due traverse e il ripiano dei colpi
	da_a(Vector3(RASTRELLIERA.x, 0.70, F), Vector3(RASTRELLIERA.y, 2.02, F + 0.04), T.TINTA, Color(0.27, 0.265, 0.25)); da_a(Vector3(RASTRELLIERA.x - 0.04, 2.02, F), Vector3(RASTRELLIERA.y + 0.04, 2.08, F + 0.09), T.TINTA, Color(0.34, 0.20, 0.06)); da_a(Vector3(RASTRELLIERA.x - 0.04, 0.62, F), Vector3(RASTRELLIERA.y + 0.04, 0.70, F + 0.34), T.ASSI, LEGNO)
	for x: float in [RASTRELLIERA.x + 0.05, 0.9, RASTRELLIERA.y - 0.13]: da_a(Vector3(x, 0, F + 0.02), Vector3(x + 0.08, 0.62, F + 0.30), T.ASSI, LEGNO)
	for x in 20: for y in 6: blocco(Vector3(RASTRELLIERA.x + 0.13 + x * 0.22, 0.80 + y * 0.22, F + 0.041), Vector3(0.018, 0.018, 0.004), T.TINTA, Color(0.03, 0.03, 0.03))
	# il pallet dei soldi
	for x in 5: da_a(Vector3(3.80 + x * 0.27, 0.09, -1.62), Vector3(4.01 + x * 0.27, 0.12, -0.72), T.ASSI, LEGNO)
	for z: float in [-1.60, -1.22, -0.82]: da_a(Vector3(3.80, 0, z), Vector3(5.09, 0.09, z + 0.10), T.ASSI, LEGNO)
	# il banco del mercato nero, di traverso: casse da imballaggio e un'asse sopra
	var g := Transform3D(Basis(Vector3.UP, BANCO_GRADI), BANCO)
	for x: float in [-0.62, 0.62]: _scatola(g * Transform3D(Basis(), Vector3(x, 0.36, 0)), Vector3(0.58, 0.72, 0.52), T.ASSI, Color(0.26, 0.19, 0.11)); for y: float in [0.08, 0.64]: _scatola(g * Transform3D(Basis(), Vector3(x, y, 0.265)), Vector3(0.60, 0.07, 0.02), T.ASSI, Color(0.19, 0.13, 0.08))
	_scatola(g * Transform3D(Basis(), Vector3(0, 0.75, 0)), Vector3(2.05, 0.06, 0.66), T.ASSI, Color(0.34, 0.23, 0.14)); _scatola(g * Transform3D(Basis(), Vector3(0, 0.785, 0.02)), Vector3(1.35, 0.012, 0.60), T.TINTA, Color(0.10, 0.13, 0.10))
