extends Node2D
# Vue isométrique 2D en pixel art : la logique reste en coordonnées (x, y).
const K := 76.0 # pixels à l'écran pour 1 unité (100 px logiques)
var lieu: Variant
var t := 0.0
var sieges := []
var debout := []


func _ready() -> void:
	lieu = get_parent()
	lieu.move_child.call_deferred(self, 0)
	var places := [Vector2(290, 625), Vector2(400, 625), Vector2(540, 625), Vector2(650, 625), Vector2(790, 625), Vector2(900, 625), Vector2(180, 290), Vector2(1060, 290)]
	var nb := clampi({"restaurant": 8, "poste": 6, "loco": 3}.get(lieu.decor, 5), 3, 8)
	for i in nb:
		var p: Vector2 = places[i]
		sieges.append([p, 1.0 if i % 2 == 0 else -1.0])
		lieu._mur(p.x - 35, p.y - 30, 70, 55)
	for p in [Vector2(280, 285), Vector2(520, 280), Vector2(760, 280), Vector2(970, 285), Vector2(230, 450), Vector2(1030, 440), Vector2(1100, 560)]:
		debout.append(p)
		lieu._mur(p.x - 18, p.y - 10, 36, 25)
	for n in [lieu.joueur, lieu.pnj, lieu.borne_a, lieu.borne_b, lieu.sortie]:
		if n:
			n.visible = false
	add_child(Fx.pixeliser())
	var textes := Node2D.new()
	textes.name = "Textes"
	textes.draw.connect(_etiquettes.bind(textes))
	add_child(textes)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if has_node("Textes"):
		$Textes.queue_redraw()


func iso(p: Vector2, h := 0.0) -> Vector2:
	var u := (p.x - 640.0) / 100.0
	var v := (p.y - 470.0) / 100.0
	return Vector2(640.0 + (u - v) * K, 400.0 + (u + v) * K * 0.5 - h)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c, d]), col)


# boîte isométrique : centre, largeur, profondeur, hauteur, altitude
func _boite(p: Vector2, l: float, q: float, h: float, col: Color, z := 0.0) -> void:
	var a := p + Vector2(-l, -q) / 2.0
	var b := p + Vector2(l, -q) / 2.0
	var c := p + Vector2(l, q) / 2.0
	var d := p + Vector2(-l, q) / 2.0
	_quad(iso(d, z), iso(c, z), iso(c, z + h), iso(d, z + h), col.darkened(0.2))
	_quad(iso(b, z), iso(c, z), iso(c, z + h), iso(b, z + h), col.darkened(0.35))
	_quad(iso(a, z + h), iso(b, z + h), iso(c, z + h), iso(d, z + h), col)


#func _rails(y: float, h: float) -> void:
	#_quad(iso(Vector2(-600, y - 70), h), iso(Vector2(1900, y - 70), h), iso(Vector2(1900, y + 70), h), iso(Vector2(-600, y + 70), h), Color("8a6a58"))
	#for i in 60: # traverses qui défilent
		#var x := -600.0 + fmod(i * 42.0 - t * 160.0 + 25200.0, 2520.0)
		#draw_line(iso(Vector2(x, y - 62), h), iso(Vector2(x, y + 62), h), Color("5a3f3a"), 7.0)
		#if i % 6 == 0:
			#draw_line(iso(Vector2(i * 42.0 - 600, y), h), iso(Vector2(i * 42.0 - 600, y), h - 400), Color("6b4c46"), 12.0)
	#for dy in [-40.0, 40.0]:
		#draw_line(iso(Vector2(-600, y + dy), h + 4), iso(Vector2(1900, y + dy), h + 4), Color("d9d4c7"), 5.0)


func _draw() -> void:
	Fx.ciel(self, t, false)
	for m in [Vector2(90, 600), Vector2(1180, 130), Vector2(1240, 210), Vector2(210, 680)]: # îles flottantes
		draw_colored_polygon(PackedVector2Array([m + Vector2(-150, 0), m + Vector2(150, 0), m + Vector2(20, 130)]), Color("a9745b"))
		Fx.ellipse(self, m, 155, 45, Color("8fbf63"))
		for i in 5:
			var a: Vector2 = m + Vector2(i * 52 - 105, (i % 2) * 18 - 5)
			for k in 3:
				draw_colored_polygon(PackedVector2Array([a + Vector2(-22 + k * 4, -k * 18), a + Vector2(22 - k * 4, -k * 18), a + Vector2(0, -38 - k * 18)]), Color("3f7f5a") if i % 3 else Color("e08a45"))
	#_rails(470, -75)
	#_rails(880, -75)
	#for x in [-240.0, 1520.0]: # wagons voisins
		#_boite(Vector2(x, 470), 400, 440, 100, Color("c96a50"), -50)
	_boite(Vector2(640, 470), 1290, 450, 45, Color("6d4550"), -45) # châssis
	for x in [120.0, 260.0, 1020.0, 1160.0]:
		var r := iso(Vector2(x, 695), -55)
		draw_circle(r, 22, Color("33283a"))
		draw_circle(r, 8, Color("d9a35b"))
	var sol: Color = Color({"restaurant": "c98d62", "poste": "b9a077", "loco": "8b8793"}.get(lieu.decor, "c98d62"))
	var mur: Color = Color({"restaurant": "c9604c", "poste": "4f7f8f", "loco": "8a5a50"}.get(lieu.decor, "c9604c"))
	_quad(iso(Vector2(0, 250)), iso(Vector2(1280, 250)), iso(Vector2(1280, 690)), iso(Vector2(0, 690)), sol)
	for i in range(1, 11):
		draw_line(iso(Vector2(0, 250 + i * 40)), iso(Vector2(1280, 250 + i * 40)), sol.darkened(0.12), 3.0)
	_quad(iso(Vector2(0, 430)), iso(Vector2(1280, 430)), iso(Vector2(1280, 510)), iso(Vector2(0, 510)), Color("a8434a"))
	# deux grandes parois avec fenêtres sur les nuages
	for paroi in [[Vector2(0, 250), Vector2(1280, 250), 8, mur], [Vector2(0, 690), Vector2(0, 250), 3, mur.darkened(0.2)]]:
		var a: Vector2 = paroi[0]
		var b: Vector2 = paroi[1]
		var c: Color = paroi[3]
		_quad(iso(a), iso(b), iso(b, 110), iso(a, 110), c)
		for i in int(paroi[2]):
			var g: Vector2 = a.lerp(b, (i + 0.15) / paroi[2])
			var d: Vector2 = a.lerp(b, (i + 0.85) / paroi[2])
			_quad(iso(g, 40), iso(d, 40), iso(d, 92), iso(g, 92), Color("aee0ee"))
			Fx.ellipse(self, iso(g.lerp(d, fmod(t * 0.15 + i * 0.3, 1.0)), 62), 14, 7, Color("fff6e4"))
			draw_polyline(PackedVector2Array([iso(g, 40), iso(d, 40), iso(d, 92), iso(g, 92), iso(g, 40)]), Color("f2d8a8"), 4.0)
		draw_line(iso(a, 110), iso(b, 110), Color("6d4550"), 12.0)
	# objets et personnages, triés par profondeur
	var liste := []
	for s in sieges:
		liste.append([s[0], "siege", s[1]])
	for i in debout.size():
		liste.append([debout[i], "pnj%d" % (i % 4), 1.0])
	liste.append([lieu.pnj.position, lieu.pnj_nom, 1.0])
	liste.append([lieu.joueur.position, "joueur", -1.0 if lieu.joueur.velocity.x - lieu.joueur.velocity.y < 0 else 1.0])
	for b in [lieu.borne_a, lieu.borne_b]:
		liste.append([b.position, "borne", 1.0])
	if lieu.sortie:
		liste.append([lieu.sortie.position, "porte", 1.0])
	liste.sort_custom(func(a, b): return a[0].x + a[0].y < b[0].x + b[0].y)
	for e in liste:
		var p: Vector2 = e[0]
		match e[1]:
			"siege":
				var sens: float = e[2]
				var dos := p - Vector2(30 * sens, 0)
				if sens > 0:
					_boite(dos, 16, 62, 58, Color("3f7482"))
				_boite(p, 58, 62, 20, Color("5a98a0"))
				Fx.sprite(self, "pnj%d" % (int(p.x / 100) % 4), iso(p, 14), 3.0, sens, 13)
				if sens < 0:
					_boite(dos, 16, 62, 42, Color("3f7482"))
			"borne":
				_boite(p, 65, 45, 55, Color("e8b04f"))
				_boite(p, 40, 25, 20, Color("5a98a0"), 55)
			"porte":
				_boite(p, 20, 90, 105, Color("8a5a44"))
			_:
				var saut := absf(sin(t * 11.0)) * 5.0 if e[1] == "joueur" and lieu.joueur.velocity.length() > 5.0 else 0.0
				Fx.ellipse(self, iso(p), 18, 8, Color(0, 0, 0, 0.25))
				Fx.sprite(self, e[1], iso(p, saut), 3.0 if e[1].begins_with("pnj") and e[1].length() == 4 else 4.0, e[2])
	for bord in [[Vector2(0, 690), Vector2(1280, 690)], [Vector2(1280, 690), Vector2(1280, 250)]]: # parois avant, basses
		_quad(iso(bord[0]), iso(bord[1]), iso(bord[1], 18), iso(bord[0], 18), mur.darkened(0.1))
		draw_line(iso(bord[0], 18), iso(bord[1], 18), Color("f2d8a8"), 5.0)


func _etiquettes(n: Node2D) -> void:
	var cibles := [[lieu.pnj, lieu.pnj_nom], [lieu.borne_a, lieu.borne_a.nom_affiche], [lieu.borne_b, lieu.borne_b.nom_affiche]]
	if lieu.sortie:
		cibles.append([lieu.sortie, "Sortie"])
	for c in cibles:
		var o: Variant = c[0]
		var texte: String = c[1]
		if o.proche:
			texte += "  [E]"
		elif o == lieu.pnj and o.alerte:
			texte += "  !"
		var p := iso(o.position, 100)
		n.draw_rect(Rect2(p.x - 90, p.y - 17, 180, 24), Color(0.2, 0.15, 0.25, 0.8))
		Fx.texte(n, texte, p + Vector2(-90, 1), 16, Fx.CREME, 180)
