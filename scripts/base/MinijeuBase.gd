extends Node2D

class Dessin extends Node2D:
	var cb: Callable

	func _draw() -> void:
		if cb.is_valid():
			cb.call(self)


@export var titre := "Minijeu"
@export var consigne := ""
@export var flag_reussite := ""
@export var mode := ""
@export var duree := 35.0
@export var vies_max := 3
@export var libelle_vies := "Vies"

var temps := 0.0
var vies := 3
var score := 0
var actif := false
var fini := false
var intro := true
var hud: CanvasLayer
var l_temps: Label
var l_vies: Label
var l_info: Label
var panneau: Control
var t_global := 0.0


func _ready() -> void:
	temps = duree
	vies = vies_max
	_creer_hud()
	_installer()
	add_child(Fx.pixeliser())
	_creer_intro()
	maj_hud()


func _draw() -> void:
	Fx.ciel(self, t_global, true)
	for y in [668.0, 700.0]:
		draw_line(Vector2(0, y), Vector2(1280, y), Color("d9d4c7"), 5.0)
	for i in 8:
		var x := fmod(i * 190.0 + t_global * 8.0, 1400.0) - 60.0
		draw_circle(Vector2(x, 690 - (i % 3) * 14), 60 + (i % 3) * 18, Fx.ARDOISE.lightened(0.04))


func _installer() -> void:
	pass


func _demarrer() -> void:
	pass


func _jeu(_delta: float) -> void:
	pass


func _entree(_event: InputEvent) -> void:
	pass


func _temps_ecoule() -> void:
	terminer(false, score)


func nouveau_dessin(cb: Callable) -> Node2D:
	var d := Dessin.new()
	d.cb = cb
	add_child(d)
	return d


func _creer_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	var barre := ColorRect.new()
	barre.color = Color(Fx.ARDOISE, 0.9)
	barre.size = Vector2(1280, 56)
	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(barre)
	hud.add_child(Fx.etiquette(titre, 26, Fx.CUIVRE, Vector2(24, 10)))
	l_temps = Fx.etiquette("", 30, Fx.CREME, Vector2(500, 8), 160, HORIZONTAL_ALIGNMENT_CENTER)
	l_vies = Fx.etiquette("", 22, Fx.CREME, Vector2(680, 12), 260, HORIZONTAL_ALIGNMENT_CENTER)
	l_info = Fx.etiquette("", 22, Fx.CREME, Vector2(960, 12), 300, HORIZONTAL_ALIGNMENT_RIGHT)
	hud.add_child(l_temps)
	hud.add_child(l_vies)
	hud.add_child(l_info)


func _creer_intro() -> void:
	panneau = Control.new()
	panneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(panneau)
	var fond := ColorRect.new()
	fond.color = Color(0, 0, 0, 0.55)
	fond.size = Vector2(1280, 720)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panneau.add_child(fond)
	var p := Panel.new()
	p.position = Vector2(220, 170)
	p.size = Vector2(840, 380)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Fx.boite_style(Fx.ARDOISE, Fx.CUIVRE, 16, 4))
	panneau.add_child(p)
	panneau.add_child(Fx.etiquette(titre, 46, Fx.CUIVRE, Vector2(240, 195), 800, HORIZONTAL_ALIGNMENT_CENTER))
	var c := Fx.etiquette(consigne, 26, Fx.CREME, Vector2(270, 285), 740, HORIZONTAL_ALIGNMENT_CENTER)
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.size = Vector2(740, 170)
	panneau.add_child(c)
	panneau.add_child(Fx.etiquette("Limite : %d s   •   E / Espace / Entrée / clic pour commencer" % int(duree), 22, Fx.VERT, Vector2(240, 490), 800, HORIZONTAL_ALIGNMENT_CENTER))


func maj_hud() -> void:
	l_temps.text = "%d s" % ceili(maxf(temps, 0.0))
	l_vies.text = "%s : %d" % [libelle_vies, vies]


func info(t: String) -> void:
	l_info.text = t


func _unhandled_input(event: InputEvent) -> void:
	if fini:
		return
	if intro:
		var presse := false
		if event is InputEventMouseButton:
			presse = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		elif event is InputEventKey:
			presse = event.is_action_pressed("interagir")
		if presse:
			get_viewport().set_input_as_handled()
			_commencer()
	elif actif:
		_entree(event)


func _commencer() -> void:
	intro = false
	panneau.hide()
	Fx.bip()
	await get_tree().create_timer(0.3).timeout
	actif = true
	_demarrer()


func _process(delta: float) -> void:
	t_global += delta
	queue_redraw()
	if actif and not fini:
		temps -= delta
		_jeu(delta)
		if temps <= 0.0 and actif and not fini:
			temps = 0.0
			_temps_ecoule()
		maj_hud()


func perdre_vie() -> void:
	if fini:
		return
	vies -= 1
	Fx.erreur()
	Fx.flash(Fx.ROUGE, 0.16, 0.3)
	Fx.secousse(5.0, 0.2)
	maj_hud()
	if vies <= 0:
		terminer(false, score)


func terminer(reussi: bool, pts: int = 0) -> void:
	if fini:
		return
	fini = true
	actif = false
	score = pts
	var l := Fx.etiquette("", 72, Fx.VERT if reussi else Fx.ROUGE, Vector2(0, 270), 1280, HORIZONTAL_ALIGNMENT_CENTER)
	var s := Fx.etiquette("", 28, Fx.CREME, Vector2(0, 365), 1280, HORIZONTAL_ALIGNMENT_CENTER)
	if reussi:
		if flag_reussite != "":
			GameState.appliquer_drapeau(flag_reussite)
		GameState.avancer_heure_apres_epreuve()
		l.text = "RÉUSSI !"
		s.text = "Score : %d" % score
		Fx.succes()
	else:
		GameState.sans_echec = false
		l.text = "RATÉ..."
		s.text = "Tu pourras retenter l'épreuve à la borne."
		Fx.echec()
	hud.add_child(l)
	hud.add_child(s)
	await get_tree().create_timer(1.6).timeout
	var cible := GameState.retour_lieu if GameState.retour_lieu != "" else "res://scenes/MainMenu.tscn"
	Fx.changer_scene(cible, GameState.retour_nom)
