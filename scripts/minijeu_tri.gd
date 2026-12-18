extends Minijeu
## Minijeu modèle (issu du projet de départ, habillé aux couleurs du jeu).
## Dix objets arrivent un par un au centre. Flèche gauche (ou Q) : bac de gauche.
## Flèche droite (ou D) : bac de droite. Il faut au moins SEUIL bons tris.
##
## À adapter : libellés et couleurs (panneau Inspecteur), images des objets,
## nombre d'objets, seuil de réussite, retours visuels et sonores.

const TOTAL := 10
const SEUIL := 7
const CENTRE := Vector2(640, 300)

@export var libelle_gauche := "Mûrs"
@export var libelle_droite := "Abîmés"
@export var couleur_gauche := Color("6fbf73")
@export var couleur_droite := Color("d9535a")

var _numero := 0
var _score := 0
var _categorie := 0
var _actif := false
var _label_info: Label
var _lueur_g := 0.0
var _lueur_d := 0.0
var _lueur_ok := true
var _t := 0.0
var _pop := 0.0


func _ready() -> void:
	_label_info = Fx.etiquette("", 26, Fx.CREME, Vector2(360, 22), 560, HORIZONTAL_ALIGNMENT_CENTER)
	var couche := CanvasLayer.new()
	couche.layer = 10
	add_child(couche)
	couche.add_child(Fx.panneau(Vector2(14, 10), Vector2(1252, 56), Color(Fx.ARDOISE, 0.92), Fx.CUIVRE, 14, 2))
	couche.add_child(Fx.etiquette("Tri modèle", 28, Fx.CUIVRE, Vector2(34, 19)))
	couche.add_child(_label_info)
	_nouvel_objet()
	_actif = true


func _process(delta: float) -> void:
	_t += delta
	_lueur_g = maxf(_lueur_g - delta * 2.5, 0.0)
	_lueur_d = maxf(_lueur_d - delta * 2.5, 0.0)
	_pop = maxf(_pop - delta * 4.0, 0.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _actif:
		return
	if event.is_action_pressed("gauche"):
		_trier(0)
	elif event.is_action_pressed("droite"):
		_trier(1)


func _trier(cote: int) -> void:
	if cote == _categorie:
		_score += 1
		_lueur_g = 1.0 if cote == 0 else 0.0
		_lueur_d = 1.0 if cote == 1 else 0.0
		_lueur_ok = true
		retour_succes()
	else:
		_lueur_g = 1.0 if cote == 0 else 0.0
		_lueur_d = 1.0 if cote == 1 else 0.0
		_lueur_ok = false
		retour_echec()
	_numero += 1
	if _numero >= TOTAL:
		_actif = false
		_label_info.text = "Terminé"
		terminer(_score >= SEUIL, _score)
	else:
		_nouvel_objet()


func _nouvel_objet() -> void:
	_categorie = randi() % 2
	_pop = 1.0
	_label_info.text = "Objet %d / %d     Score : %d" % [_numero + 1, TOTAL, _score]
	queue_redraw()


## Retours visuels (tween, son, particules, secousse...).
func retour_succes() -> void:
	Fx.point()


func retour_echec() -> void:
	Fx.erreur()


func _draw() -> void:
	# Décor : ciel chaleureux et comptoir
	var nuit := GameState.intensite_nuit()
	var haut := Color("60aad6").lerp(Color("121a3a"), nuit)
	var bas := Color("ffe4b8").lerp(Color("565482"), nuit)
	for i in 30:
		var f := float(i) / 29.0
		draw_rect(Rect2(0, i * 24.0, 1280, 25.0), haut.lerp(bas, f))
	draw_rect(Rect2(0, 640, 1280, 80), Fx.BOIS)
	draw_rect(Rect2(0, 632, 1280, 12), Color("c98b5b"))
	draw_rect(Rect2(0, 632, 1280, 4), Fx.JAUNE.darkened(0.15))
	# Bacs
	for cote in 2:
		var g := cote == 0
		var col := couleur_gauche if g else couleur_droite
		var lueur := _lueur_g if g else _lueur_d
		var r := Rect2(130, 390, 300, 180) if g else Rect2(850, 390, 300, 180)
		draw_rect(r, Color(Fx.ARDOISE, 0.9))
		draw_rect(r, col.darkened(0.35))
		draw_rect(Rect2(r.position.x + 8, r.position.y + 8, r.size.x - 16, r.size.y - 16), col.darkened(0.6))
		draw_rect(r, col, false, 4.0)
		if lueur > 0.0:
			draw_rect(r, Color(Fx.VERT if _lueur_ok else Fx.ROUGE, 0.4 * lueur))
		Fx.texte(self, libelle_gauche if g else libelle_droite, Vector2(r.position.x, r.position.y + 62), 36, Fx.CREME, r.size.x)
		draw_rect(Rect2(r.position.x + 50, r.end.y - 64, r.size.x - 100, 40), Fx.ARDOISE)
		draw_rect(Rect2(r.position.x + 50, r.end.y - 64, r.size.x - 100, 40), Fx.CUIVRE, false, 2.0)
		Fx.texte(self, "← / Q" if g else "→ / D", Vector2(r.position.x + 50, r.end.y - 36), 22, Fx.CREME, r.size.x - 100)
	# Objet à trier
	var col2 := couleur_gauche if _categorie == 0 else couleur_droite
	var rayon := 86.0 + _pop * 14.0
	draw_circle(CENTRE, rayon + 18.0, Color(Fx.ARDOISE, 0.85))
	draw_arc(CENTRE, rayon + 18.0, 0, TAU, 40, Fx.CUIVRE, 4.0)
	draw_circle(CENTRE, rayon, col2)
	draw_arc(CENTRE, rayon, 0, TAU, 40, col2.darkened(0.35), 5.0)
	if _categorie == 1:
		draw_circle(CENTRE + Vector2(26, -20), 22, col2.darkened(0.45))
		draw_polyline(PackedVector2Array([CENTRE + Vector2(-14, -34), CENTRE + Vector2(4, -8), CENTRE + Vector2(-14, 12), CENTRE + Vector2(4, 40)]), col2.darkened(0.5), 5.0)
	else:
		draw_circle(CENTRE + Vector2(-26, -28), 16, col2.lightened(0.3))
	Fx.texte(self, "Gauche / droite  (ou Q / D)", Vector2(0, 690), 24, Fx.CREME, 1280)
