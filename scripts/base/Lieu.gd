extends Node2D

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
var t := 0.0


func _ready() -> void:
	_murs()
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
	add_child(preload("res://scripts/Vue3D.gd").new())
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
	_mur(0, 690, 1280, 40)
	_mur(-20, 0, 70, 720)
	_mur(1230, 0, 70, 720)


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
	l_obj = Fx.etiquette("", 21, Fx.CREME, Vector2(380, 13), 876, HORIZONTAL_ALIGNMENT_RIGHT)
	c.add_child(l_obj)
	l_inv = Fx.etiquette("", 18, Fx.CREME, Vector2(24, 690), 900)
	c.add_child(l_inv)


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
	var intro_ok := GameState.a_vu(dialogue_intro)
	borne_a.verrouillee = not intro_ok
	borne_b.verrouillee = not intro_ok
	pnj.alerte = choisir_dialogue() != ""
	l_obj.text = texte_objectif()
	var noms: Array[String] = []
	for o in GameState.inventaire:
		noms.append(str(Fx.NOMS_OBJETS.get(o, o)))
	l_inv.text = "Inventaire : " + (", ".join(noms) if not noms.is_empty() else "vide")


func _fenetre(c: Vector2, w: float, h: float) -> void:
	var ciel := Fx.BLEU_POSTE.lerp(Fx.CREME, 0.45)
	draw_rect(Rect2(c.x - w / 2 - 8, c.y - 8, w + 16, h + 16), Fx.CUIVRE)
	draw_rect(Rect2(c.x - w / 2, c.y, w, h), ciel)
	var dx := sin(t * 0.4 + c.x) * 14.0
	draw_circle(Vector2(c.x - 22 + dx, c.y + h * 0.62), 22, Fx.CREME)
	draw_circle(Vector2(c.x + 6 + dx, c.y + h * 0.55), 28, Fx.CREME)
	draw_circle(Vector2(c.x + 36 + dx, c.y + h * 0.66), 20, Fx.CREME)
	draw_line(Vector2(c.x, c.y), Vector2(c.x, c.y + h), Fx.CUIVRE, 6.0)


func _dessin_2d_ancien() -> void:
	var kraft := Color.html("C9A474")
	var mur := Fx.CUIVRE.darkened(0.4)
	var sol := Fx.ARDOISE.lightened(0.1)
	if decor == "restaurant":
		mur = Fx.CUIVRE.darkened(0.55)
		sol = Fx.CUIVRE.darkened(0.68)
	elif decor == "poste":
		mur = Fx.BLEU_POSTE.darkened(0.1)
		sol = kraft.darkened(0.45)
	draw_rect(Rect2(0, 0, 1280, 720), Fx.ARDOISE)
	draw_rect(Rect2(0, 0, 1280, 250), mur)
	draw_rect(Rect2(0, 250, 1280, 470), sol)
	for i in 14:
		var y := 268.0 + i * 34.0
		draw_line(Vector2(0, y), Vector2(1280, y), sol.darkened(0.25), 2.0)
	draw_rect(Rect2(0, 238, 1280, 14), Fx.CUIVRE)
	if decor == "restaurant":
		for x in [230.0, 640.0, 1050.0]:
			_fenetre(Vector2(x, 80), 170, 110)
		for x in [430.0, 850.0]:
			draw_line(Vector2(x, 0), Vector2(x, 52), Fx.CUIVRE, 3.0)
			draw_circle(Vector2(x, 66), 28, Color(Fx.CUIVRE, 0.2))
			draw_circle(Vector2(x, 66), 16, Fx.CUIVRE.lightened(0.3))
		draw_rect(Rect2(380, 440, 520, 200), Fx.ROUGE.darkened(0.45))
		draw_rect(Rect2(380, 440, 520, 200), Fx.CUIVRE, false, 4.0)
		draw_rect(Rect2(60, 188, 1160, 40), Fx.CUIVRE.darkened(0.3))
		for i in 10:
			draw_circle(Vector2(110 + i * 112, 180), 9, Fx.CREME)
	elif decor == "poste":
		draw_rect(Rect2(60, 30, 560, 190), Fx.ARDOISE.lightened(0.05))
		for r in 3:
			for c in 9:
				var o := Rect2(70 + c * 60, 40 + r * 60, 52, 52)
				draw_rect(o, Fx.ARDOISE)
				if (r * 9 + c) % 3 != 1:
					draw_rect(Rect2(o.position.x + 8, o.position.y + 20, 36, 24), Fx.CREME)
		_fenetre(Vector2(830, 80), 170, 110)
		for x in [1040.0, 1130.0]:
			draw_line(Vector2(x, 0), Vector2(x, 40), kraft, 3.0)
			draw_rect(Rect2(x - 32, 40, 64, 90 + sin(t + x) * 4.0), kraft)
			draw_rect(Rect2(x - 32, 40, 64, 14), kraft.darkened(0.3))
		draw_rect(Rect2(380, 440, 520, 200), kraft.darkened(0.3))
		draw_rect(Rect2(380, 440, 520, 200), Fx.CREME, false, 4.0)
	else:
		for y in [70.0, 130.0, 190.0]:
			draw_line(Vector2(0, y), Vector2(1280, y), Fx.CUIVRE, 16.0)
			draw_line(Vector2(0, y - 5), Vector2(1280, y - 5), Fx.CUIVRE.lightened(0.3), 3.0)
		for x in [200.0, 1080.0]:
			draw_line(Vector2(x, 0), Vector2(x, 250), Fx.CUIVRE.darkened(0.2), 20.0)
		for x in [420.0, 640.0, 860.0]:
			draw_circle(Vector2(x, 130), 50, Fx.CUIVRE)
			draw_circle(Vector2(x, 130), 42, Fx.CREME)
			var a := -2.4 + (sin(t * 1.3 + x) * 0.5 + 0.5) * 1.8
			draw_line(Vector2(x, 130), Vector2(x, 130) + Vector2(cos(a), sin(a)) * 34.0, Fx.ROUGE, 4.0)
			draw_circle(Vector2(x, 130), 5, Fx.ARDOISE)
		for i in 6:
			var k := fmod(t * 0.5 + i * 0.17, 1.0)
			draw_circle(Vector2(200 + sin(i + t) * 10.0, 230 - k * 190.0), 10 + k * 22, Color(Fx.CREME, 0.45 * (1.0 - k)))
		for x in range(100, 1200, 90):
			draw_rect(Rect2(x, 560, 60, 10), Fx.ARDOISE)
		draw_rect(Rect2(380, 440, 520, 200), Fx.CUIVRE.darkened(0.55))
		draw_rect(Rect2(380, 440, 520, 200), Fx.CUIVRE, false, 4.0)
	draw_rect(Rect2(0, 690, 1280, 30), Color(0, 0, 0, 0.35))
