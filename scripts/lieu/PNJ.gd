extends StaticBody2D

signal interagi

const PERSOS = preload("res://scripts/Persos.gd")

var nom := "PNJ"
var alerte := false
var proche := false
var portee := 105.0
var t := 0.0


func _ready() -> void:
	add_to_group("interactif")
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(40, 24)
	cs.shape = r
	cs.position = Vector2(0, 16)
	add_child(cs)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func interagir(_j: Variant) -> void:
	Fx.bip()
	interagi.emit()


func _draw() -> void:
	var b := sin(t * 3.0) * 1.5
	PERSOS.dessiner(self, nom, b)
	Fx.texte(self, nom, Vector2(-60, 46), 18, Fx.CREME, 120)
	if alerte:
		var y := -70.0 - absf(sin(t * 4.0)) * 8.0
		draw_circle(Vector2(0, y), 13, Fx.CUIVRE)
		Fx.texte(self, "!", Vector2(-13, y + 8), 22, Fx.ARDOISE, 26)
	if proche:
		draw_circle(Vector2(0, -98), 14, Fx.CREME)
		Fx.texte(self, "E", Vector2(-14, -91), 20, Fx.ARDOISE, 28)
