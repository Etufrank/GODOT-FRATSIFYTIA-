class_name MinijeuBase
extends Minijeu
## Base commune des minijeux de L'Express des Nuages.
## Fournit le décor (ciel, nuages, comptoir en bois), la barre d'information,
## la carte de consigne, le chronomètre, les vies et l'écran de résultat,
## pour une identité visuelle commune à tous les minijeux.
##
## Un minijeu concret hérite de cette classe et surcharge :
##   _installer(), _demarrer(), _jeu(delta), _entree(event), _dessiner(dessin).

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
var partie_finie := false
var intro := true
var hud: CanvasLayer
var l_temps: Label
var l_vies: Label
var l_info: Label
var panneau: Control
var t_global := 0.0
var _aide_intro: Label


func _ready() -> void:
	temps = duree
	vies = vies_max
	_creer_hud()
	_installer()
	_creer_intro()
	maj_hud()


func _draw() -> void:
	# Décor commun : ciel chaleureux, nuages en mouvement, comptoir en bois.
	var nuit := GameState.intensite_nuit()
	var haut := Color("60aad6").lerp(Color("121a3a"), nuit)
	var milieu := Color("a8d8e8").lerp(Color("283460"), nuit)
	var bas := Color("ffe4b8").lerp(Color("565482"), nuit)
	for i in 36:
		var f := float(i) / 35.0
		var col := haut.lerp(milieu, f / 0.55) if f < 0.55 else milieu.lerp(bas, (f - 0.55) / 0.45)
		draw_rect(Rect2(0, i * 20.0, 1280, 21.0), col)
	for i in 5:
		var x := fposmod(i * 340.0 + 60.0 - t_global * (9.0 + i * 3.0), 1760.0) - 220.0
		var tex := Persos.ciel("cloud_d")
		if tex != null:
			Persos.dessiner_ciel(self, "cloud_d", x, 140.0 + (i % 2) * 70.0 + tex.get_size().y * 2.0, 2.0, Color(1, 0.98, 0.94, 0.72))
	# Comptoir en bois
	draw_rect(Rect2(0, 616, 1280, 104), Color("8a5a3c"))
	draw_rect(Rect2(0, 606, 1280, 14), Color("c98b5b"))
	draw_rect(Rect2(0, 606, 1280, 4), Color("f0c882"))
	for i in 9:
		draw_line(Vector2(i * 165.0 + 50.0, 620), Vector2(i * 165.0 + 25.0, 720), Color("6c4234"), 3.0)
	draw_rect(Rect2(0, 708, 1280, 12), Color("3a2832"))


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
	var barre := Fx.panneau(Vector2(14, 10), Vector2(1252, 56), Color(Fx.ARDOISE, 0.92), Fx.CUIVRE, 14, 2)
	hud.add_child(barre)
	hud.add_child(Fx.etiquette(titre, 28, Fx.CUIVRE, Vector2(34, 19)))
	l_temps = Fx.etiquette("", 32, Fx.CREME, Vector2(500, 16), 160, HORIZONTAL_ALIGNMENT_CENTER)
	hud.add_child(l_temps)
	l_vies = Fx.etiquette("", 22, Fx.CREME, Vector2(680, 23), 260, HORIZONTAL_ALIGNMENT_CENTER)
	hud.add_child(l_vies)
	l_info = Fx.etiquette("", 22, Fx.JAUNE, Vector2(960, 23), 290, HORIZONTAL_ALIGNMENT_RIGHT)
	hud.add_child(l_info)


func _creer_intro() -> void:
	panneau = Control.new()
	panneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(panneau)
	var fond := ColorRect.new()
	fond.color = Color(0.08, 0.06, 0.13, 0.6)
	fond.size = Vector2(1280, 720)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panneau.add_child(fond)
	var p := Fx.panneau(Vector2(210, 140), Vector2(860, 440), Color(Fx.ARDOISE, 0.97), Fx.CUIVRE, 20, 4)
	panneau.add_child(p)
	panneau.add_child(Fx.etiquette(titre, 52, Fx.CUIVRE, Vector2(240, 170), 800, HORIZONTAL_ALIGNMENT_CENTER))
	var tiret := ColorRect.new()
	tiret.color = Fx.CUIVRE
	tiret.position = Vector2(500, 238)
	tiret.size = Vector2(280, 4)
	tiret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panneau.add_child(tiret)
	var c := Fx.etiquette(consigne, 26, Fx.CREME, Vector2(270, 262), 740, HORIZONTAL_ALIGNMENT_CENTER)
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.size = Vector2(740, 170)
	panneau.add_child(c)
	panneau.add_child(Fx.etiquette("Limite : %d s   •   %s : %d" % [int(duree), libelle_vies, vies_max], 22, Fx.VERT, Vector2(240, 470), 800, HORIZONTAL_ALIGNMENT_CENTER))
	_aide_intro = Fx.etiquette("E / Espace / clic pour commencer", 26, Fx.JAUNE, Vector2(240, 520), 800, HORIZONTAL_ALIGNMENT_CENTER)
	panneau.add_child(_aide_intro)
	var tw := _aide_intro.create_tween().set_loops()
	tw.tween_property(_aide_intro, "modulate:a", 0.45, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_aide_intro, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)


func maj_hud() -> void:
	if l_temps != null:
		l_temps.text = "%d s" % ceili(maxf(temps, 0.0))
		l_temps.add_theme_color_override("font_color", Fx.ROUGE if temps <= 10.0 and actif else Fx.CREME)
	if l_vies != null:
		l_vies.text = "%s : %d" % [libelle_vies, maxi(vies, 0)]
		l_vies.add_theme_color_override("font_color", Fx.ROUGE if vies <= 1 else Fx.CREME)


func info(t: String) -> void:
	if l_info != null:
		l_info.text = t


func _unhandled_input(event: InputEvent) -> void:
	if partie_finie:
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
	if panneau != null:
		panneau.hide()
	Fx.bip()
	await get_tree().create_timer(0.3).timeout
	actif = true
	_demarrer()


func _process(delta: float) -> void:
	t_global += delta
	queue_redraw()
	if actif and not partie_finie:
		temps -= delta
		_jeu(delta)
		if temps <= 0.0 and actif and not partie_finie:
			temps = 0.0
			_temps_ecoule()
		maj_hud()


func perdre_vie() -> void:
	if partie_finie:
		return
	vies -= 1
	Fx.erreur()
	Fx.flash(Fx.ROUGE, 0.16, 0.3)
	Fx.secousse(5.0, 0.2)
	maj_hud()
	if vies <= 0:
		terminer(false, score)


func terminer(reussi: bool, pts: int = 0) -> void:
	if partie_finie:
		return
	partie_finie = true
	actif = false
	score = pts
	if reussi and flag_reussite != "":
		GameState.poser_drapeau(flag_reussite)
	super.terminer(reussi, pts)
