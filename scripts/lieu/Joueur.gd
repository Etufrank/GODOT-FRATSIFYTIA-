extends CharacterBody2D

const PERSOS = preload("res://scripts/Persos.gd")
const VITESSE := 240.0

var t := 0.0
var cible: Variant = null


func _ready() -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, 20)
	cs.shape = r
	cs.position = Vector2(0, 14)
	add_child(cs)
	add_to_group("joueur")


func _physics_process(delta: float) -> void:
	t += delta
	if GameState.dialogue_actif or Fx.en_transition:
		velocity = Vector2.ZERO
	else:
		velocity = Input.get_vector("gauche", "droite", "haut", "bas").rotated(-PI / 4) * VITESSE
	move_and_slide()
	_maj_cible()
	queue_redraw()


func _maj_cible() -> void:
	var meilleur: Variant = null
	var dmin := 100000.0
	for n in get_tree().get_nodes_in_group("interactif"):
		var o: Variant = n
		var d := global_position.distance_to(o.global_position)
		if d <= o.portee and d < dmin:
			dmin = d
			meilleur = o
	if meilleur != cible:
		if is_instance_valid(cible):
			cible.proche = false
		cible = meilleur
		if cible != null:
			cible.proche = true


func _unhandled_input(event: InputEvent) -> void:
	if GameState.dialogue_actif or Fx.en_transition:
		return
	if event.is_action_pressed("lampe"):
		var lieu := get_parent()
		if lieu.has_method("basculer_lampe"):
			get_viewport().set_input_as_handled()
			lieu.basculer_lampe()
		return
	if not event.is_action_pressed("interagir"):
		return
	if Engine.get_process_frames() == GameState.dialogue_ferme_frame:
		return
	if cible != null and is_instance_valid(cible):
		get_viewport().set_input_as_handled()
		cible.interagir(self)


func _draw() -> void:
	var bob := sin(t * 14.0) * 2.0 if velocity.length() > 5.0 else 0.0
	PERSOS.dessiner(self, "joueur", bob)
