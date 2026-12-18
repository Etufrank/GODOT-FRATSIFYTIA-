extends Node2D

const DECOR = preload("res://scripts/Decor.gd")
const JOUEUR = preload("res://scripts/lieu/Joueur.gd")
const PNJ = preload("res://scripts/lieu/PNJ.gd")
const SORTIE = preload("res://scripts/lieu/Sortie.gd")
const BORNE = preload("res://scripts/lieu/Borne.gd")
const DIALOGUE = preload("res://scripts/ui/DialogueBox.gd")

@export var nom_wagon := "Wagon"
@export var decor := "restaurant"
@export var spawn := Vector2(160, 560)
@export var pnj_nom := "PNJ"
@export var pnj_pos := Vector2(640, 340)
@export var dialogue_intro := ""
@export var dialogue_apres_a := ""
@export var dialogue_fin := ""
@export var flag_a := ""
@export var flag_b := ""
@export var scene_a := ""
@export var scene_b := ""
@export var nom_a := ""
@export var nom_b := ""
@export var objet_sortie := ""
@export var prochain_lieu := ""
@export var prochain_nom := ""
@export var est_final := false

var joueur: Variant
var pnj: Variant
var borne_a: Variant
var borne_b: Variant
var sortie: Variant
var boite: Variant
var l_obj: Label
var l_inv: Label
var l_cycle: Label
var ambiance: CanvasModulate
var lampe: PointLight2D
var lampe_allumee := false
var vue: Node2D
var t := 0.0


func _ready() -> void:
	_murs()
	ambiance = CanvasModulate.new()
	ambiance.color = Color.WHITE
	add_child(ambiance)
	pnj = PNJ.new()
	pnj.nom = pnj_nom
	pnj.position = pnj_pos
	pnj.interagi.connect(_parler)
	add_child(pnj)
	borne_a = _borne(Vector2(400, 340), scene_a, nom_a, flag_a)
	borne_b = _borne(Vector2(880, 340), scene_b, nom_b, flag_b)
	if prochain_lieu != "":
		sortie = SORTIE.new()
		sortie.position = Vector2(1190, 470)
		sortie.destination = prochain_lieu
		sortie.nom_destination = prochain_nom
		sortie.drapeaux_requis = [flag_a, flag_b]
		sortie.objet_requis = objet_sortie
		sortie.msg_objet = "Parle à %s pour obtenir ce qu'il te faut." % pnj_nom
		add_child(sortie)
	joueur = JOUEUR.new()
	joueur.position = spawn
	if GameState.retour_valide and GameState.retour_lieu == scene_file_path:
		joueur.position = GameState.retour_pos
	GameState.retour_valide = false
	add_child(joueur)
	_hud()
	boite = DIALOGUE.new()
	add_child(boite)
	boite.termine.connect(_apres_dialogue)
	vue = preload("res://scripts/Vue2D.gd").new() as Node2D
	add_child(vue)
	if decor == "loco":
		_installer_lampe()
	if not GameState.a_vu(dialogue_intro):
		GameState.dialogue_actif = true
		await get_tree().create_timer(1.0).timeout
		boite.demarrer(dialogue_intro)


func _borne(p: Vector2, scene: String, nom: String, flag: String) -> Variant:
	var b = BORNE.new()
	b.position = p
	b.scene_minijeu = scene
	b.nom_affiche = nom
	b.flag = flag
	b.msg_verrou = "Parle d'abord à %s." % pnj_nom
	add_child(b)
	return b


func _mur(x: float, y: float, w: float, h: float) -> void:
	var sb := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(w, h)
	cs.shape = r
	sb.position = Vector2(x + w / 2.0, y + h / 2.0)
	sb.add_child(cs)
	add_child(sb)


func _murs() -> void:
	_mur(0, 0, 1280, 250)
	_mur(0, 600, 1280, 120)
	_mur(-20, 0, 70, 720)
	_mur(1230, 0, 70, 720)
	for i in DECOR.nb_sieges(decor):
		_mur(242 + i * 108, 540, 52, 45)
	for p in DECOR.DEBOUT:
		_mur(p.x - 15, p.y + 5, 30, 22)


func _hud() -> void:
	var c := CanvasLayer.new()
	c.layer = 5
	add_child(c)
	var barre := ColorRect.new()
	barre.color = Color(Fx.ARDOISE, 0.9)
	barre.size = Vector2(1280, 56)
	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(barre)
	c.add_child(Fx.etiquette(nom_wagon, 28, Fx.CUIVRE, Vector2(24, 9)))
	l_obj = Fx.etiquette("", 21, Fx.CREME, Vector2(330, 13), 560, HORIZONTAL_ALIGNMENT_RIGHT)
	c.add_child(l_obj)
	l_cycle = Fx.etiquette("", 17, Fx.CREME, Vector2(900, 16), 350, HORIZONTAL_ALIGNMENT_RIGHT)
	c.add_child(l_cycle)
	l_inv = Fx.etiquette("", 18, Fx.CREME, Vector2(24, 690), 1200)
	c.add_child(l_inv)


func _installer_lampe() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.95), Color(0.0, 0.0, 0.0, 0.0)])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	var texture := GradientTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.gradient = gradient
	lampe = PointLight2D.new()
	lampe.texture = texture
	lampe.color = Color("ffd98a")
	lampe.energy = 1.0
	lampe.texture_scale = 1.8
	lampe.blend_mode = Light2D.BLEND_MODE_ADD
	lampe.enabled = false
	add_child(lampe)


func basculer_lampe() -> void:
	if decor != "loco" or not is_instance_valid(lampe):
		return
	lampe_allumee = not lampe_allumee
	lampe.enabled = lampe_allumee
	Fx.bip()
	Fx.toast("Lampe de sécurité allumée." if lampe_allumee else "Lampe de sécurité éteinte.")


func vu(id: String) -> bool:
	return GameState.a_vu(id)


func choisir_dialogue() -> String:
	var a := GameState.a_drapeau(flag_a)
	var b := GameState.a_drapeau(flag_b)
	if dialogue_intro != "" and not vu(dialogue_intro):
		return dialogue_intro
	if a and dialogue_apres_a != "" and not vu(dialogue_apres_a):
		return dialogue_apres_a
	if a and b and dialogue_fin != "" and not vu(dialogue_fin):
		return dialogue_fin
	if decor == "loco" and not (a and b):
		var ambiance_id := "w3_gustave_nuit" if GameState.est_nuit() else "w3_gustave_jour"
		if not vu(ambiance_id):
			return ambiance_id
	return ""


func texte_objectif() -> String:
	var nb := int(GameState.a_drapeau(flag_a)) + int(GameState.a_drapeau(flag_b))
	if choisir_dialogue() != "":
		return "Parle à %s (E)" % pnj_nom
	if nb < 2:
		return "Épreuves : %d/2 — utilise les bornes (E)" % nb
	if est_final:
		return ""
	return "Prends la porte de droite"


func _parler() -> void:
	if GameState.dialogue_actif:
		return
	var id := choisir_dialogue()
	if id == "":
		Fx.toast(texte_objectif() if texte_objectif() != "" else "Tout est réparé, profitons du voyage !")
	else:
		boite.demarrer(id)


func _apres_dialogue(id: String) -> void:
	if est_final and id == dialogue_fin:
		GameState.dialogue_actif = true
		await get_tree().create_timer(0.6).timeout
		boite.demarrer("fin_equipage_bilan")
	elif id == "fin_equipage_bilan":
		Fx.changer_scene("res://scenes/EndScreen.tscn", "Fin du voyage")


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if is_instance_valid(ambiance):
		if decor == "loco":
			ambiance.color = Color.WHITE if GameState.a_drapeau("chaudiere_reparee") else Color("111522")
		else:
			ambiance.color = Color.WHITE.lerp(Color("384768"), GameState.intensite_nuit())
	if decor == "loco" and is_instance_valid(lampe) and is_instance_valid(vue) and is_instance_valid(joueur):
		lampe.position = vue.iso(joueur.position)
	var intro_ok := GameState.a_vu(dialogue_intro)
	borne_a.verrouillee = not intro_ok
	borne_b.verrouillee = not intro_ok
	pnj.alerte = choisir_dialogue() != ""
	l_obj.text = texte_objectif()
	if decor == "loco":
		l_cycle.text = "%s — %s | F : lampe %s" % [GameState.periode_jour(), GameState.heure_affichee(), "allumée" if lampe_allumee else "éteinte"]
	else:
		l_cycle.text = "%s — %s" % [GameState.periode_jour(), GameState.heure_affichee()]
	var noms: Array[String] = []
	for o in GameState.inventaire:
		noms.append(str(Fx.NOMS_OBJETS.get(o, o)))
	l_inv.text = "Inventaire : " + (", ".join(noms) if not noms.is_empty() else "vide")


func _dessin_ancien() -> void:
	DECOR.dessiner(self, decor, t)
