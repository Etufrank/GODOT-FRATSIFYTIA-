extends StaticBody2D

signal interagi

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
	var manteau := Fx.ROUGE
	if nom == "Léon":
		manteau = Fx.BLEU_POSTE.darkened(0.25)
	elif nom == "Gustave":
		manteau = Fx.CUIVRE.darkened(0.5)
	draw_rect(Rect2(-17, 22, 34, 7), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(-15, -8 + b, 30, 32), manteau)
	draw_circle(Vector2(0, -20 + b), 13, Fx.CREME)
	draw_circle(Vector2(-4, -20 + b), 2, Fx.ARDOISE)
	draw_circle(Vector2(4, -20 + b), 2, Fx.ARDOISE)
	match nom:
		"Mireille":
			draw_rect(Rect2(-9, 6 + b, 18, 18), Fx.CREME)
			draw_rect(Rect2(-13, -46 + b, 26, 18), Fx.CREME)
			draw_circle(Vector2(-8, -48 + b), 9, Fx.CREME)
			draw_circle(Vector2(8, -48 + b), 9, Fx.CREME)
			draw_circle(Vector2(0, -52 + b), 9, Fx.CREME)
		"Léon":
			draw_arc(Vector2(-6, -20 + b), 7.0, 0.0, TAU, 16, Fx.ARDOISE, 2.5)
			draw_arc(Vector2(6, -20 + b), 7.0, 0.0, TAU, 16, Fx.ARDOISE, 2.5)
			draw_rect(Rect2(-13, -34 + b, 26, 8), Fx.ARDOISE.lightened(0.25))
			draw_rect(Rect2(14, 2 + b, 12, 16), Fx.CREME)
		"Gustave":
			draw_rect(Rect2(-14, -33 + b, 28, 10), Fx.CUIVRE)
			draw_circle(Vector2(-6, -36 + b), 6, Fx.CREME)
			draw_circle(Vector2(6, -36 + b), 6, Fx.CREME)
			draw_rect(Rect2(-10, -14 + b, 20, 5), Fx.ARDOISE.lightened(0.3))
	Fx.texte(self, nom, Vector2(-60, 46), 18, Fx.CREME, 120)
	if alerte:
		var y := -70.0 - absf(sin(t * 4.0)) * 8.0
		draw_circle(Vector2(0, y), 13, Fx.CUIVRE)
		Fx.texte(self, "!", Vector2(-13, y + 8), 22, Fx.ARDOISE, 26)
	if proche:
		draw_circle(Vector2(0, -98), 14, Fx.CREME)
		Fx.texte(self, "E", Vector2(-14, -91), 20, Fx.ARDOISE, 28)
