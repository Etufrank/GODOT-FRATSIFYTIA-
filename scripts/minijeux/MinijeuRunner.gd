extends "res://scripts/minijeux/minijeu_base.gd"
## Course des pigeons : courir et sauter par-dessus les caisses (Espace / flèche haut / Z)
## jusqu'au sac postal. Flèches gauche/droite : ralentir ou accélérer. 3 vies.

const SOL := 560.0
const X_J := 230.0
const BUT := 7600.0
const GRAV := 1900.0
const SAUT := -700.0

var dist := 0.0
var y := SOL
var vy := 0.0
var invuln := 0.0
var caisses: Array = []
var dessin: Node2D


func _installer() -> void:
	dessin = nouveau_dessin(_dessiner)
	var x := 900.0
	while x < BUT - 500.0:
		var paire := randf() < 0.25
		var h := randf_range(46.0, 80.0)
		var w := 110.0 if paire else randf_range(50.0, 70.0)
		caisses.append(Rect2(x, SOL - h, w, h))
		x += w + randf_range(380.0, 560.0)
	info("Distance : 0 %")


func _jeu(delta: float) -> void:
	invuln = maxf(invuln - delta, 0.0)
	var vit := 280.0
	if Input.is_action_pressed("droite"):
		vit += 90.0
	if Input.is_action_pressed("gauche"):
		vit -= 70.0
	dist += vit * delta
	if y >= SOL and Input.is_action_just_pressed("saut"):
		vy = SAUT
		Fx.jouer([520.0, 700.0], 0.05, 0.15)
	vy += GRAV * delta
	y += vy * delta
	if y >= SOL:
		y = SOL
		vy = 0.0
	var moi := Rect2(dist + X_J - 15.0, y - 32.0, 30.0, 32.0)
	for c in caisses:
		if invuln <= 0.0 and moi.intersects(c):
			invuln = 1.2
			perdre_vie()
	info("Distance : %d %%" % int(clampf(dist / BUT, 0.0, 1.0) * 100.0))
	if dist >= BUT - 40.0:
		terminer(true, int(temps * 10.0) + 100 * vies)
	dessin.queue_redraw()


func _dessiner(d: Node2D) -> void:
	# Couloir du wagon postal
	d.draw_rect(Rect2(0, 66, 1280, 500), Fx.BLEU_POSTE.darkened(0.5))
	for i in 7:
		var x := fmod(i * 230.0 - dist * 0.4, 1600.0)
		if x < -100.0:
			x += 1600.0
		d.draw_rect(Rect2(x, 150, 90, 130), Fx.BLEU_POSTE.lerp(Fx.CREME, 0.45))
		d.draw_rect(Rect2(x, 150, 90, 130), Fx.CUIVRE, false, 5.0)
		d.draw_circle(Vector2(x + 50, 240), 22, Fx.CREME)
	d.draw_rect(Rect2(0, SOL, 1280, 160), Color("c98b5b").darkened(0.35))
	d.draw_rect(Rect2(0, SOL, 1280, 10), Fx.CUIVRE)
	for i in 12:
		var x2 := fmod(i * 140.0 - dist, 1680.0)
		if x2 < -20.0:
			x2 += 1680.0
		d.draw_line(Vector2(x2, SOL + 10), Vector2(x2 - 40, 720), Color("c98b5b").darkened(0.55), 3.0)
	for c in caisses:
		var sx: float = c.position.x - dist
		if sx > -150.0 and sx < 1300.0:
			d.draw_rect(Rect2(sx, c.position.y, c.size.x, c.size.y), Color("c98b5b"))
			d.draw_rect(Rect2(sx, c.position.y, c.size.x, c.size.y), Fx.ARDOISE, false, 4.0)
			d.draw_line(Vector2(sx, c.position.y), Vector2(sx + c.size.x, c.end.y), Fx.ARDOISE, 3.0)
	var bx := BUT - dist
	if bx < 1400.0:
		d.draw_circle(Vector2(bx, SOL - 60), 80, Fx.BLEU_POSTE)
		d.draw_rect(Rect2(bx - 60, SOL - 120, 120, 120), Fx.BLEU_POSTE)
		d.draw_rect(Rect2(bx - 60, SOL - 100, 120, 14), Fx.CREME)
		Fx.texte(d, "SAC POSTAL", Vector2(bx - 70, SOL - 50), 20, Fx.CREME, 140)
	var al := 0.35 if invuln > 0.0 and int(t_global * 14.0) % 2 == 0 else 1.0
	var p := Vector2(X_J, y)
	var aile := sin(t_global * 22.0) * 10.0
	d.draw_line(p + Vector2(-5, -6), p + Vector2(-5, 0), Color(Fx.CUIVRE, al), 3.0)
	d.draw_line(p + Vector2(7, -6), p + Vector2(7, 0), Color(Fx.CUIVRE, al), 3.0)
	Fx.ellipse(d, p + Vector2(0, -18), 20, 15, Color(Fx.CREME, al))
	d.draw_circle(p + Vector2(18, -30), 9, Color(Fx.CREME, al))
	d.draw_colored_polygon(PackedVector2Array([p + Vector2(26, -30), p + Vector2(38, -27), p + Vector2(26, -24)]), Color(Fx.CUIVRE, al))
	d.draw_circle(p + Vector2(21, -32), 2, Color(Fx.ARDOISE, al))
	d.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -20), p + Vector2(-22, -34 - aile), p + Vector2(6, -22)]), Color(Fx.BLEU_POSTE.lightened(0.3), al))
	d.draw_rect(Rect2(240, 86, 800, 14), Fx.ARDOISE.lightened(0.2))
	d.draw_rect(Rect2(240, 86, 800.0 * clampf(dist / BUT, 0.0, 1.0), 14), Fx.VERT)
