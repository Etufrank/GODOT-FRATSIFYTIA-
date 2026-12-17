extends CanvasLayer

signal termine(id: String)

var json: Dictionary = {}
var lignes: Array = []
var effets: Dictionary = {}
var id_courant := ""
var idx := 0
var ouvert := false
var ouvert_frame := -1
var frappe: Tween
var racine: Control
var l_nom: Label
var l_texte: Label
var etiquette_nom: Panel
var indic: Polygon2D


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f := FileAccess.open("res://dialogues/dialogues.json", FileAccess.READ)
	if f:
		var p: Variant = JSON.parse_string(f.get_as_text())
		if p is Dictionary:
			json = p
	_construire()


func _construire() -> void:
	racine = Control.new()
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.visible = false
	add_child(racine)
	var p := Panel.new()
	p.position = Vector2(90, 520)
	p.size = Vector2(1100, 170)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Fx.boite_style(Color(Fx.ARDOISE, 0.96), Fx.CUIVRE, 14, 3))
	racine.add_child(p)
	etiquette_nom = Panel.new()
	etiquette_nom.position = Vector2(120, 490)
	etiquette_nom.size = Vector2(230, 42)
	etiquette_nom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiquette_nom.add_theme_stylebox_override("panel", Fx.boite_style(Fx.CUIVRE, Fx.CREME, 10, 2))
	racine.add_child(etiquette_nom)
	l_nom = Fx.etiquette("", 26, Fx.ARDOISE, Vector2(120, 494), 230, HORIZONTAL_ALIGNMENT_CENTER)
	racine.add_child(l_nom)
	l_texte = Fx.etiquette("", 26, Fx.CREME, Vector2(125, 548), 1000)
	l_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_texte.size = Vector2(1000, 120)
	racine.add_child(l_texte)
	indic = Polygon2D.new()
	indic.polygon = PackedVector2Array([Vector2(-12, 0), Vector2(12, 0), Vector2(0, 14)])
	indic.color = Fx.CUIVRE
	indic.position = Vector2(1150, 652)
	racine.add_child(indic)
	var tw := indic.create_tween().set_loops()
	tw.tween_property(indic, "position:y", 662.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(indic, "position:y", 652.0, 0.35).set_trans(Tween.TRANS_SINE)


func demarrer(id: String) -> void:
	if not json.has(id):
		push_warning("Dialogue introuvable : " + id)
		termine.emit(id)
		return
	id_courant = id
	var d: Dictionary = json[id]
	lignes = d.get("lignes", [])
	effets = d.get("effets", {})
	idx = 0
	ouvert = true
	ouvert_frame = Engine.get_process_frames()
	GameState.dialogue_actif = true
	racine.visible = true
	racine.modulate.a = 0.0
	racine.position.y = 24.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(racine, "modulate:a", 1.0, 0.18)
	tw.tween_property(racine, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.bip_dialogue()
	_afficher()


func _couleur_nom(nom: String) -> Color:
	match nom:
		"Léon":
			return Fx.BLEU_POSTE.lightened(0.35)
		"Gustave":
			return Fx.CUIVRE.lightened(0.2)
	return Fx.CUIVRE


func _afficher() -> void:
	var l: Dictionary = lignes[idx]
	var nom: String = l.get("nom", "")
	var txt: String = l.get("texte", "")
	if GameState.sans_echec and l.has("texte_bonus"):
		txt = l["texte_bonus"]
		nom = l.get("nom_bonus", nom)
	l_nom.text = nom
	etiquette_nom.add_theme_stylebox_override("panel", Fx.boite_style(_couleur_nom(nom), Fx.CREME, 10, 2))
	l_texte.text = txt
	l_texte.visible_ratio = 0.0
	if frappe:
		frappe.kill()
	frappe = create_tween()
	frappe.tween_property(l_texte, "visible_ratio", 1.0, clampf(txt.length() * 0.018, 0.2, 2.2))
	indic.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(indic, "scale", Vector2.ONE, 0.15)


func _avancer() -> void:
	if l_texte.visible_ratio < 1.0:
		frappe.kill()
		l_texte.visible_ratio = 1.0
		return
	idx += 1
	if idx >= lignes.size():
		_fermer()
	else:
		Fx.bip_dialogue()
		_afficher()


func _fermer() -> void:
	ouvert = false
	racine.visible = false
	for f in effets.get("drapeaux", []):
		GameState.appliquer_drapeau(str(f))
	for o in effets.get("objets", []):
		GameState.ajouter_objet(str(o))
	GameState.etapes["vu_" + id_courant] = true
	GameState.dialogue_actif = false
	GameState.dialogue_ferme_frame = Engine.get_process_frames()
	termine.emit(id_courant)


func _unhandled_input(event: InputEvent) -> void:
	if not ouvert or Engine.get_process_frames() == ouvert_frame:
		return
	var ok := false
	if event is InputEventMouseButton:
		ok = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventKey:
		ok = event.is_action_pressed("interagir")
	if ok:
		_avancer()
		get_viewport().set_input_as_handled()
