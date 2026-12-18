class_name VueCarte
extends Node2D
## Fond de la carte du train : le convoi vu de côté, sur son viaduc, au-dessus des nuages.
## Dessiné en 2D (Node2D + _draw) avec les sprites pixel art du projet.
##
## Disposition (repère écran 1280 × 720) :
##   - locomotive à gauche (x 30..200), puis les trois wagons centrés sur 285, 640, 995 ;
##   - roues posées sur le rail (y = 458) ;
##   - passerelle de bois devant le train (y 536..622) où marchent le joueur et l'équipage.

const RAIL_Y := 458.0
const WAGON_W := 160.0
const WAGON_H := 136.0
const WAGON_Y := 300.0
const CENTRES := [285.0, 640.0, 995.0]
const QUAI_Y := 536.0
const QUAI_H := 86.0

var t := 0.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var nuit := GameState.intensite_nuit()
	_dessiner_ciel(nuit)
	_dessiner_viaduc()
	_dessiner_train()
	_dessiner_quai()
	_dessiner_equipage()
	if nuit > 0.02:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.1, 0.14, 0.3, 0.2 * nuit))


func _dessiner_ciel(nuit: float) -> void:
	var haut := Color("60aad6").lerp(Color("121a3a"), nuit)
	var milieu := Color("a8d8e8").lerp(Color("283460"), nuit)
	var bas := Color("ffe4b8").lerp(Color("565482"), nuit)
	var bandes := 60
	for i in bandes:
		var f := float(i) / float(bandes - 1)
		var col := haut.lerp(milieu, f / 0.55) if f < 0.55 else milieu.lerp(bas, (f - 0.55) / 0.45)
		draw_rect(Rect2(0, i * 720.0 / bandes, 1280, 720.0 / bandes + 1.0), col)
	if nuit < 0.6:
		var sy := 110.0 + nuit * 150.0
		draw_circle(Vector2(1050, sy), 86, Color(1.0, 0.94, 0.74, 0.16))
		draw_circle(Vector2(1050, sy), 62, Color(1.0, 0.94, 0.74, 0.3))
		draw_circle(Vector2(1050, sy), 44, Color(1.0, 0.94, 0.74, 1.0))
	else:
		draw_circle(Vector2(1100, 110), 34, Color("faf4d6"))
		draw_circle(Vector2(1114, 100), 34, Color("182246"))
		for i in 36:
			var x := fposmod(i * 193.0 + 31.0, 1280.0)
			var y := fposmod(i * 89.0 + 17.0, 320.0)
			draw_rect(Rect2(x, y, 2, 2), Color(1.0, 0.98, 0.9, 0.8))
	for m in [[-60.0, 300.0, "mtn_a"], [480.0, 280.0, "mtn_b"], [980.0, 310.0, "mtn_a"]]:
		var tex := Persos.ciel(str(m[2]))
		if tex != null:
			var taille := tex.get_size() * 3.0
			Persos.dessiner_ciel(self, str(m[2]), float(m[0]) + taille.x / 2.0, float(m[1]) + taille.y, 3.0, Color(0.59, 0.75, 0.86, 0.8))
	for i in 4:
		var x := fposmod(i * 420.0 + 100.0 - t * (12.0 + i * 5.0), 1700.0) - 200.0
		var tex := Persos.ciel("cloud_d")
		if tex != null:
			Persos.dessiner_ciel(self, "cloud_d", x, 130.0 + (i % 2) * 80.0 + tex.get_size().y * 2.0, 2.0, Color(1, 0.98, 0.94, 0.92))
	for i in 9:
		var nom := "cloud_d" if i % 2 == 0 else "cloud_c"
		var tex := Persos.ciel(nom)
		if tex == null:
			continue
		var x := i * 190.0 - 120.0 - fposmod(t * 12.0, 190.0)
		var teinte := Color(1.0, 0.96, 0.9, 1.0) if nom == "cloud_d" else Color(1.0, 0.89, 0.78, 1.0)
		Persos.dessiner_ciel(self, nom, x, 690.0 + (i % 3) * 24.0 + tex.get_size().y * 3.0, 3.0, teinte)


func _dessiner_viaduc() -> void:
	# Piles et arches (derrière le tablier)
	for i in 5:
		var x := 60.0 + i * 290.0
		draw_rect(Rect2(x - 22, 504, 44, 220), Color("70564c"))
		draw_rect(Rect2(x - 22, 504, 10, 220), Color("8e6e60"))
		draw_arc(Vector2(x + 145, 664), 110, PI, TAU, 28, Color("70564c"), 16.0)
	# Tablier du viaduc et voie ferrée
	draw_rect(Rect2(0, 468, 1280, 30), Color("7e6256"))
	draw_rect(Rect2(0, 490, 1280, 14), Color("624a42"))
	draw_rect(Rect2(0, 468, 1280, 4), Color("f0c882"))
	for i in 48:
		var x := fposmod(i * 36.0 - t * 40.0, 1728.0) - 40.0
		draw_rect(Rect2(x, 462, 18, 10), Color("60423a"))
	draw_rect(Rect2(0, RAIL_Y, 1280, 5), Color("d6dae4"))


func _dessiner_quai() -> void:
	# Passerelle de bois devant le train : le sol où marchent le joueur et l'équipage.
	draw_rect(Rect2(0, QUAI_Y, 1280, QUAI_H), Color("8a5a3c"))
	draw_rect(Rect2(0, QUAI_Y, 1280, 10), Color("c98b5b"))
	draw_rect(Rect2(0, QUAI_Y, 1280, 3), Color("f0c882"))
	for i in 21:
		var x := i * 64.0 + 22.0
		draw_line(Vector2(x, QUAI_Y + 10), Vector2(x, QUAI_Y + QUAI_H), Color(0.2, 0.12, 0.1, 0.22), 2.0)
	draw_rect(Rect2(0, QUAI_Y + QUAI_H - 6, 1280, 10), Color("3a2832"))
	# Poteaux de soutien sous la passerelle
	for i in 5:
		var x := 110.0 + i * 270.0
		draw_rect(Rect2(x - 8, QUAI_Y + QUAI_H, 16, 720.0 - QUAI_Y - QUAI_H), Color("624a42"))


func _dessiner_train() -> void:
	# Locomotive (à gauche, tournée vers la gauche) puis trois wagons.
	_dessiner_loco(144.0, WAGON_Y - 2.0)
	var styles := [["restaurant", Color("ac483c"), Color("462a26")], ["poste", Color("38648e"), Color("1f3954")], ["loco", Color("704a38"), Color("3c2830")]]
	for i in 3:
		_dessiner_wagon(float(CENTRES[i]) - WAGON_W / 2.0, WAGON_Y, WAGON_W, styles[i][1], styles[i][2], str(styles[i][0]))


func _dessiner_wagon(x: float, y: float, w: float, col: Color, toit: Color, style: String) -> void:
	var h := WAGON_H
	# Châssis et roues (roues posées sur le rail)
	draw_rect(Rect2(x - 6, y + h - 8, w + 12, 14), Color("3a2832"))
	for wx in [x + 36.0, x + w - 36.0]:
		draw_circle(Vector2(wx, y + h + 2), 20, Color("2e2434"))
		draw_arc(Vector2(wx, y + h + 2), 20, 0, TAU, 24, Color("e6be78"), 3.0)
		draw_circle(Vector2(wx, y + h + 2), 6, Color("e6be78"))
	# Caisse
	draw_rect(Rect2(x, y, w, h), col)
	draw_rect(Rect2(x, y, w, h), toit, false, 4.0)
	draw_rect(Rect2(x, y + h - 42, w, 42), Color(col.r * 0.62 + 0.05, col.g * 0.62 + 0.04, col.b * 0.62 + 0.04))
	draw_rect(Rect2(x, y + h - 44, w, 5), Color("f0c882"))
	# Toit
	draw_rect(Rect2(x - 8, y - 14, w + 16, 16), toit)
	draw_rect(Rect2(x - 8, y - 14, w + 16, 4), Color("e6aa5a"))
	# Fenêtres
	for i in 3:
		var wx := x + 16.0 + i * 36.0
		draw_rect(Rect2(wx, y + 26, 28, 42), Color("f0c882"))
		draw_rect(Rect2(wx + 3, y + 29, 22, 36), Color("bfe6f2").lerp(Color("ffd08a"), GameState.intensite_nuit() * 0.8))
		draw_rect(Rect2(wx + 13, y + 29, 2, 36), Color("f0c882"))
	# Porte (côté droit du wagon)
	var dx := x + w - 42.0
	draw_rect(Rect2(dx, y + 40, 30, h - 40), Color(col.r * 0.5, col.g * 0.5, col.b * 0.5))
	draw_rect(Rect2(dx, y + 40, 30, h - 40), Color("f0c882"), false, 3.0)
	draw_circle(Vector2(dx + 22, y + 86), 3, Color("fff1d6"))
	# Enseigne du wagon
	var noms := {"restaurant": "RESTO", "poste": "POSTE", "loco": "LOCO"}
	var sx := x + w / 2.0
	draw_rect(Rect2(sx - 36, y - 42, 72, 24), Color("2e2438"))
	draw_rect(Rect2(sx - 36, y - 42, 72, 24), Color("f0c882"), false, 2.0)
	Fx.texte(self, str(noms.get(style, "")), Vector2(sx - 36, y - 23), 18, Color("fff1d6"), 72)


func _dessiner_loco(xcab: float, y: float) -> void:
	# Locomotive tournée vers la gauche : cabine à droite (x 144..200), chaudière à gauche.
	var h := 140.0
	var bas := y + h
	# Roues (posées sur le rail)
	for wx in [xcab - 68.0, xcab - 24.0, xcab + 24.0]:
		draw_circle(Vector2(wx, bas - 2), 22, Color("2e2434"))
		draw_arc(Vector2(wx, bas - 2), 22, 0, TAU, 24, Color("e6be78"), 3.0)
		draw_circle(Vector2(wx, bas - 2), 7, Color("e6be78"))
	# Chaudière
	draw_rect(Rect2(xcab - 86, y + 48, 96, h - 48), Color("c96a34"))
	draw_rect(Rect2(xcab - 86, y + 48, 96, h - 48), Color("462a26"), false, 4.0)
	draw_rect(Rect2(xcab - 86, y + 96, 96, 36), Color("7e4224"))
	draw_rect(Rect2(xcab - 86, y + 70, 96, 5), Color("f0c882"))
	# Cabine
	draw_rect(Rect2(xcab, y + 6, 56, h - 6), Color("8a4a2a"))
	draw_rect(Rect2(xcab, y + 6, 56, h - 6), Color("462a26"), false, 4.0)
	draw_rect(Rect2(xcab - 6, y - 4, 68, 12), Color("462a26"))
	draw_rect(Rect2(xcab - 6, y - 4, 68, 3), Color("e6aa5a"))
	draw_rect(Rect2(xcab + 11, y + 24, 34, 34), Color("f0c882"))
	draw_rect(Rect2(xcab + 14, y + 27, 28, 28), Color("bfe6f2").lerp(Color("ffd08a"), GameState.intensite_nuit() * 0.8))
	# Cheminée, dôme et phare
	draw_rect(Rect2(xcab - 98, y + 8, 26, 42), Color("462a26"))
	draw_rect(Rect2(xcab - 104, y, 38, 12), Color("f08a4b"))
	draw_circle(Vector2(xcab - 62, y + 40), 15, Color("462a26"))
	draw_circle(Vector2(xcab - 62, y + 40), 6, Color("e6be78"))
	draw_circle(Vector2(xcab - 92, y + 82), 9, Color("ffe9a8"))
	# Fumée
	for i in 5:
		var k := fposmod(t * 0.5 + i * 0.2, 1.0)
		draw_circle(Vector2(xcab - 88 - k * 60.0 + sin(k * 6.0 + i) * 8.0, y - k * 80.0), 10 + k * 20, Color(1.0, 0.96, 0.9, 0.45 * (1.0 - k)))


func _dessiner_equipage() -> void:
	# Les trois membres d'équipage saluent depuis la passerelle, un peu à gauche de leur wagon
	# (le joueur arrive au centre du wagon et ne doit pas se superposer à eux).
	var persos := [[210.0, "mireille"], [565.0, "leon"], [920.0, "gustave"]]
	for p in persos:
		var x: float = p[0]
		Fx.ellipse(self, Vector2(x, 618), 36, 11, Color(0, 0, 0, 0.25))
		Persos.dessiner_perso(self, str(p[1]), Vector2(x, 620), 2.0, false, int(t * 2.0) % 3)
