class_name Sortie
extends Area2D
## Passage vers une autre scène. Se déclenche quand le joueur entre dans la zone.
##
## destination      : scène à rejoindre (fichier .tscn)
## point_arrivee    : nom du Marker2D où apparaît le joueur dans cette scène
## drapeau_requis   : drapeau à posséder pour passer (vide = toujours ouvert)
## drapeaux_requis  : liste de drapeaux à posséder (en plus de drapeau_requis)
## objet_requis     : objet à posséder pour passer (vide = aucun)
## message_bloque   : réplique affichée quand le passage est fermé

@export_file("*.tscn") var destination := ""
@export var point_arrivee := "Depart"
@export var libelle := "Sortie"
@export var nom_destination := ""
@export var drapeau_requis := ""
@export var drapeaux_requis: Array = []
@export var objet_requis := ""
@export var message_bloque := "Ce passage est fermé pour le moment."
@export var msg_objet := "Il te manque un objet pour ouvrir cette porte."
@export var taille := Vector2(160, 160)

var proche := false
var t := 0.0


func _ready() -> void:
	add_to_group("sortie")
	var forme: CollisionShape2D = $Forme
	var rectangle := RectangleShape2D.new()
	rectangle.size = taille
	forme.shape = rectangle
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	if visible:
		queue_redraw()


func raison_verrou() -> String:
	if drapeau_requis != "" and not GameState.a_drapeau(drapeau_requis):
		return message_bloque
	for f in drapeaux_requis:
		if not GameState.a_drapeau(str(f)):
			return message_bloque
	if objet_requis != "" and not GameState.a_objet(objet_requis):
		return msg_objet
	return ""


func verrouillee() -> bool:
	return raison_verrou() != ""


func interagir() -> void:
	var r := raison_verrou()
	if r != "":
		Fx.erreur()
		Fx.toast(r)
		return
	passage()


func passage() -> void:
	if destination == "":
		Dialogue.dire("", "Ce lieu reste à construire.")
		return
	GameState.point_arrivee = point_arrivee
	GameState.retour_valide = false
	Transition.aller_vers(destination, 0.35, nom_destination)


func _on_body_entered(corps: Node2D) -> void:
	if not corps.is_in_group("joueur"):
		return
	if Transition.occupe or Fx.en_transition:
		return
	var r := raison_verrou()
	if r != "":
		Fx.erreur()
		Fx.toast(r)
		return
	passage()


func _draw() -> void:
	# Version carte : plaque compacte posée au-dessus de la zone, pour laisser le train visible.
	var ouvert := not verrouillee()
	var larg := minf(taille.x, 250.0)
	var x0 := -larg / 2.0
	var y1 := -taille.y / 2.0
	var y0 := y1 - 64.0
	var bord := Fx.CUIVRE if ouvert else Fx.ARDOISE_CLAIR
	var lampe := Fx.VERT if ouvert else Fx.ROUGE
	draw_rect(Rect2(x0, y0, larg, 64), Color(0.18, 0.14, 0.22, 0.9))
	draw_rect(Rect2(x0 + 6, y0 + 6, larg - 12, 30), bord)
	draw_rect(Rect2(x0, y0, larg, 64), bord, false, 4.0)
	Fx.texte(self, libelle, Vector2(x0, y0 + 31), 22, Fx.ARDOISE if ouvert else Fx.CREME, larg)
	draw_circle(Vector2(x0 + 22, y0 + 50), 7, lampe)
	if ouvert:
		draw_circle(Vector2(x0 + 22, y0 + 50), 11.0 + sin(t * 5.0) * 3.0, Color(lampe, 0.3))
	Fx.texte(self, "Entrer  [E]" if ouvert else "Verrouillé", Vector2(x0 + 14, y0 + 57), 17, Fx.CREME, larg - 20)
	# Petit pointeur vers le wagon
	draw_colored_polygon(PackedVector2Array([Vector2(-9, y1), Vector2(9, y1), Vector2(0, y1 + 10)]), bord)
