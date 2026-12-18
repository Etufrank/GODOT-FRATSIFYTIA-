extends Node
## État global du jeu (autoload « GameState »).
## Fusionne l'état du projet de départ (drapeaux, objets, résultats des minijeux)
## et les mécaniques de L'Express des Nuages (heure du jour, lampe, retour de lieu).
## Définit aussi les touches du jeu (voir _creer_actions).

signal drapeau_pose(nom: String)
signal objet_ajoute(nom: String)

## Drapeaux « importants » connus (les autres sont stockés dans le dictionnaire).
const FLAGS: Array[String] = [
	"minijeu_tri_couverts_reussi", "minijeu_sauvetage_thes_reussi",
	"minijeu_tri_courrier_reussi", "minijeu_course_pigeons_reussi",
	"minijeu_pompe_pression_reussi", "minijeu_esquive_vapeur_reussi",
	"chaudiere_reparee", "jeu_termine",
]

## Drapeaux : petites informations vrai/faux (ex. "vu_carte_intro").
var drapeaux: Dictionary = {}
## Objets collectés, dans l'ordre d'obtention.
var inventaire: Array[String] = []
## Résultats des minijeux : nom -> { "reussi": bool, "score": int }
var minijeux: Dictionary = {}

## Repère (Marker2D) où le joueur apparaît dans la prochaine scène.
var point_arrivee := ""
## Scène à rejoindre à la fin d'un minijeu.
var lieu_retour := ""
## Nom du minijeu en cours (fixé par le lieu ou la borne avant le lancement).
var minijeu_en_cours := ""

## Heure du jour : 0.5 = midi, 0.75 = crépuscule, 0.0 = minuit.
const AVANCEMENT_HEURE_PAR_EPREUVE := 1.5 / 24.0
var heure_jour := 0.5
## Faux dès qu'une épreuve est ratée (variante bonus de fin).
var sans_echec := true

## Vrai pendant qu'un dialogue est affiché : le joueur ne peut pas bouger.
var dialogue_actif := false
var dialogue_ferme_frame := -1

## Retour dans un lieu après un minijeu (position du joueur mémorisée).
var retour_lieu := ""
var retour_nom := ""
var retour_pos := Vector2.ZERO
var retour_valide := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_creer_actions()


# --- Drapeaux ---------------------------------------------------------------

func poser_drapeau(nom: String, valeur: bool = true) -> void:
	if nom == "sans_echec":
		sans_echec = valeur
	else:
		drapeaux[nom] = valeur
	drapeau_pose.emit(nom)


func a_drapeau(nom: String) -> bool:
	if nom == "sans_echec":
		return sans_echec
	return bool(drapeaux.get(nom, false))


## Alias de poser_drapeau (nom utilisé par les dialogues et les minijeux).
func appliquer_drapeau(nom: String, valeur: bool = true) -> void:
	poser_drapeau(nom, valeur)


func a_vu(id_dialogue: String) -> bool:
	return bool(drapeaux.get("vu_" + id_dialogue, false))


# --- Objets -----------------------------------------------------------------

func ajouter_objet(nom: String) -> void:
	if nom in inventaire:
		return
	inventaire.append(nom)
	objet_ajoute.emit(nom)
	if has_node("/root/Fx"):
		Fx.objet_obtenu(nom)


func a_objet(nom: String) -> bool:
	return nom in inventaire


# --- Minijeux ---------------------------------------------------------------

## Appelée par un minijeu à sa fin. Pose aussi le drapeau
## "minijeu_<nom>_reussi" quand le défi est réussi et fait avancer l'heure.
func enregistrer_minijeu(nom: String, reussi: bool, score: int) -> void:
	var deja_reussi := minijeu_reussi(nom)
	minijeux[nom] = {"reussi": reussi or deja_reussi, "score": score}
	if reussi:
		if not deja_reussi:
			avancer_heure_apres_epreuve()
		poser_drapeau(drapeau_minijeu(nom))
	else:
		sans_echec = false


func minijeu_tente(nom: String) -> bool:
	return minijeux.has(nom)


func minijeu_reussi(nom: String) -> bool:
	if not minijeux.has(nom):
		return false
	return minijeux[nom]["reussi"]


func drapeau_minijeu(nom: String) -> String:
	return "minijeu_" + nom + "_reussi"


# --- Cycle du jour ----------------------------------------------------------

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


# --- Divers -----------------------------------------------------------------

func reinitialiser() -> void:
	drapeaux.clear()
	inventaire.clear()
	minijeux.clear()
	point_arrivee = ""
	lieu_retour = ""
	minijeu_en_cours = ""
	heure_jour = 0.5
	sans_echec = true
	dialogue_actif = false
	dialogue_ferme_frame = -1
	retour_lieu = ""
	retour_nom = ""
	retour_pos = Vector2.ZERO
	retour_valide = false


## Alias de reinitialiser (nom utilisé par les écrans de fin).
func reset() -> void:
	reinitialiser()


## Définit les touches par code : flèches, ZQSD/WASD (position physique des
## touches, donc valable en AZERTY et en QWERTY), E / Espace / Entrée, F.
func _creer_actions() -> void:
	var touches := {
		"haut": [KEY_UP, KEY_W],
		"bas": [KEY_DOWN, KEY_S],
		"gauche": [KEY_LEFT, KEY_A],
		"droite": [KEY_RIGHT, KEY_D],
		"interagir": [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER],
		"saut": [KEY_SPACE, KEY_UP, KEY_W],
		"lampe": [KEY_F],
	}
	for action in touches:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in touches[action]:
			var evenement := InputEventKey.new()
			evenement.physical_keycode = code as Key
			InputMap.action_add_event(action, evenement)
