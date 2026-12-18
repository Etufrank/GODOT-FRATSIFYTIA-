extends CanvasLayer
## Boîte de dialogue globale (autoload « Dialogue »).
##
## Usage :
##   await Dialogue.jouer("id_du_dialogue")        # lit res://dialogues/dialogues.json
##   await Dialogue.dire("Nom", "Une réplique")    # réplique rapide, sans fichier
##
## Deux formats de dialogues sont acceptés dans dialogues.json :
##   - format du projet de départ : { "nom": "...", "lignes": ["..."], "pose_drapeau": "...", "donne_objet": "..." }
##   - format « Express des Nuages » : { "lignes": [{"nom": "...", "texte": "..."}], "effets": {"drapeaux": [...], "objets": [...]} }

signal dialogue_fini
signal termine(id: String)

const FICHIER := "res://dialogues/dialogues.json"

## Vrai pendant qu'un dialogue est affiché : le joueur ne peut pas bouger.
var actif := false

var _donnees: Dictionary = {}
var _lignes: Array = []
var _index := 0
var _effets: Dictionary = {}
var _id_courant := ""
var _ouvert_frame := -1
var _racine: Control
var _panneau: Panel
var _cadre_portrait: Panel
var _label_nom: Label
var _label_texte: Label
var _indice: Polygon2D
var _tween: Tween


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_charger()
	_construire()
	_racine.visible = false


func jouer(id: String) -> void:
	if not _donnees.has(id):
		push_warning("Dialogue introuvable : " + id)
		termine.emit(id)
		return
	_id_courant = id
	var d: Dictionary = _donnees[id]
	var lignes: Array = []
	for l in d.get("lignes", []):
		if l is Dictionary:
			lignes.append(l)
		else:
			lignes.append({"nom": str(d.get("nom", "")), "texte": str(l)})
	var effets: Dictionary = {"drapeaux": [], "objets": []}
	if d.has("effets") and d["effets"] is Dictionary:
		for f in d["effets"].get("drapeaux", []):
			effets["drapeaux"].append(str(f))
		for o in d["effets"].get("objets", []):
			effets["objets"].append(str(o))
	if d.has("pose_drapeau"):
		effets["drapeaux"].append(str(d["pose_drapeau"]))
	if d.has("donne_objet"):
		effets["objets"].append(str(d["donne_objet"]))
	await _jouer(lignes, effets)


func dire(nom: String, texte: String) -> void:
	_id_courant = ""
	await _jouer([{"nom": nom, "texte": texte}], {"drapeaux": [], "objets": []})


func _jouer(lignes: Array, effets: Dictionary) -> void:
	if actif or lignes.is_empty():
		return
	actif = true
	GameState.dialogue_actif = true
	_lignes = lignes
	_effets = effets
	_index = 0
	_ouvert_frame = Engine.get_process_frames()
	_racine.visible = true
	_racine.modulate.a = 0.0
	_racine.position.y = 20.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_racine, "modulate:a", 1.0, 0.16)
	tw.tween_property(_racine, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.bip_dialogue()
	_afficher_ligne()
	await dialogue_fini


func _couleur_nom(nom: String) -> Color:
	match nom:
		"Mireille":
			return Color("d9535a")
		"Léon":
			return Color("4a8aa8")
		"Gustave":
			return Color("d9772f")
		"Joueur", "Vous":
			return Color("4f9a6a")
		"Rado":
			return Color("c99a2e")
		"Soa":
			return Color("4a8aa8")
		"Tojo":
			return Color("b06a8a")
	return Fx.ARDOISE_CLAIR


func _afficher_ligne() -> void:
	var l: Dictionary = _lignes[_index]
	var nom: String = str(l.get("nom", ""))
	var txt: String = str(l.get("texte", ""))
	if GameState.sans_echec and l.has("texte_bonus"):
		txt = str(l["texte_bonus"])
		nom = str(l.get("nom_bonus", nom))
	_label_nom.text = nom
	_label_nom.visible = nom != ""
	var col := _couleur_nom(nom)
	_panneau.add_theme_stylebox_override("panel", Fx.boite_style(Fx.CREME, Fx.ARDOISE, 16, 4))
	_label_nom.add_theme_color_override("font_color", Fx.CREME)
	_label_nom.add_theme_stylebox_override("normal", Fx.boite_style(col, Fx.ARDOISE, 10, 3))
	_label_texte.add_theme_color_override("font_color", Fx.ARDOISE)
	_label_texte.text = txt
	_label_texte.visible_ratio = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label_texte, "visible_ratio", 1.0, clampf(txt.length() * 0.018, 0.2, 2.2))
	_indice.scale = Vector2(1.5, 1.5)
	create_tween().tween_property(_indice, "scale", Vector2.ONE, 0.15)
	_maj_portrait(nom)


func _maj_portrait(nom: String) -> void:
	var sprite := ""
	if Persos.NOMS_VERS_SPRITE.has(nom):
		sprite = Persos.NOMS_VERS_SPRITE[nom]
	_cadre_portrait.visible = sprite != ""
	if sprite == "":
		return
	_cadre_portrait.set_meta("sprite", sprite)
	_cadre_portrait.queue_redraw()


func _avancer() -> void:
	if _label_texte.visible_ratio < 1.0:
		if _tween:
			_tween.kill()
		_label_texte.visible_ratio = 1.0
		return
	_index += 1
	if _index >= _lignes.size():
		_terminer()
	else:
		Fx.bip_dialogue()
		_afficher_ligne()


func _terminer() -> void:
	_racine.visible = false
	actif = false
	for f in _effets.get("drapeaux", []):
		GameState.poser_drapeau(str(f))
	for o in _effets.get("objets", []):
		GameState.ajouter_objet(str(o))
	if _id_courant != "":
		GameState.drapeaux["vu_" + _id_courant] = true
	GameState.dialogue_actif = false
	GameState.dialogue_ferme_frame = Engine.get_process_frames()
	var id := _id_courant
	_id_courant = ""
	dialogue_fini.emit()
	termine.emit(id)


func _input(event: InputEvent) -> void:
	if not actif or Engine.get_process_frames() == _ouvert_frame:
		return
	var ok := false
	if event is InputEventMouseButton:
		ok = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventKey:
		ok = event.is_action_pressed("interagir")
	if ok:
		get_viewport().set_input_as_handled()
		_avancer()


func _charger() -> void:
	if not FileAccess.file_exists(FICHIER):
		push_warning("Fichier de dialogues introuvable : " + FICHIER)
		return
	var fichier := FileAccess.open(FICHIER, FileAccess.READ)
	var resultat = JSON.parse_string(fichier.get_as_text())
	if resultat is Dictionary:
		_donnees = resultat
	else:
		push_error("dialogues.json est invalide : vérifiez les virgules et les guillemets.")


func _construire() -> void:
	_racine = Control.new()
	_racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_racine)

	_panneau = Fx.panneau(Vector2(70, 500), Vector2(1140, 190), Fx.CREME, Fx.ARDOISE, 16, 4)
	_racine.add_child(_panneau)

	_cadre_portrait = Panel.new()
	_cadre_portrait.position = Vector2(88, 520)
	_cadre_portrait.size = Vector2(112, 132)
	_cadre_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cadre_portrait.add_theme_stylebox_override("panel", Fx.boite_style(Fx.ARDOISE_CLAIR, Fx.ARDOISE, 12, 3))
	_cadre_portrait.draw.connect(_dessiner_portrait)
	_racine.add_child(_cadre_portrait)

	_label_nom = Label.new()
	_label_nom.position = Vector2(220, 508)
	_label_nom.size = Vector2(260, 42)
	_label_nom.add_theme_font_override("font", Fx.police)
	_label_nom.add_theme_font_size_override("font_size", 26)
	_label_nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_nom.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_nom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_racine.add_child(_label_nom)

	_label_texte = Label.new()
	_label_texte.position = Vector2(224, 562)
	_label_texte.size = Vector2(950, 112)
	_label_texte.add_theme_font_override("font", Fx.police)
	_label_texte.add_theme_font_size_override("font_size", 27)
	_label_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_texte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_racine.add_child(_label_texte)

	var aide := Label.new()
	aide.text = "E / Espace / clic"
	aide.position = Vector2(1010, 660)
	aide.size = Vector2(180, 24)
	aide.add_theme_font_override("font", Fx.police)
	aide.add_theme_font_size_override("font_size", 16)
	aide.add_theme_color_override("font_color", Color(Fx.ARDOISE, 0.55))
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	aide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_racine.add_child(aide)

	_indice = Polygon2D.new()
	_indice.polygon = PackedVector2Array([Vector2(-11, 0), Vector2(11, 0), Vector2(0, 13)])
	_indice.color = Fx.CUIVRE
	_indice.position = Vector2(1150, 652)
	_racine.add_child(_indice)
	var tw := _indice.create_tween().set_loops()
	tw.tween_property(_indice, "position:y", 662.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_indice, "position:y", 652.0, 0.35).set_trans(Tween.TRANS_SINE)


func _dessiner_portrait() -> void:
	if not _cadre_portrait.has_meta("sprite"):
		return
	var sprite: String = str(_cadre_portrait.get_meta("sprite"))
	Persos.dessiner_perso(_cadre_portrait, sprite, Vector2(56, 128), 2.25, false, 0)
