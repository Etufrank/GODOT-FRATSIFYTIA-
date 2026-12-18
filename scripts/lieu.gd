class_name Lieu
extends Node2D
## Scène de base d'un lieu : un écran fixe de 1280 x 720.
## Utilisée par la carte du train et par les trois wagons.
##
## Le script gère :
##   - les murs autour de l'écran (et les meubles pour les wagons) ;
##   - le placement du joueur sur le bon repère à l'arrivée ;
##   - le dialogue d'arrivée (joué une seule fois) ;
##   - le lancement automatique du minijeu à la première arrivée (minijeu_scene) ;
##   - la vue isométrique des wagons (VueIso) ou la vue de la carte (VueCarte) ;
##   - une barre d'information (titre, objectif, heure, objets).

const VUE_ISO = preload("res://scripts/vue_iso.gd")
const VUE_CARTE = preload("res://scripts/vue_carte.gd")

@export var nom_lieu := "lieu"
@export var titre := "Lieu"
@export var couleur_fond := Color("2e2438")
@export var dialogue_arrivee := ""
@export_file("*.tscn") var minijeu_scene := ""
@export var minijeu_nom := ""
@export var taille_ecran := Vector2(1280, 720)

## Réglages propres aux wagons de L'Express des Nuages.
@export var nom_wagon := ""
@export var decor := ""
@export var est_final := false

var joueur: Variant
var pnj: Variant
var sortie: Variant
var vue: Variant
var pnjs: Array = []
var bornes: Array = []
var l_obj: Label
var l_inv: Label
var l_cycle: Label
var lampe_allumee := false
var t := 0.0


func _ready() -> void:
	RenderingServer.set_default_clear_color(couleur_fond)
	joueur = get_node_or_null("Joueur")
	for n in get_children():
		if n is Pnj:
			pnjs.append(n)
			if n.est_principal:
				pnj = n
		elif n is Interactif:
			bornes.append(n)
		elif n is Sortie:
			sortie = n
	_creer_vue()
	_creer_murs()
	_creer_hud()
	_placer_joueur()
	for b in bornes:
		b.active.connect(_on_borne_active.bind(b))
	for p in pnjs:
		if p != pnj:
			p.active.connect(_on_pnj_active.bind(p))
	Dialogue.termine.connect(_on_dialogue_termine)
	GameState.objet_ajoute.connect(_on_objet_ajoute)
	_sequence_arrivee()


func _creer_vue() -> void:
	if decor != "":
		vue = VUE_ISO.new()
		add_child(vue)
	elif nom_lieu == "carte":
		vue = VUE_CARTE.new()
		vue.z_index = -10
		add_child(vue)
		move_child(vue, 0)


func _sequence_arrivee() -> void:
	await get_tree().process_frame
	while Transition.occupe:
		await get_tree().process_frame
	if dialogue_arrivee != "" and not GameState.a_vu(dialogue_arrivee):
		await Dialogue.jouer(dialogue_arrivee)
	if minijeu_scene != "" and not GameState.minijeu_tente(minijeu_nom):
		lancer_minijeu()


## Lance le minijeu du lieu (appelée à l'arrivée ou par la borne « Défi »).
func lancer_minijeu() -> void:
	if minijeu_scene == "" or Dialogue.actif or Transition.occupe:
		return
	if GameState.minijeu_reussi(minijeu_nom):
		Dialogue.dire("", "Ce défi est déjà réussi.")
		return
	GameState.minijeu_en_cours = minijeu_nom
	GameState.lieu_retour = scene_file_path
	GameState.retour_nom = nom_wagon if nom_wagon != "" else titre
	GameState.retour_valide = false
	Transition.aller_vers(minijeu_scene, 0.35, titre)


func _placer_joueur() -> void:
	if joueur == null:
		push_warning("Aucun nœud « Joueur » dans ce lieu.")
		return
	if GameState.retour_valide and GameState.retour_lieu == scene_file_path:
		joueur.position = GameState.retour_pos
		GameState.retour_valide = false
		return
	var repere := GameState.point_arrivee
	if repere != "" and has_node(repere):
		joueur.position = get_node(repere).position
	elif has_node("Depart"):
		joueur.position = get_node("Depart").position
	GameState.point_arrivee = ""


func _creer_murs() -> void:
	if decor != "":
		# Bords de l'écran logique
		_mur_rect(Rect2(-60, 190, 1400, 60))
		_mur_rect(Rect2(-60, 690, 1400, 80))
		_mur_rect(Rect2(-60, 190, 60, 580))
		_mur_rect(Rect2(1280, 190, 60, 580))
		if vue != null and vue.get("obstacles") != null:
			for r in vue.obstacles:
				_mur_rect(r)
		for p in pnjs:
			_mur_rect(Rect2(p.position.x - 18, p.position.y - 10, 36, 24))
		for b in bornes:
			_mur_rect(Rect2(b.position.x - 24, b.position.y - 14, 48, 34))
		if sortie != null:
			_mur_rect(Rect2(sortie.position.x - 18, sortie.position.y - 12, 36, 24))
		return
	# Carte : murs autour de l'écran (comme le projet de départ).
	var e := 60.0
	var l := taille_ecran.x
	var h := taille_ecran.y
	_mur_rect(Rect2(l / 2.0 - l / 2.0, -e, l, e))
	_mur_rect(Rect2(l / 2.0 - l / 2.0, h, l, e))
	_mur_rect(Rect2(-e, 0, e, h))
	_mur_rect(Rect2(l, 0, e, h))


func _mur_rect(rect: Rect2) -> void:
	var murs := get_node_or_null("Murs")
	if murs == null:
		murs = StaticBody2D.new()
		murs.name = "Murs"
		add_child(murs)
	var forme := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = rect.size
	forme.shape = rectangle
	forme.position = rect.position + rect.size / 2.0
	murs.add_child(forme)


func _creer_hud() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 5
	add_child(couche)
	var barre := Fx.panneau(Vector2(14, 10), Vector2(1252, 54), Color(Fx.ARDOISE, 0.9), Fx.CUIVRE, 14, 2)
	couche.add_child(barre)
	var titre_affiche := nom_wagon if nom_wagon != "" else titre
	couche.add_child(Fx.etiquette(titre_affiche, 28, Fx.CUIVRE, Vector2(34, 19)))
	l_obj = Fx.etiquette("", 22, Fx.CREME, Vector2(330, 23), 560, HORIZONTAL_ALIGNMENT_CENTER)
	couche.add_child(l_obj)
	l_cycle = Fx.etiquette("", 18, Fx.CREME, Vector2(900, 25), 340, HORIZONTAL_ALIGNMENT_RIGHT)
	couche.add_child(l_cycle)
	var fond_inv := Fx.panneau(Vector2(14, 678), Vector2(760, 34), Color(Fx.ARDOISE, 0.78), Color(Fx.CUIVRE, 0.5), 10, 2)
	couche.add_child(fond_inv)
	l_inv = Fx.etiquette("", 18, Fx.CREME, Vector2(28, 684), 740)
	couche.add_child(l_inv)
	_maj_hud()


func _intro_vue() -> bool:
	if pnj != null and pnj.dialogue_intro != "":
		return GameState.a_vu(pnj.dialogue_intro)
	return true


func _texte_objectif() -> String:
	if nom_lieu == "carte":
		return _texte_objectif_carte()
	if pnj != null and pnj.choisir_dialogue() != "":
		return "Parle à %s (E)" % pnj.nom_affiche
	var nb := 0
	var total := 0
	for b in bornes:
		if b.scene_minijeu != "":
			total += 1
			if b.fait():
				nb += 1
	if nb < total:
		return "Épreuves : %d/%d — utilise les bornes (E)" % [nb, total]
	if est_final:
		return "La chaudière ronronne !"
	if sortie != null and sortie.verrouillee():
		return sortie.raison_verrou()
	return "Prends la porte à droite"


func _texte_objectif_carte() -> String:
	var resto := GameState.a_drapeau("minijeu_tri_couverts_reussi") and GameState.a_drapeau("minijeu_sauvetage_thes_reussi")
	var poste := GameState.a_drapeau("minijeu_tri_courrier_reussi") and GameState.a_drapeau("minijeu_course_pigeons_reussi")
	var loco := GameState.a_drapeau("minijeu_pompe_pression_reussi") and GameState.a_drapeau("minijeu_esquive_vapeur_reussi")
	if not resto:
		return "Commence par le Wagon-Restaurant"
	if not poste:
		return "Le Wagon-Poste t'attend"
	if not loco:
		return "La Locomotive t'attend"
	return "Le train est prêt à repartir !"


func _maj_hud() -> void:
	if l_obj != null:
		l_obj.text = _texte_objectif()
	if l_cycle != null:
		var cycle := "%s — %s" % [GameState.periode_jour(), GameState.heure_affichee()]
		if decor == "loco":
			cycle += " | F : lampe %s" % ("allumée" if lampe_allumee else "éteinte")
		l_cycle.text = cycle
	if l_inv != null:
		var noms: Array[String] = []
		for o in GameState.inventaire:
			noms.append(str(Fx.NOMS_OBJETS.get(o, o)))
		l_inv.text = "Inventaire : " + (", ".join(noms) if not noms.is_empty() else "vide")


func _process(delta: float) -> void:
	t += delta
	var intro_ok := _intro_vue()
	for b in bornes:
		b.verrouillee = not intro_ok
	for p in pnjs:
		if p.est_principal:
			p.alerte = p.choisir_dialogue() != ""
		else:
			p.alerte = false
	_maj_hud()


func basculer_lampe() -> void:
	if decor != "loco":
		return
	lampe_allumee = not lampe_allumee
	Fx.bip()
	Fx.toast("Lampe-tempête allumée." if lampe_allumee else "Lampe-tempête éteinte.")


func _on_borne_active(_b: Variant) -> void:
	lancer_minijeu()


func _on_pnj_active(p: Pnj) -> void:
	if p == pnj:
		var texte := _texte_objectif()
		if texte != "":
			Fx.toast(texte)
		else:
			Fx.toast("Tout est réparé, profitons du voyage !")


func _on_objet_ajoute(_nom: String) -> void:
	_maj_hud()


func _on_dialogue_termine(id: String) -> void:
	if est_final and pnj != null and id != "" and id == pnj.dialogue_fin:
		await get_tree().create_timer(0.6).timeout
		if Dialogue.actif:
			return
		await Dialogue.jouer("fin_equipage_bilan")
	elif id == "fin_equipage_bilan":
		Fx.changer_scene("res://scenes/EndScreen.tscn", "Fin du voyage")
