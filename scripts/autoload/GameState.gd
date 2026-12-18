extends Node

const FLAGS: Array[String] = [
	"minijeu_tri_couverts_reussi", "minijeu_sauvetage_thes_reussi",
	"minijeu_tri_courrier_reussi", "minijeu_course_pigeons_reussi",
	"minijeu_pompe_pression_reussi", "minijeu_esquive_vapeur_reussi",
	"chaudiere_reparee", "jeu_termine", "sans_echec",
]

var minijeu_tri_couverts_reussi := false
var minijeu_sauvetage_thes_reussi := false
var minijeu_tri_courrier_reussi := false
var minijeu_course_pigeons_reussi := false
var minijeu_pompe_pression_reussi := false
var minijeu_esquive_vapeur_reussi := false
var chaudiere_reparee := false
var jeu_termine := false
var sans_echec := true

var cle_wagon_poste := false
var manuel_mecanicien := false
var inventaire: Array[String] = []

var etapes: Dictionary = {}
var dialogue_actif := false
var dialogue_ferme_frame := -1

const AVANCEMENT_HEURE_PAR_EPREUVE := 1.5 / 24.0
var heure_jour := 0.5

var retour_lieu := ""
var retour_nom := ""
var retour_pos := Vector2.ZERO
var retour_valide := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_creer_actions()


func avancer_heure_apres_epreuve() -> void:
	heure_jour = fposmod(heure_jour + AVANCEMENT_HEURE_PAR_EPREUVE, 1.0)


func intensite_nuit() -> float:
	return (1.0 - cos(TAU * (heure_jour - 0.5))) * 0.5


func est_nuit() -> bool:
	return intensite_nuit() >= 0.55


func periode_jour() -> String:
	var nuit := intensite_nuit()
	if nuit >= 0.55:
		return "Nuit"
	if nuit >= 0.12:
		return "Crépuscule"
	return "Jour"


func heure_affichee() -> String:
	return "%02d h" % int(floor(heure_jour * 24.0))


func _creer_actions() -> void:
	var defs := {
		"gauche": [KEY_LEFT, KEY_Q, KEY_A],
		"droite": [KEY_RIGHT, KEY_D],
		"haut": [KEY_UP, KEY_Z, KEY_W],
		"bas": [KEY_DOWN, KEY_S],
		"interagir": [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER],
		"saut": [KEY_SPACE, KEY_UP, KEY_Z, KEY_W],
		"lampe": [KEY_F],
	}
	for action in defs:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in defs[action]:
			var ev := InputEventKey.new()
			ev.keycode = k
			InputMap.action_add_event(action, ev)


func appliquer_drapeau(nom: String, valeur: bool = true) -> void:
	if nom in FLAGS:
		set(nom, valeur)
	else:
		etapes[nom] = valeur


func a_drapeau(nom: String) -> bool:
	if nom in FLAGS:
		return bool(get(nom))
	return bool(etapes.get(nom, false))


func a_vu(id_dialogue: String) -> bool:
	return bool(etapes.get("vu_" + id_dialogue, false))


func ajouter_objet(objet: String) -> void:
	if objet in inventaire:
		return
	inventaire.append(objet)
	if objet == "cle_wagon_poste":
		cle_wagon_poste = true
	elif objet == "manuel_mecanicien":
		manuel_mecanicien = true
	Fx.objet_obtenu(objet)


func a_objet(objet: String) -> bool:
	return objet in inventaire


func reset() -> void:
	for f in FLAGS:
		set(f, false)
	heure_jour = 0.5
	sans_echec = true
	cle_wagon_poste = false
	manuel_mecanicien = false
	inventaire.clear()
	etapes.clear()
	dialogue_actif = false
	retour_lieu = ""
	retour_nom = ""
	retour_valide = false
