class_name Interactif
extends Area2D
## Objet avec lequel le joueur interagit en appuyant sur E.
## Sert de « borne » de service : elle lance un minijeu (scene_minijeu)
## ou émet simplement le signal « active » (comportement du projet de départ).

signal active

@export var libelle := "Borne"
@export var nom_affiche := "Épreuve"
@export var scene_minijeu := ""
@export var nom_minijeu := ""
@export var flag := ""
@export var verrouillee := false
@export var msg_verrou := "Parle d'abord au responsable du wagon."

## Vrai quand le joueur est à portée (mis à jour par le joueur).
var proche := false
var t := 0.0


func _ready() -> void:
	add_to_group("interactif")


func _process(delta: float) -> void:
	t += delta
	if visible:
		queue_redraw()


func fait() -> bool:
	return flag != "" and GameState.a_drapeau(flag)


func interagir() -> void:
	if scene_minijeu == "":
		active.emit()
		return
	if verrouillee:
		Fx.erreur()
		Fx.toast(msg_verrou)
		return
	if fait():
		Fx.bip()
		Fx.toast("Épreuve déjà réussie : « " + nom_affiche + " ».")
		return
	var lieu := get_tree().current_scene
	if lieu == null:
		return
	GameState.minijeu_en_cours = nom_minijeu if nom_minijeu != "" else nom_affiche
	GameState.lieu_retour = lieu.scene_file_path
	GameState.retour_nom = str(lieu.get("nom_wagon")) if lieu.get("nom_wagon") != null else ""
	GameState.retour_pos = Vector2.ZERO
	if lieu.get("joueur") != null:
		GameState.retour_pos = lieu.joueur.position
	GameState.retour_valide = true
	Fx.changer_scene(scene_minijeu, nom_affiche)


func set_proche(valeur: bool) -> void:
	proche = valeur
	queue_redraw()


func _draw() -> void:
	# Version vue de dessus (carte) : petit kiosque pixel art.
	var etat := Fx.CUIVRE
	if verrouillee:
		etat = Fx.ARDOISE_CLAIR
	elif fait():
		etat = Fx.VERT
	Fx.ellipse(self, Vector2(0, 24), 34, 12, Color(0, 0, 0, 0.25))
	draw_rect(Rect2(-30, -30, 60, 54), Fx.ARDOISE_CLAIR)
	draw_rect(Rect2(-30, -30, 60, 54), Fx.CUIVRE, false, 3.0)
	draw_rect(Rect2(-22, -22, 44, 28), etat.darkened(0.35))
	draw_rect(Rect2(-22, -22, 44, 28), etat, false, 2.0)
	if fait():
		draw_polyline(PackedVector2Array([Vector2(-10, -9), Vector2(-2, -1), Vector2(12, -18)]), Fx.CREME, 4.0)
	else:
		var p := 0.5 + 0.5 * sin(t * 4.0)
		draw_circle(Vector2(0, -8), 6.0 + p * 2.0, Color(etat, 0.95))
	Fx.texte(self, nom_affiche, Vector2(-90, -44), 18, Fx.CREME, 180)
	if proche:
		draw_circle(Vector2(0, -72), 14, Fx.CREME)
		Fx.texte(self, "E", Vector2(-14, -65), 20, Fx.ARDOISE, 28)
