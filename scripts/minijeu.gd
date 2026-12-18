class_name Minijeu
extends Node2D
## Classe de base de tous les minijeux.
##
## Contrat : un minijeu est une scène autonome qui hérite de cette classe et
## appelle terminer(reussi, score) quand la partie est finie.
## Le reste (enregistrement du résultat, écran de fin, retour au lieu) est géré ici.
##
## Pour tester un minijeu seul : ouvrez sa scène et lancez-la avec F6.

signal fini(reussi: bool, score: int)

## Nom utilisé si aucun lieu n'a fixé GameState.minijeu_en_cours (test seul).
@export var nom_minijeu := "minijeu"

var _termine := false


func terminer(reussi: bool, score: int) -> void:
	if _termine:
		return
	_termine = true
	var nom := GameState.minijeu_en_cours
	if nom == "":
		nom = nom_minijeu
	GameState.enregistrer_minijeu(nom, reussi, score)
	fini.emit(reussi, score)
	_afficher_resultat(reussi, score)
	await get_tree().create_timer(2.1).timeout
	retour()


func retour() -> void:
	GameState.minijeu_en_cours = ""
	var cible := GameState.lieu_retour if GameState.lieu_retour != "" else "res://scenes/MainMenu.tscn"
	Fx.changer_scene(cible, GameState.retour_nom)


func _afficher_resultat(reussi: bool, score: int) -> void:
	var couche := CanvasLayer.new()
	couche.layer = 20
	add_child(couche)
	var fond := ColorRect.new()
	fond.color = Color(0.08, 0.06, 0.13, 0.72)
	fond.size = Vector2(1280, 720)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	couche.add_child(fond)
	var accent := Fx.VERT if reussi else Fx.ROUGE
	var panneau := Fx.panneau(Vector2(330, 210), Vector2(620, 300), Color(Fx.ARDOISE, 0.97), accent, 20, 4)
	couche.add_child(panneau)
	couche.add_child(Fx.etiquette("DÉFI RÉUSSI !" if reussi else "DÉFI RATÉ…", 56, accent, Vector2(330, 242), 620, HORIZONTAL_ALIGNMENT_CENTER))
	couche.add_child(Fx.etiquette("Score : %d" % score, 34, Fx.CREME, Vector2(330, 332), 620, HORIZONTAL_ALIGNMENT_CENTER))
	couche.add_child(Fx.etiquette("L'heure avance !" if reussi else "Tu pourras retenter l'épreuve à la borne.", 22, Fx.CREME, Vector2(330, 404), 620, HORIZONTAL_ALIGNMENT_CENTER))
	panneau.pivot_offset = panneau.size / 2.0
	panneau.scale = Vector2(0.7, 0.7)
	panneau.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panneau, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panneau, "modulate:a", 1.0, 0.2)
	if reussi:
		Fx.succes()
	else:
		Fx.echec()
