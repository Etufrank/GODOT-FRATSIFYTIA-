extends Node2D

var drapeaux_requis: Array = []
var objet_requis := ""
var destination := ""
var nom_destination := ""
var msg_drapeaux := "Les épreuves de ce wagon ne sont pas terminées."
var msg_objet := "Il te manque un objet pour ouvrir cette porte."
var proche := false
var portee := 125.0
var t := 0.0


func _ready() -> void:
	add_to_group("interactif")


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func raison_verrou() -> String:
	for f in drapeaux_requis:
		if not GameState.a_drapeau(str(f)):
			return msg_drapeaux
	if objet_requis != "" and not GameState.a_objet(objet_requis):
		return msg_objet
	return ""


func verrouillee() -> bool:
	return raison_verrou() != ""


func interagir(_j: Variant) -> void:
	var r := raison_verrou()
	if r != "":
		Fx.erreur()
		Fx.toast("Porte verrouillée. " + r)
		return
	GameState.retour_valide = false
	GameState.appliquer_drapeau("ouvert_" + destination)
	Fx.changer_scene("res://scenes/Carte.tscn", "Carte du train")


func _draw() -> void:
	var ouvert := not verrouillee()
	draw_rect(Rect2(-34, -80, 68, 150), Fx.ARDOISE.lightened(0.05))
	draw_rect(Rect2(-28, -74, 56, 144), Fx.CUIVRE.darkened(0.2))
	draw_rect(Rect2(-18, -58, 36, 40), Fx.BLEU_POSTE.lerp(Fx.CREME, 0.45))
	draw_circle(Vector2(14, 20), 5, Fx.CREME)
	var lampe := Fx.VERT if ouvert else Fx.ROUGE
	draw_circle(Vector2(0, -92), 9, lampe)
	if ouvert:
		draw_circle(Vector2(0, -92), 15.0 + sin(t * 5.0) * 3.0, Color(lampe, 0.3))
	Fx.texte(self, nom_destination, Vector2(-70, 92), 18, Fx.CREME, 140)
	if proche:
		draw_circle(Vector2(-60, -10), 14, Fx.CREME)
		Fx.texte(self, "E", Vector2(-74, -3), 20, Fx.ARDOISE, 28)
