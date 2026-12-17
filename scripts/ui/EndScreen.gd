extends Node2D

var t := 0.0


func _ready() -> void:
	GameState.jeu_termine = true
	Fx.succes()
	var b := Fx.bouton("Rejouer")
	b.position = Vector2(300, 600)
	b.pressed.connect(func() -> void:
		GameState.reset()
		Fx.changer_scene("res://scenes/WagonRestaurant.tscn", "Wagon-Restaurant"))
	add_child(b)
	var m := Fx.bouton("Menu")
	m.position = Vector2(660, 600)
	m.pressed.connect(func() -> void: Fx.changer_scene("res://scenes/MainMenu.tscn"))
	add_child(m)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	for i in 24:
		draw_rect(Rect2(0, i * 30, 1280, 30), Fx.ARDOISE.lerp(Fx.CUIVRE, float(i) / 24.0 * 0.55))
	draw_circle(Vector2(640, 440), 150, Color(Fx.CUIVRE, 0.35))
	draw_circle(Vector2(640, 440), 100, Color(Fx.CREME, 0.5))
	Fx.train(self, fmod(t * 60.0, 1900.0) - 600.0, 520.0, t)
	Fx.texte(self, "Le train repart !", Vector2(0, 130), 84, Fx.CREME, 1280)
	Fx.texte(self, "Mireille, Léon et Gustave te remercient. La chaudière ronronne.", Vector2(0, 190), 28, Fx.CUIVRE, 1280)
	if GameState.sans_echec:
		var c := Vector2(640, 300)
		var pts := PackedVector2Array()
		for i in 10:
			var r := 46.0 if i % 2 == 0 else 20.0
			var a := -PI / 2 + i * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, Fx.CUIVRE)
		Fx.texte(self, "Équipage parfait : aucune épreuve ratée !", Vector2(0, 375), 30, Fx.VERT.lightened(0.3), 1280)
	else:
		Fx.texte(self, "Voyage terminé. Vise le sans-faute pour la variante bonus !", Vector2(0, 340), 28, Fx.CREME, 1280)
