class_name Pnj
extends Interactif
## Personnage non joueur. Une pression sur E lance son dialogue.
##
## Deux usages :
##   - passager : dialogue_id, puis dialogue_apres quand « drapeau_apres » est posé ;
##   - personnage principal d'un wagon (est_principal) : dialogue_intro,
##     dialogue_apres_a, dialogue_fin selon les drapeaux flag_a et flag_b.

@export var sprite := "pass_suit"
@export var face := 1
@export var dialogue_id := ""
@export var dialogue_apres := ""
@export var drapeau_apres := ""
@export var couleur := Color("e4572e")

@export var est_principal := false
@export var dialogue_intro := ""
@export var dialogue_apres_a := ""
@export var dialogue_fin := ""
@export var flag_a := ""
@export var flag_b := ""

## Vrai quand le personnage a quelque chose de nouveau à dire.
var alerte := false


func _ready() -> void:
	super._ready()
	add_to_group("pnj")
	libelle = nom_affiche


func _process(delta: float) -> void:
	t += delta
	if visible:
		queue_redraw()


func choisir_dialogue() -> String:
	if not est_principal:
		if dialogue_apres != "" and drapeau_apres != "" and GameState.a_drapeau(drapeau_apres):
			return dialogue_apres
		return dialogue_id
	var a := GameState.a_drapeau(flag_a)
	var b := GameState.a_drapeau(flag_b)
	if dialogue_intro != "" and not GameState.a_vu(dialogue_intro):
		return dialogue_intro
	if a and dialogue_apres_a != "" and not GameState.a_vu(dialogue_apres_a):
		return dialogue_apres_a
	if a and b and dialogue_fin != "" and not GameState.a_vu(dialogue_fin):
		return dialogue_fin
	if not (a and b):
		var parent := get_parent()
		if parent != null and str(parent.get("decor")) == "loco":
			var ambiance_id := "w3_gustave_nuit" if GameState.est_nuit() else "w3_gustave_jour"
			if not GameState.a_vu(ambiance_id):
				return ambiance_id
	return ""


func interagir() -> void:
	Fx.bip()
	var id := choisir_dialogue()
	if id == "":
		active.emit()
		return
	await Dialogue.jouer(id)


func _draw() -> void:
	# Version vue de dessus (carte) : personnage debout, nom et invite.
	var bob := sin(t * 3.0) * 1.5
	Fx.ellipse(self, Vector2(0, 26), 28, 10, Color(0, 0, 0, 0.25))
	Persos.dessiner_perso(self, sprite, Vector2(0, 30 + bob), 2.0, face < 0, 0)
	Fx.texte(self, nom_affiche, Vector2(-80, 58), 18, Fx.CREME, 160)
	if alerte:
		var y := -100.0 - absf(sin(t * 4.0)) * 8.0
		draw_circle(Vector2(0, y), 14, Fx.CUIVRE)
		Fx.texte(self, "!", Vector2(-14, y + 8), 24, Fx.ARDOISE, 28)
	if proche:
		draw_circle(Vector2(0, -128), 14, Fx.CREME)
		Fx.texte(self, "E", Vector2(-14, -121), 20, Fx.ARDOISE, 28)
