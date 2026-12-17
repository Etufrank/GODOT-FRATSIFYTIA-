extends Node2D

var t := 0.0


func _ready() -> void:
	var b := Fx.bouton("Jouer")
	b.position = Vector2(480, 440)
	b.pressed.connect(_jouer)
	add_child(b)
	var q := Fx.bouton("Quitter")
	q.position = Vector2(480, 520)
	q.pressed.connect(func() -> void: get_tree().quit())
	add_child(q)
	add_child(Fx.etiquette("ZQSD / Flèches : se déplacer   •   E / Espace / Entrée : interagir   •   Clic gauche : interface et pompe", 20, Fx.CREME, Vector2(0, 664), 1280, HORIZONTAL_ALIGNMENT_CENTER))


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interagir"):
		_jouer()


func _jouer() -> void:
	Fx.clic()
	GameState.reset()
	Fx.changer_scene("res://scenes/WagonRestaurant.tscn", "Wagon-Restaurant")


func _draw() -> void:
	for i in 24:
		draw_rect(Rect2(0, i * 30, 1280, 30), Fx.ARDOISE.lerp(Fx.CUIVRE.darkened(0.5), float(i) / 24.0 * 0.6))
	for i in 9:
		var x := fmod(i * 170.0 + t * (10.0 + i * 2.0), 1500.0) - 100.0
		draw_circle(Vector2(x, 600 + (i % 3) * 30), 70 + (i % 3) * 20, Color(Fx.CREME, 0.1))
	Fx.texte(self, "L'Express des Nuages", Vector2(0, 150), 92, Fx.CREME, 1280)
	Fx.texte(self, "Un train volant, une panne, trois amis à retrouver", Vector2(0, 205), 28, Fx.CUIVRE, 1280)
	Fx.train(self, 280.0, 400.0 + sin(t * 1.5) * 5.0, t)
