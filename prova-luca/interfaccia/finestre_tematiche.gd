class_name FinestraTematica
extends Control
## Banda decorativa della finestra a destra del menu (Nicholas, 25/12/2026):
## ogni voce ha il suo tema, la radio a sinistra non si tocca.
## GIOCA ambra da radio, Incursione rosso breccia, Estrazione verde uscita, Deathmatch blu contro rosso,
## Zombie verde tossico, Cooperativa oliva/ambra,
## Opzioni tecnico, Come si gioca manuale da campo, Crediti piastrina.
const TEMI := {
	"gioca": {"fondo": Color(0.075, 0.06, 0.035, 0.97), "bordo": Color(1.0, 0.62, 0.25), "accento": Color(1.0, 0.62, 0.25), "accento2": Color(0.55, 1.0, 0.38), "titolo": Color(1.0, 0.80, 0.48)},
	"incursione": {"fondo": Color(0.08, 0.045, 0.035, 0.97), "bordo": Color(1.0, 0.42, 0.22), "accento": Color(1.0, 0.46, 0.24), "accento2": Color(1.0, 0.76, 0.28), "titolo": Color(1.0, 0.74, 0.52)},
	"estrazione": {"fondo": Color(0.030, 0.062, 0.058, 0.97), "bordo": Color(0.30, 0.88, 0.70), "accento": Color(0.36, 0.95, 0.74), "accento2": Color(1.0, 0.78, 0.25), "titolo": Color(0.72, 1.0, 0.88)},
	"bottino": {"fondo": Color(0.062, 0.040, 0.070, 0.97), "bordo": Color(0.72, 0.42, 1.0), "accento": Color(0.76, 0.48, 1.0), "accento2": Color(0.55, 1.0, 0.38), "titolo": Color(0.90, 0.78, 1.0)},
	"deathmatch": {"fondo": Color(0.045, 0.06, 0.09, 0.97), "bordo": Color(0.35, 0.62, 1.0), "accento": Color(0.40, 0.68, 1.0), "accento2": Color(1.0, 0.40, 0.28), "titolo": Color(0.75, 0.86, 1.0)},
	"zombie": {"fondo": Color(0.035, 0.07, 0.04, 0.97), "bordo": Color(0.45, 0.95, 0.35), "accento": Color(0.55, 1.0, 0.38), "accento2": Color(0.85, 1.0, 0.30), "titolo": Color(0.78, 1.0, 0.62)},
	"difendi": {"fondo": Color(0.04, 0.07, 0.045, 0.97), "bordo": Color(0.55, 1.0, 0.38), "accento": Color(0.55, 1.0, 0.38), "accento2": Color(1.0, 0.62, 0.25), "titolo": Color(0.82, 1.0, 0.66)},
	"coop": {"fondo": Color(0.075, 0.075, 0.045, 0.97), "bordo": Color(1.0, 0.62, 0.25), "accento": Color(1.0, 0.62, 0.25), "accento2": Color(0.40, 0.68, 1.0), "titolo": Color(1.0, 0.78, 0.45)},
	"opzioni": {"fondo": Color(0.05, 0.065, 0.075, 0.97), "bordo": Color(0.45, 0.75, 0.85), "accento": Color(0.50, 0.82, 0.92), "accento2": Color(1.0, 0.76, 0.28), "titolo": Color(0.78, 0.92, 0.97)},
	"aiuto": {"fondo": Color(0.085, 0.07, 0.045, 0.97), "bordo": Color(0.87, 0.72, 0.42), "accento": Color(0.95, 0.78, 0.42), "accento2": Color(0.62, 0.58, 0.42), "titolo": Color(0.97, 0.88, 0.66)},
	"crediti": {"fondo": Color(0.06, 0.065, 0.06, 0.97), "bordo": Color(0.78, 0.80, 0.76), "accento": Color(0.85, 0.87, 0.82), "accento2": Color(1.0, 0.62, 0.25), "titolo": Color(0.93, 0.93, 0.88)},
}
var tema := "coop"

func imposta(t: String) -> void:
	tema = t if TEMI.has(t) else "coop"
	queue_redraw()

func colore(chiave: String) -> Color:
	return TEMI[tema][chiave]

func _draw() -> void:
	var a: Color = colore("accento")
	var b: Color = colore("accento2")
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0, 0, 0, 0.45))
	# strisce diagonali vissute sul fondo della banda
	for i in range(-2, int(size.x / 46.0) + 2):
		var x := i * 46.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, size.y), Vector2(x + 22, size.y), Vector2(x + 22 + size.y, 0), Vector2(x + size.y, 0)]), Color(a, 0.07))
	draw_rect(Rect2(0, size.y - 4, size.x, 4), a)
	draw_rect(Rect2(0, 0, size.x * 0.5, 3), a)
	draw_rect(Rect2(size.x * 0.5, 0, size.x * 0.5, 3), b)
	var c := Vector2(size.x - 52, size.y * 0.52)
	match tema:
		"gioca":
			for i in 5:
				draw_rect(Rect2(c + Vector2(-34, -25 + i * 11), Vector2(68, 7)), Color(a if i < 4 else b, 0.9))
			Stile.scrivi(self, Stile.PIANO, "SETTE MODALITA", Vector2(16, size.y * 0.62), 19, Color(a, 0.95), 3)
		"incursione":
			draw_rect(Rect2(c + Vector2(-30, -26), Vector2(26, 52)), Color(a, 0.35))
			draw_rect(Rect2(c + Vector2(4, -26), Vector2(26, 52)), Color(b, 0.35))
			draw_line(c + Vector2(0, -26), c + Vector2(-8, -8), Color.WHITE, 4.0)
			draw_line(c + Vector2(-8, -8), c + Vector2(6, 4), Color.WHITE, 4.0)
			draw_line(c + Vector2(6, 4), c + Vector2(-4, 26), Color.WHITE, 4.0)
			Stile.scrivi(self, Stile.PIANO, "PORTA DA SFONDARE", Vector2(16, size.y * 0.62), 19, Color(a, 0.95), 3)
		"estrazione":
			draw_arc(c + Vector2(-20, 0), 13, 0, TAU, 28, b, 6.0, true)
			draw_line(c + Vector2(-7, 0), c + Vector2(34, 0), b, 6.0, true)
			for x in [22, 32]: draw_line(c + Vector2(x, 0), c + Vector2(x, 13), b, 6.0, true)
			Stile.scrivi(self, Stile.PIANO, "CHI ESCE TIENE TUTTO", Vector2(16, size.y * 0.62), 19, Color(a, 0.95), 3)
		"bottino":
			for i in 3: draw_rect(Rect2(c + Vector2(-34 + 6 * i, 10 - i * 14), Vector2(56, 11)), Color(b, 0.9)); draw_rect(Rect2(c + Vector2(-12 + 6 * i, 10 - i * 14), Vector2(12, 11)), Color(a, 0.9))
			Stile.scrivi(self, Stile.PIANO, "I SOLDI RESTANO A CASA", Vector2(16, size.y * 0.62), 19, Color(a, 0.95), 3)
		"deathmatch":
			draw_circle(c + Vector2(-24, 0), 21, Color(a, 0.9))
			draw_circle(c + Vector2(24, 0), 21, Color(b, 0.9))
			Stile.centro(self, Stile.TITOLI, "VS", c + Vector2(0, 8), 24, Color.WHITE, 4)
			Stile.scrivi(self, Stile.PIANO, "5  CONTRO  5", Vector2(16, size.y * 0.62), 19, Color(a, 0.95), 3)
		"zombie":
			draw_arc(c, 24, 0, TAU, 40, a, 4.0, true)
			for i in 3:
				var d := Vector2.UP.rotated(i * TAU / 3.0)
				draw_arc(c + d * 13, 11, d.angle() - 1.1, d.angle() + 1.1, 18, a, 6.0, true)
			draw_circle(c, 5, b)
			Stile.scrivi(self, Stile.PIANO, "PERICOLO BIOLOGICO", Vector2(16, size.y * 0.62), 19, Color(a, 0.95), 3)
		"difendi":
			draw_arc(c, 24, 0, TAU, 40, a, 4.0, true)
			for i in 8:
				var d := Vector2.UP.rotated(i * TAU / 8.0)
				draw_line(c + d * 17, c + d * 24, b, 4.0, true)
			draw_circle(c, 6, b)
			Stile.scrivi(self, Stile.PIANO, "DIFENDI IL GENERATORE", Vector2(16, size.y * 0.62), 19, Color(a, 0.95), 3)
		"coop":
			Stile.simbolo_ruolo(self, Unit.Role.HEAVY, c + Vector2(-22, 0), 20, a)
			Stile.simbolo_ruolo(self, Unit.Role.HEAVY, c + Vector2(22, 0), 20, b)
			Stile.scrivi(self, Stile.PIANO, "STESSA SQUADRA", Vector2(16, size.y * 0.62), 19, Color(a, 0.95), 3)
		"opzioni":
			for i in 3:
				var y := c.y - 18 + i * 18
				draw_line(c + Vector2(-34, y - c.y), c + Vector2(34, y - c.y), Color(a, 0.55), 4.0, true)
				draw_circle(c + Vector2(-14 + i * 14, y - c.y), 8, b if i == 1 else a)
			Stile.scrivi(self, Stile.PIANO, "REGOLAZIONI DA CAMPO", Vector2(16, size.y * 0.62), 19, Color(a, 0.95), 3)
		"aiuto":
			draw_rect(Rect2(c - Vector2(26, 22), Vector2(52, 44)), Color(0.92, 0.86, 0.68, 0.95))
			draw_line(c + Vector2(0, -22), c + Vector2(0, 22), Color(0.35, 0.28, 0.16), 3.0)
			for i in 3:
				draw_line(c + Vector2(-20, -12 + i * 12), c + Vector2(-5, -12 + i * 12), Color(0.35, 0.28, 0.16), 3.0)
				draw_line(c + Vector2(5, -12 + i * 12), c + Vector2(20, -12 + i * 12), Color(0.35, 0.28, 0.16), 3.0)
			Stile.scrivi(self, Stile.PIANO, "MANUALE DA CAMPO", Vector2(16, size.y * 0.62), 19, Color(a, 0.95), 3)
		"crediti":
			for i in 5:
				draw_arc(c + Vector2(-30 + i * 15, -22), 6, 0, TAU, 14, Color(a, 0.8), 2.5, true)
			var tag := Rect2(c - Vector2(34, 12), Vector2(68, 34))
			draw_rect(tag, Color(a, 0.92))
			draw_circle(c + Vector2(-26, 5), 4, Color(0.08, 0.08, 0.08))
			Stile.centro(self, Stile.TITOLI, "N & L", c + Vector2(4, 12), 20, Color(0.08, 0.08, 0.08), 0)
			Stile.scrivi(self, Stile.PIANO, "PIASTRINA DI SERVIZIO", Vector2(16, size.y * 0.62), 19, Color(a, 0.95), 3)
