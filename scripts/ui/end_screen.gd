extends Node2D
## Écran de fin : le train repart, l'équipage remercie le joueur.

var t := 0.0


func _ready() -> void:
	GameState.poser_drapeau("jeu_termine")
	Fx.succes()
	var b := Fx.bouton("Rejouer")
	b.position = Vector2(300, 620)
	b.pressed.connect(func() -> void:
		GameState.reset()
		Fx.changer_scene("res://scenes/carte.tscn", "L'Express des Nuages"))
	add_child(b)
	var m := Fx.bouton("Menu")
	m.position = Vector2(660, 620)
	m.pressed.connect(func() -> void: Fx.changer_scene("res://scenes/MainMenu.tscn"))
	add_child(m)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	# Ciel du soir
	var haut := Color("3a4a86")
	var milieu := Color("e0866a")
	var bas := Color("ffc078")
	for i in 36:
		var f := float(i) / 35.0
		var col := haut.lerp(milieu, f / 0.6) if f < 0.6 else milieu.lerp(bas, (f - 0.6) / 0.4)
		draw_rect(Rect2(0, i * 20.0, 1280, 21.0), col)
	draw_circle(Vector2(980, 330), 110, Color(1.0, 0.9, 0.7, 0.2))
	draw_circle(Vector2(980, 330), 70, Color(1.0, 0.92, 0.74, 1.0))
	for m in [[-80.0, 420.0, "mtn_a"], [480.0, 400.0, "mtn_b"], [960.0, 430.0, "mtn_a"]]:
		var tex := Persos.ciel(str(m[2]))
		if tex != null:
			var taille := tex.get_size() * 3.0
			Persos.dessiner_ciel(self, str(m[2]), float(m[0]) + taille.x / 2.0, float(m[1]) + taille.y, 3.0, Color(0.45, 0.5, 0.72, 0.85))
	for i in 9:
		var nom := "cloud_d" if i % 2 == 0 else "cloud_c"
		var tex := Persos.ciel(nom)
		if tex == null:
			continue
		var x := fposmod(i * 190.0 - t * 26.0, 1700.0) - 120.0
		Persos.dessiner_ciel(self, nom, x, 690.0 + (i % 3) * 24.0 + tex.get_size().y * 3.0, 3.0, Color(1.0, 0.92, 0.82, 1.0))
	# Le train s'éloigne
	_dessiner_train(fposmod(t * 55.0, 1900.0) - 500.0, 430.0 + sin(t * 1.6) * 4.0)
	# Texte
	Fx.texte(self, "Le train repart !", Vector2(0, 126), 88, Fx.CREME, 1280)
	Fx.texte(self, "Mireille, Léon et Gustave te remercient. La chaudière ronronne.", Vector2(0, 186), 28, Fx.CREME, 1280)
	if GameState.sans_echec:
		var c := Vector2(640, 268)
		var pts := PackedVector2Array()
		for i in 10:
			var r := 44.0 if i % 2 == 0 else 20.0
			var a := -PI / 2 + i * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, Fx.CUIVRE)
		Fx.texte(self, "Équipage parfait : aucune épreuve ratée !", Vector2(0, 352), 30, Fx.VERT.lightened(0.3), 1280)
	else:
		Fx.texte(self, "Voyage terminé. Vise le sans-faute pour la variante bonus !", Vector2(0, 330), 28, Fx.CREME, 1280)
	# L'équipage
	var equipe := [[170.0, "joueur"], [320.0, "mireille"], [470.0, "leon"], [620.0, "gustave"]]
	for e in equipe:
		var x: float = e[0]
		Fx.ellipse(self, Vector2(x, 560), 40, 12, Color(0, 0, 0, 0.22))
		Persos.dessiner_perso(self, str(e[1]), Vector2(x, 562), 2.2, false, int(t * 2.0) % 3)


func _dessiner_train(x: float, y: float) -> void:
	# Petite silhouette du train (locomotive + trois wagons)
	draw_rect(Rect2(x, y - 70, 150, 70), Color("ac483c"))
	draw_rect(Rect2(x - 6, y - 82, 162, 14), Color("462a26"))
	for i in 3:
		draw_rect(Rect2(x + 16 + i * 42, y - 56, 30, 30), Color("ffe9a8"))
	draw_rect(Rect2(x + 150, y - 90, 60, 90), Color("c96a34"))
	draw_rect(Rect2(x + 190, y - 120, 24, 40), Color("462a26"))
	draw_circle(Vector2(x + 205, y - 66), 10, Color("ffe9a8"))
	for wx in [x + 30.0, x + 120.0, x + 175.0]:
		draw_circle(Vector2(wx, y + 4), 16, Color("2e2434"))
	for i in 4:
		var k := fposmod(t * 0.6 + i * 0.25, 1.0)
		draw_circle(Vector2(x + 202 + k * 40.0, y - 122 - k * 50.0), 10 + k * 18, Color(1.0, 0.96, 0.9, 0.4 * (1.0 - k)))
