extends CanvasLayer
# Vue isométrique 3D posée sur la logique 2D (100 px = 1 unité).
# Si un .glb manque, une forme simple le remplace.
const TEINTES := ["e8734a", "4f9d8f", "f2b84b", "7a6fb0", "d65f73", "5b8c5a"]
var lieu: Variant
var monde: Node3D
var suivis := []
var t := 0.0


func _ready() -> void:
	lieu = get_parent()
	layer = -1
	var boite := SubViewportContainer.new()
	boite.size = Vector2(1280, 720)
	boite.stretch = true
	boite.stretch_shrink = 2 # rendu pixelisé
	boite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(boite)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	boite.add_child(vp)
	monde = Node3D.new()
	vp.add_child(monde)
	_ambiance()
	_decor()
	_acteurs()


func _ambiance() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9fd8e8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9d6ff")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	monde.add_child(we)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-50, 20, 0)
	soleil.light_color = Color("ffe3b0")
	soleil.shadow_enabled = true
	monde.add_child(soleil)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 10.5
	cam.rotation_degrees = Vector3(-35.264, 45, 0)
	cam.position = Vector3(6.4, 0.5, 4.5) + cam.basis.z * 20.0
	monde.add_child(cam)


func _forme(mesh: Mesh, pos: Vector3, couleur: String, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(couleur)
	mat.roughness = 1.0
	m.material_override = mat
	m.position = pos
	(parent if parent else monde).add_child(m)
	return m


func _bloc(taille: Vector3, pos: Vector3, couleur: String, parent: Node3D = null) -> void:
	var b := BoxMesh.new()
	b.size = taille
	_forme(b, pos, couleur, parent)


func _cone(r: float, h: float, pos: Vector3, couleur: String, parent: Node3D, haut := 0.0) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = haut
	c.height = h
	c.radial_segments = 7
	_forme(c, pos, couleur, parent)


func _boule(r: float, pos: Vector3, couleur: String, parent: Node3D = null) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 8
	s.rings = 4
	_forme(s, pos, couleur, parent)


func _modele(chemin: String, pos: Vector3, anim := "idle") -> Node3D:
	var n := Node3D.new()
	n.position = pos
	monde.add_child(n)
	var f := "res://assets/%s.glb" % chemin
	if not ResourceLoader.exists(f):
		return n
	var scene: Node = load(f).instantiate()
	n.add_child(scene)
	for a in scene.find_children("*", "AnimationPlayer", true, false):
		for nom in a.get_animation_list():
			if anim in nom.to_lower():
				a.play(nom)
				break
	return n


func _perso(fichier: String, pos: Vector3, couleur: String, assis := false) -> Node3D:
	var n := _modele("persos/" + fichier, pos, "sit" if assis else "idle")
	if n.get_child_count() == 0: # personnage de remplacement
		_cone(0.26, 0.55, Vector3(0, 0.32, 0), couleur, n, 0.14)
		_boule(0.23, Vector3(0, 0.78, 0), "f6d7b0", n)
		_cone(0.25, 0.22, Vector3(0, 1.02, 0), couleur, n)
		for x in [-0.07, 0.09]:
			_boule(0.035, Vector3(x, 0.8, 0.21), "2b2d42", n)
	return n


func _decor() -> void:
	var sols := {"restaurant": "c98b5b", "poste": "b89b72", "loco": "7d8597"}
	var murs := {"restaurant": "d9694c", "poste": "4f7f9d", "loco": "8a5a44"}
	_bloc(Vector3(12.8, 0.4, 4.7), Vector3(6.4, -0.2, 4.75), sols.get(lieu.decor, "c98b5b"))
	var mur: String = murs.get(lieu.decor, "d9694c")
	_bloc(Vector3(12.8, 0.6, 0.15), Vector3(6.4, 0.3, 2.35), mur)
	_bloc(Vector3(12.8, 0.15, 0.2), Vector3(6.4, 1.75, 2.35), mur)
	_bloc(Vector3(0.15, 0.6, 4.7), Vector3(0, 0.3, 4.75), mur)
	for i in 9: # montants des grandes fenêtres
		_bloc(Vector3(0.18, 1.2, 0.18), Vector3(i * 1.6, 1.15, 2.35), mur)
	for i in 14: # paysage : collines, sapins, nuages
		var p := Vector3(i * 1.5 - 5.0, -2.2, -0.8 - (i % 3) * 1.4)
		_boule(1.7, p, ["8fbf5f", "6fa858", "b5c95a"][i % 3])
		var a := _modele("nature/arbre", p + Vector3(0.2, 1.5, 0.3))
		if a.get_child_count() == 0:
			_cone(0.12, 0.4, Vector3(0, 0.2, 0), "7a5238", a, 0.1)
			_cone(0.55, 1.1, Vector3(0, 0.9, 0), "2f7d5b" if i % 2 else "e39a3b", a)
	for i in 16:
		for k in 3:
			_boule(0.7 - k * 0.12, Vector3(i * 1.3 - 3.0 + k * 0.6, -2.0, 9.0 + (i % 3)), "fff6e9")
	# Sièges : 3 à 8 par wagon, avec leurs passagers
	var nb := clampi({"restaurant": 8, "poste": 5, "loco": 3}.get(lieu.decor, 6), 3, 8)
	for i in nb:
		var x := 3.0 + i * 1.15
		var s := _modele("meubles/siege", Vector3(x, 0, 6.4))
		if s.get_child_count() == 0:
			_bloc(Vector3(0.75, 0.3, 0.6), Vector3(0, 0.15, 0), "3f6c8f", s)
			_bloc(Vector3(0.75, 0.75, 0.15), Vector3(0, 0.6, -0.3), "3f6c8f", s)
		_perso("pnj_%d" % (i % 6 + 1), Vector3(x, 0.25, 6.45), TEINTES[i % 6], true)
		lieu._mur(x * 100 - 40, 610, 80, 60)
	# Voyageurs debout
	var debout := [Vector2(1.7, 2.9), Vector2(2.6, 3.1), Vector2(5.2, 2.9), Vector2(7.6, 2.9), Vector2(10.3, 3.0), Vector2(11.3, 3.3), Vector2(2.4, 4.6), Vector2(10.2, 4.7)]
	for i in debout.size():
		var p: Vector2 = debout[i]
		var n := _perso("pnj_%d" % (i % 6 + 1), Vector3(p.x, 0, p.y), TEINTES[(i + 2) % 6])
		n.rotation.y = 0.8 if i % 2 else -0.2
		lieu._mur(p.x * 100 - 18, p.y * 100 - 10, 36, 30)


func _etiquette(texte: String, h: float, parent: Node3D) -> Label3D:
	var l := Label3D.new()
	l.text = texte
	l.position.y = h
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 48
	l.pixel_size = 0.006
	l.outline_size = 16
	parent.add_child(l)
	return l


func _suivre(source: Node2D, noeud: Node3D, nom: String) -> void:
	source.visible = false
	if nom != "":
		_etiquette(nom, 1.45, noeud)
	suivis.append([source, noeud, _etiquette("", 1.85, noeud)])


func _acteurs() -> void:
	_suivre(lieu.joueur, _perso("joueur", Vector3.ZERO, "e63946"), "")
	_suivre(lieu.pnj, _perso("chef", Vector3.ZERO, "ffffff"), lieu.pnj_nom)
	for b in [lieu.borne_a, lieu.borne_b]:
		var n := _modele("meubles/borne", Vector3.ZERO)
		if n.get_child_count() == 0:
			_bloc(Vector3(0.8, 0.8, 0.5), Vector3(0, 0.4, 0), "f2b84b", n)
		_suivre(b, n, b.nom_affiche)
	if lieu.sortie:
		var porte := _modele("meubles/porte", Vector3.ZERO)
		if porte.get_child_count() == 0:
			_bloc(Vector3(0.2, 1.3, 0.9), Vector3(0.25, 0.65, 0), "8a5a44", porte)
		_suivre(lieu.sortie, porte, "Sortie")


func _process(delta: float) -> void:
	t += delta
	for s in suivis:
		var src: Variant = s[0]
		var n: Node3D = s[1]
		var avant := n.position
		n.position = Vector3(src.position.x / 100.0, 0, src.position.y / 100.0)
		if src == lieu.joueur and src.velocity.length() > 5.0:
			n.rotation.y = atan2(src.velocity.x, src.velocity.y)
			n.position.y = absf(sin(t * 12.0)) * 0.1
		var marque := "E" if src != lieu.joueur and src.proche else ""
		if src == lieu.pnj and src.alerte and marque == "":
			marque = "!"
		s[2].text = marque
