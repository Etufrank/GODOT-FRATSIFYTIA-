class_name Joueur
extends CharacterBody2D
## Personnage contrôlé par le joueur.
## Déplacement : flèches ou ZQSD (dans le repère isométrique pour les wagons).
## Interaction : E, Espace ou Entrée. Lampe-tempête : F (locomotive).

@export var vitesse := 240.0
@export var sprite := "joueur"

var t := 0.0
var _derniere_dir := Vector2.RIGHT


func _ready() -> void:
	add_to_group("joueur")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var zone: Area2D = $ZoneInteraction
	zone.area_entered.connect(_on_zone_area_entered)
	zone.area_exited.connect(_on_zone_area_exited)


func _physics_process(delta: float) -> void:
	t += delta
	if Dialogue.actif or Transition.occupe or Fx.en_transition or GameState.dialogue_actif:
		velocity = Vector2.ZERO
	else:
		var entree := Input.get_vector("gauche", "droite", "haut", "bas")
		if entree.length() > 0.1:
			_derniere_dir = entree
		velocity = entree.rotated(-PI / 4.0) * vitesse
	move_and_slide()
	if visible:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if Dialogue.actif or Transition.occupe or Fx.en_transition or GameState.dialogue_actif:
		return
	if event.is_action_pressed("lampe"):
		var lieu := get_parent()
		if lieu != null and lieu.has_method("basculer_lampe"):
			get_viewport().set_input_as_handled()
			lieu.basculer_lampe()
		return
	if not event.is_action_pressed("interagir"):
		return
	if Engine.get_process_frames() == GameState.dialogue_ferme_frame:
		return
	var zone: Area2D = $ZoneInteraction
	for cible in zone.get_overlapping_areas():
		if cible.has_method("interagir"):
			get_viewport().set_input_as_handled()
			cible.interagir()
			return


func _on_zone_area_entered(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(true)


func _on_zone_area_exited(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(false)


func _draw() -> void:
	# Version vue de dessus (carte) : sprite du joueur.
	var bob := sin(t * 14.0) * 2.0 if velocity.length() > 5.0 else 0.0
	var frame := 3 + int(t * 10.0) % 4 if velocity.length() > 5.0 else int(t * 2.0) % 3
	var flip := _derniere_dir.x < -0.1
	Fx.ellipse(self, Vector2(0, 26), 26, 9, Color(0, 0, 0, 0.25))
	Persos.dessiner_perso(self, sprite, Vector2(0, 30 + bob), 2.0, flip, frame)
