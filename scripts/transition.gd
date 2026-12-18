extends CanvasLayer
## Changement de scène avec fondu (autoload « Transition »).
## Usage : Transition.aller_vers("res://scenes/carte.tscn")

## Vrai pendant le fondu : le joueur ne peut pas bouger.
var occupe := false

var _rideau: ColorRect
var _titre: Label


func _ready() -> void:
	layer = 90
	_rideau = ColorRect.new()
	_rideau.color = Color("2e2438")
	_rideau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rideau)
	_rideau.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rideau.modulate.a = 0.0
	_titre = Label.new()
	_titre.add_theme_font_size_override("font_size", 54)
	_titre.add_theme_color_override("font_color", Color("f08a4b"))
	_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_titre)
	_titre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titre.modulate.a = 0.0


func aller_vers(chemin: String, duree: float = 0.35, titre: String = "") -> void:
	if occupe:
		return
	occupe = true
	_titre.text = titre
	var fermeture := create_tween().set_parallel(true)
	fermeture.tween_property(_rideau, "modulate:a", 1.0, duree)
	if titre != "":
		fermeture.tween_property(_titre, "modulate:a", 1.0, duree)
	await fermeture.finished

	var erreur := get_tree().change_scene_to_file(chemin)
	if erreur != OK:
		push_error("Scène introuvable : " + chemin)
	await get_tree().process_frame
	await get_tree().process_frame

	var ouverture := create_tween().set_parallel(true)
	ouverture.tween_property(_rideau, "modulate:a", 0.0, duree)
	ouverture.tween_property(_titre, "modulate:a", 0.0, duree)
	await ouverture.finished
	occupe = false
