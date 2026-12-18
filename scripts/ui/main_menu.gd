extends Node2D
## Écran titre : le train au-dessus des nuages et les quatre personnages principaux.

var t := 0.0


func _ready() -> void:
	var b := Fx.bouton("Jouer")
	b.position = Vector2(480, 500)
	b.pressed.connect(_jouer)
	add_child(b)
	var q := Fx.bouton("Quitter")
	q.position = Vector2(480, 580)
	q.pressed.connect(func() -> void: get_tree().quit())
	add_child(q)
	var aide := Fx.etiquette("ZQSD / Flèches : se déplacer   •   E / Espace / Entrée : interagir   •   F : lampe-tempête", 20, Fx.CREME, Vector2(0, 676), 1280, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(aide)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interagir") and not Fx.en_transition:
		_jouer()


func _jouer() -> void:
	if Fx.en_transition:
		return
	Fx.clic()
	GameState.reset()
	Fx.changer_scene("res://scenes/carte.tscn", "L'Express des Nuages")


func _draw() -> void:
	# Ciel du matin
	var haut := Color("5a9fd0")
	var milieu := Color("9fd3e6")
	var bas := Color("ffe2b4")
	for i in 36:
		var f := float(i) / 35.0
		var col := haut.lerp(milieu, f / 0.55) if f < 0.55 else milieu.lerp(bas, (f - 0.55) / 0.45)
		draw_rect(Rect2(0, i * 20.0, 1280, 21.0), col)
	draw_circle(Vector2(1050, 150), 96, Color(1.0, 0.94, 0.74, 0.16))
	draw_circle(Vector2(1050, 150), 68, Color(1.0, 0.94, 0.74, 0.3))
	draw_circle(Vector2(1050, 150), 46, Color(1.0, 0.94, 0.74, 1.0))
	for m in [[-80.0, 330.0, "mtn_a"], [520.0, 320.0, "mtn_b"], [1000.0, 340.0, "mtn_a"]]:
		var tex := Persos.ciel(str(m[2]))
		if tex != null:
			var taille := tex.get_size() * 3.0
			Persos.dessiner_ciel(self, str(m[2]), float(m[0]) + taille.x / 2.0, float(m[1]) + taille.y, 3.0, Color(0.59, 0.75, 0.86, 0.78))
	for i in 5:
		var x := fposmod(i * 330.0 + 80.0 - t * (14.0 + i * 5.0), 1760.0) - 220.0
		var tex := Persos.ciel("cloud_d")
		if tex != null:
			Persos.dessiner_ciel(self, "cloud_d", x, 160.0 + (i % 2) * 80.0 + tex.get_size().y * 2.0, 2.0, Color(1, 0.98, 0.94, 0.9))
	# Mer de nuages
	for i in 9:
		var nom := "cloud_d" if i % 2 == 0 else "cloud_c"
		var tex := Persos.ciel(nom)
		if tex == null:
			continue
		var x := i * 190.0 - 120.0 - fposmod(t * 16.0, 190.0)
		var teinte := Color(1.0, 0.96, 0.9, 1.0) if nom == "cloud_d" else Color(1.0, 0.89, 0.78, 1.0)
		Persos.dessiner_ciel(self, nom, x, 690.0 + (i % 3) * 24.0 + tex.get_size().y * 3.0, 3.0, teinte)
	# Titre
	Fx.texte(self, "L'Express des Nuages", Vector2(0, 150), 96, Fx.CREME, 1280)
	Fx.texte(self, "L'Express des Nuages", Vector2(0, 146), 96, Fx.CUIVRE, 1280)
	Fx.texte(self, "Un train volant, une panne, trois amis à retrouver", Vector2(0, 200), 28, Fx.CREME, 1280)
	# Les quatre personnages principaux, bien distincts
	var equipe := [[340.0, "joueur", "Voyageur"], [540.0, "mireille", "Mireille"], [740.0, "leon", "Léon"], [940.0, "gustave", "Gustave"]]
	for e in equipe:
		var x: float = e[0]
		var bob := sin(t * 2.0 + x * 0.01) * 3.0
		Fx.ellipse(self, Vector2(x, 434), 44, 14, Color(0, 0, 0, 0.2))
		Persos.dessiner_perso(self, str(e[1]), Vector2(x, 436 + bob), 2.8, false, int(t * 2.0 + x * 0.01) % 3)
		Fx.texte(self, str(e[2]), Vector2(x - 80, 474), 22, Fx.CREME, 160)
