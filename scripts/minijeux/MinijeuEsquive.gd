extends "res://scripts/minijeux/minijeu_base.gd"
## Sauvetage des thés (mode « cuisine ») et Esquive des jets de vapeur (mode « vapeur »).
## Déplacement : flèches ou ZQSD. 3 vies.

const ZONE := Rect2(80, 110, 1120, 570)
const VIT := 260.0
const CYCLE := 2.6

var pos := Vector2(640, 640)
var invuln := 0.0
var tj := 0.0
var boites: Array = []
var pans: Array = []
var jets: Array = []
var recoltees := 0
var valve := Rect2(1100, 310, 80, 140)
var dessin: Node2D


func _installer() -> void:
	dessin = nouveau_dessin(_dessiner)
	if mode == "vapeur":
		libelle_vies = "Vies"
		pos = Vector2(130, 395)
		for i in 5:
			jets.append({"x": 300.0 + i * 170.0, "off": i * 0.55})
		info("Atteins la valve →")
	else:
		pos = Vector2(640, 640)
		for i in 4:
			var s := 1.0 if i % 2 == 0 else -1.0
			pans.append({"p": Vector2(randf_range(160, 1100), 200.0 + i * 120.0), "v": Vector2(s * (170.0 + i * 25.0), 0.0)})
		pans.append({"p": Vector2(300, 300), "v": Vector2(150, 130)})
		pans.append({"p": Vector2(900, 500), "v": Vector2(-140, -150)})
		var essais := 0
		while boites.size() < 3 and essais < 200:
			essais += 1
			var c := Vector2(randf_range(170, 1110), randf_range(170, 620))
			var ok := c.distance_to(pos) > 200.0
			for b in boites:
				if c.distance_to(b) < 220.0:
					ok = false
			if ok:
				boites.append(c)
		info("Thés : 0/3")


func _etat_jet(j: Dictionary) -> int:
	var ph := fmod(tj + float(j["off"]), CYCLE)
	if ph < 0.9:
		return 0
	if ph < 1.6:
		return 1
	return 2


func _jeu(delta: float) -> void:
	tj += delta
	invuln = maxf(invuln - delta, 0.0)
	var dir := Input.get_vector("gauche", "droite", "haut", "bas")
	pos += dir * VIT * delta
	pos.x = clampf(pos.x, ZONE.position.x + 18, ZONE.end.x - 18)
	pos.y = clampf(pos.y, ZONE.position.y + 30, ZONE.end.y - 18)
	if mode == "vapeur":
		for j in jets:
			if _etat_jet(j) == 2 and absf(pos.x - float(j["x"])) < 44.0 and invuln <= 0.0:
				invuln = 1.3
				perdre_vie()
		if valve.has_point(pos):
			terminer(true, int(temps * 10.0))
	else:
		for p in pans:
			p["p"] += p["v"] * delta
			var q: Vector2 = p["p"]
			var v: Vector2 = p["v"]
			if q.x < ZONE.position.x + 30 or q.x > ZONE.end.x - 30:
				v.x = -v.x
			if v.y != 0.0 and (q.y < ZONE.position.y + 40 or q.y > ZONE.end.y - 30):
				v.y = -v.y
			p["v"] = v
			p["p"] = Vector2(clampf(q.x, ZONE.position.x + 30, ZONE.end.x - 30), clampf(q.y, ZONE.position.y + 40, ZONE.end.y - 30))
			if invuln <= 0.0 and pos.distance_to(p["p"]) < 42.0:
				invuln = 1.3
				perdre_vie()
		for b in boites.duplicate():
			if pos.distance_to(b) < 34.0:
				boites.erase(b)
				recoltees += 1
				score += 100
				Fx.tintement()
				info("Thés : %d/3" % recoltees)
		if recoltees >= 3:
			terminer(true, score + int(temps * 10.0))
	dessin.queue_redraw()


func _dessiner(d: Node2D) -> void:
	var vapeur := mode == "vapeur"
	var sol := Fx.ARDOISE.lightened(0.12) if vapeur else Color("c98b5b").darkened(0.15)
	d.draw_rect(Rect2(ZONE.position.x - 8, ZONE.position.y - 8, ZONE.size.x + 16, ZONE.size.y + 16), Fx.ARDOISE)
	d.draw_rect(ZONE, sol)
	d.draw_rect(ZONE, Fx.CUIVRE, false, 4.0)
	if vapeur:
		for x in range(100, 1200, 60):
			d.draw_line(Vector2(x, 112), Vector2(x, 678), sol.darkened(0.3), 2.0)
		for j in jets:
			var x: float = j["x"]
			var e := _etat_jet(j)
			d.draw_circle(Vector2(x, 118), 20, Fx.CUIVRE)
			d.draw_circle(Vector2(x, 672), 20, Fx.CUIVRE)
			if e == 1:
				var a := 0.15 + 0.15 * sin(t_global * 20.0)
				d.draw_rect(Rect2(x - 38, 130, 76, 540), Color(Fx.ROUGE, a))
				d.draw_rect(Rect2(x - 38, 130, 76, 540), Fx.ROUGE, false, 2.0)
			elif e == 2:
				d.draw_rect(Rect2(x - 38, 130, 76, 540), Color(Fx.CREME, 0.88))
				for i in 6:
					d.draw_circle(Vector2(x + sin(t_global * 9.0 + i) * 18.0, 150 + fmod(t_global * 400.0 + i * 95.0, 500.0)), 16, Color(Fx.CREME, 0.9))
		var vr := Fx.VERT if temps > 0.0 else Fx.ROUGE
		d.draw_rect(valve, Fx.CUIVRE.darkened(0.3))
		d.draw_circle(valve.get_center(), 42, vr)
		d.draw_circle(valve.get_center(), 42, Fx.CREME, false, 4.0)
		d.draw_line(valve.get_center() + Vector2(-34, 0), valve.get_center() + Vector2(34, 0), Fx.CREME, 6.0)
		d.draw_line(valve.get_center() + Vector2(0, -34), valve.get_center() + Vector2(0, 34), Fx.CREME, 6.0)
		Fx.texte(d, "VALVE", Vector2(valve.position.x - 20, valve.position.y - 12), 22, Fx.CREME, 120)
	else:
		for i in 4:
			d.draw_rect(Rect2(ZONE.position.x, 175.0 + i * 120.0, ZONE.size.x, 50), Color(Fx.BLEU_POSTE, 0.16))
		for b in boites:
			d.draw_rect(Rect2(b.x - 22, b.y - 18, 44, 36), Fx.CUIVRE)
			d.draw_rect(Rect2(b.x - 22, b.y - 18, 44, 10), Fx.CUIVRE.lightened(0.3))
			Fx.texte(d, "THÉ", Vector2(b.x - 22, b.y + 12), 16, Fx.ARDOISE, 44)
		for p in pans:
			var q: Vector2 = p["p"]
			d.draw_circle(q, 28, Fx.ARDOISE.lightened(0.25))
			d.draw_circle(q, 28, Fx.CUIVRE, false, 4.0)
			d.draw_circle(q, 16, Fx.ARDOISE.lightened(0.1))
			d.draw_rect(Rect2(q.x + 26, q.y - 5, 30, 10), Fx.CUIVRE)
	var a2 := 0.35 if invuln > 0.0 and int(t_global * 14.0) % 2 == 0 else 1.0
	Fx.ellipse(d, pos + Vector2(0, 28), 26, 8, Color(0, 0, 0, 0.25))
	Persos.dessiner_perso(d, "joueur", pos + Vector2(0, 34), 1.5, false, int(t_global * 2.0) % 3, a2)
