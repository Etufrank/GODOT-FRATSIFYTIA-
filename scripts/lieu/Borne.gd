extends StaticBody2D

var nom_affiche := "Minijeu"
var scene_minijeu := ""
var flag := ""
var verrouillee := false
var msg_verrou := "Parle d'abord au responsable du wagon."
var proche := false
var portee := 95.0
var t := 0.0


func _ready() -> void:
	add_to_group("interactif")
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(84, 34)
	cs.shape = r
	cs.position = Vector2(0, 22)
	add_child(cs)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func fait() -> bool:
	return GameState.a_drapeau(flag)


func interagir(j: Variant) -> void:
	if verrouillee:
		Fx.erreur()
		Fx.toast(msg_verrou)
		return
	if fait():
		Fx.bip()
		Fx.toast("Épreuve déjà réussie : « " + nom_affiche + " ».")
		return
	var lieu := get_tree().current_scene
	GameState.retour_lieu = lieu.scene_file_path
	GameState.retour_nom = str(lieu.get("nom_wagon"))
	GameState.retour_pos = j.global_position
	GameState.retour_valide = true
	Fx.changer_scene(scene_minijeu, nom_affiche)


func _draw() -> void:
	var etat := Fx.CUIVRE
	if verrouillee:
		etat = Fx.ARDOISE.lightened(0.35)
	elif fait():
		etat = Fx.VERT
	draw_rect(Rect2(-46, -44, 92, 88), Fx.ARDOISE.lightened(0.08))
	draw_rect(Rect2(-46, -44, 92, 88), Fx.CUIVRE, false, 3.0)
	draw_rect(Rect2(-34, -34, 68, 40), etat.darkened(0.35))
	draw_rect(Rect2(-34, -34, 68, 40), etat, false, 2.0)
	if fait():
		draw_polyline(PackedVector2Array([Vector2(-14, -14), Vector2(-4, -4), Vector2(16, -26)]), Fx.CREME, 5.0)
	elif not verrouillee:
		var p := 0.5 + 0.5 * sin(t * 4.0)
		draw_circle(Vector2(0, -14), 9.0 + p * 3.0, Color(etat, 0.9))
	draw_circle(Vector2(-18, 22), 6, Fx.ROUGE)
	draw_circle(Vector2(0, 22), 6, Fx.CREME)
	draw_circle(Vector2(18, 22), 6, Fx.VERT)
	Fx.texte(self, nom_affiche, Vector2(-90, -56), 18, Fx.CREME, 180)
	if proche:
		draw_circle(Vector2(0, -88), 14, Fx.CREME)
		Fx.texte(self, "E", Vector2(-14, -81), 20, Fx.ARDOISE, 28)
