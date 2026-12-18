extends "res://scripts/minijeux/minijeu_base.gd"
## Pompe à pression : pomper (Espace ou clic gauche) pour garder l'aiguille
## dans la zone verte pendant 12 secondes cumulées. Trop longtemps dans le rouge
## et la chaudière surchauffe.

const VERT_MIN := 40.0
const VERT_MAX := 70.0
const ROUGE_MIN := 85.0
const OBJECTIF := 12.0
const SURCHAUFFE_MAX := 2.0
const CENTRE := Vector2(640, 420)
const RAYON := 210.0

var p := 30.0
var vert_cumul := 0.0
var surchauffe := 0.0
var poignee := 0.0
var tj := 0.0
var dessin: Node2D


func _installer() -> void:
	libelle_vies = "Surchauffe"
	dessin = nouveau_dessin(_dessiner)
	info("Zone verte : 0/%d s" % int(OBJECTIF))


func _jeu(delta: float) -> void:
	tj += delta
	poignee = maxf(poignee - delta * 5.0, 0.0)
	p = clampf(p - (16.0 + tj * 0.35) * delta, 0.0, 100.0)
	if p >= VERT_MIN and p <= VERT_MAX:
		vert_cumul += delta
	if p >= ROUGE_MIN:
		surchauffe += delta
	else:
		surchauffe = maxf(surchauffe - delta * 1.5, 0.0)
	score = int(vert_cumul * 100.0)
	info("Zone verte : %.1f/%d s" % [vert_cumul, int(OBJECTIF)])
	if surchauffe >= SURCHAUFFE_MAX:
		Fx.jouer([90.0], 0.3, 0.3, "carre")
		terminer(false, score)
	elif vert_cumul >= OBJECTIF:
		terminer(true, score + int(temps * 10.0))
	dessin.queue_redraw()


func maj_hud() -> void:
	super.maj_hud()
	if l_vies != null:
		l_vies.text = "Surchauffe : %d %%" % int(clampf(surchauffe / SURCHAUFFE_MAX, 0.0, 1.0) * 100.0)


func _entree(event: InputEvent) -> void:
	var ok := false
	if event is InputEventMouseButton:
		ok = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventKey:
		ok = event.is_action_pressed("interagir")
	if ok:
		p = minf(p + 7.5, 100.0)
		poignee = 1.0
		Fx.jouer([260.0 + p * 6.0], 0.035, 0.15)


func _arc(d: Node2D, a: float, b: float, col: Color, w: float) -> void:
	d.draw_arc(CENTRE, RAYON, PI + a / 100.0 * PI, PI + b / 100.0 * PI, 40, col, w)


func _dessiner(d: Node2D) -> void:
	# Cadran de la pompe
	d.draw_circle(CENTRE, RAYON + 54, Color(Fx.ARDOISE, 0.9))
	d.draw_arc(CENTRE, RAYON + 54, PI, TAU, 48, Fx.CUIVRE, 5.0)
	_arc(d, 0.0, 100.0, Fx.ARDOISE_CLAIR.lightened(0.2), 40.0)
	_arc(d, VERT_MIN, VERT_MAX, Fx.VERT, 40.0)
	_arc(d, ROUGE_MIN, 100.0, Fx.ROUGE, 40.0)
	d.draw_arc(CENTRE, RAYON + 24.0, PI, TAU, 40, Fx.CUIVRE, 5.0)
	d.draw_arc(CENTRE, RAYON - 24.0, PI, TAU, 40, Fx.CUIVRE, 5.0)
	var a := PI + p / 100.0 * PI
	var tip := CENTRE + Vector2(cos(a), sin(a)) * (RAYON - 8.0)
	d.draw_line(CENTRE, tip, Fx.CREME, 8.0)
	d.draw_circle(CENTRE, 18, Fx.CUIVRE)
	Fx.texte(d, "%d" % int(p), Vector2(CENTRE.x - 60, CENTRE.y + 70), 44, Fx.CREME, 120)
	Fx.texte(d, "PRESSION", Vector2(CENTRE.x - 100, CENTRE.y + 100), 20, Fx.CUIVRE, 200)
	# Poignée de la pompe
	d.draw_rect(Rect2(CENTRE.x - 70, 552, 140, 58), Fx.CUIVRE.darkened(0.3))
	d.draw_rect(Rect2(CENTRE.x - 70, 552, 140, 58), Fx.CUIVRE, false, 4.0)
	var hy := 498.0 + poignee * 34.0
	d.draw_rect(Rect2(CENTRE.x - 8, hy, 16, 56), Fx.CREME)
	d.draw_rect(Rect2(CENTRE.x - 60, hy - 14, 120, 18), Fx.CUIVRE)
	if p > 80.0:
		for i in 4:
			var k := fmod(tj * 1.5 + i * 0.25, 1.0)
			d.draw_circle(Vector2(CENTRE.x + 260 + sin(i * 2.0) * 20.0, 520 - k * 110.0), 12 + k * 20, Color(Fx.CREME, 0.5 * (1.0 - k)))
	# Barre d'objectif
	d.draw_rect(Rect2(240, 84, 800, 16), Fx.ARDOISE_CLAIR)
	d.draw_rect(Rect2(240, 84, 800.0 * clampf(vert_cumul / OBJECTIF, 0.0, 1.0), 16), Fx.VERT)
	d.draw_rect(Rect2(240, 84, 800, 16), Fx.CUIVRE, false, 2.0)
	Fx.texte(d, "Clique ou appuie sur Espace pour pomper", Vector2(0, 642), 22, Fx.CREME, 1280)
