extends "res://scripts/base/MinijeuBase.gd"

const TOTAL := 15

var file: Array = []
var index := 0
var courant: Node2D = null
var dessin: Node2D
var etiq_g := "INTACTS"
var etiq_d := "TORDUS"
var col_g: Color
var col_d: Color
var lueur_g := 0.0
var lueur_d := 0.0
var lueur_ok := true


func _installer() -> void:
	libelle_vies = "Chances"
	col_g = Fx.VERT
	col_d = Fx.ROUGE
	if mode == "courrier":
		etiq_g = "URGENT"
		etiq_d = "PROSPECTUS"
		col_g = Fx.CUIVRE
		col_d = Fx.BLEU_POSTE
	for i in TOTAL:
		file.append({"bon": randf() < 0.5, "v": randi() % 3})
	dessin = nouveau_dessin(_dessiner_bacs)
	_suivant()
	info("Triés : 0/%d" % TOTAL)


func _demarrer() -> void:
	pass


func _suivant() -> void:
	var it: Dictionary = file[index]
	var d := Dessin.new()
	d.cb = _dessiner_objet.bind(bool(it["bon"]), int(it["v"]))
	d.position = Vector2(640, 400)
	d.scale = Vector2(0.6, 0.6)
	add_child(d)
	create_tween().tween_property(d, "scale", Vector2.ONE, 0.1)
	courant = d


func _jeu(delta: float) -> void:
	lueur_g = maxf(lueur_g - delta * 2.5, 0.0)
	lueur_d = maxf(lueur_d - delta * 2.5, 0.0)
	if Input.is_action_just_pressed("gauche"):
		_trier(true)
	elif Input.is_action_just_pressed("droite"):
		_trier(false)
	dessin.queue_redraw()


func _trier(gauche: bool) -> void:
	if courant == null:
		return
	var it: Dictionary = file[index]
	var ok := bool(it["bon"]) == gauche
	var c := courant
	courant = null
	var tw := create_tween().set_parallel(true)
	tw.tween_property(c, "position", Vector2(250, 470) if gauche else Vector2(1030, 470), 0.18)
	tw.tween_property(c, "scale", Vector2(0.45, 0.45), 0.18)
	tw.chain().tween_callback(c.queue_free)
	if gauche:
		lueur_g = 1.0
	else:
		lueur_d = 1.0
	lueur_ok = ok
	index += 1
	if ok:
		score += 10
		Fx.point()
	else:
		perdre_vie()
	info("Triés : %d/%d" % [index, TOTAL])
	if fini:
		return
	if index >= TOTAL:
		terminer(true, score)
	else:
		_suivant()


func _dessiner_bacs(d: Node2D) -> void:
	for cote in 2:
		var g := cote == 0
		var col := col_g if g else col_d
		var lueur := lueur_g if g else lueur_d
		var r := Rect2(90, 250, 320, 380) if g else Rect2(870, 250, 320, 380)
		d.draw_rect(r, col.darkened(0.6))
		d.draw_rect(r, col, false, 5.0)
		if lueur > 0.0:
			d.draw_rect(r, Color(Fx.VERT if lueur_ok else Fx.ROUGE, 0.45 * lueur))
		Fx.texte(d, etiq_g if g else etiq_d, Vector2(r.position.x, r.position.y + 50), 38, Fx.CREME, r.size.x)
		Fx.texte(d, "Flèche gauche / Q" if g else "Flèche droite / D", Vector2(r.position.x, r.end.y - 20), 22, Fx.CREME, r.size.x)
	d.draw_rect(Rect2(500, 260, 280, 280), Fx.ARDOISE.lightened(0.08))
	d.draw_rect(Rect2(500, 260, 280, 280), Fx.CUIVRE, false, 3.0)
	for i in TOTAL:
		var c := Fx.VERT if i < index else Fx.ARDOISE.lightened(0.3)
		d.draw_circle(Vector2(330 + i * 40.0, 100), 10, c)


func _dessiner_objet(d: Node2D, bon: bool, v: int) -> void:
	var cr := Fx.CREME
	var cu := Fx.CUIVRE
	var ro := Fx.ROUGE
	if mode == "courrier":
		if bon:
			d.draw_rect(Rect2(-90, -55, 180, 110), cr)
			d.draw_rect(Rect2(-90, -55, 180, 110), ro, false, 6.0)
			d.draw_colored_polygon(PackedVector2Array([Vector2(-90, -55), Vector2(90, -55), Vector2(0, 5)]), cr.darkened(0.12))
			d.draw_polyline(PackedVector2Array([Vector2(-90, -55), Vector2(0, 5), Vector2(90, -55)]), ro, 3.0)
			d.draw_circle(Vector2(0, 5), 20, ro)
			Fx.texte(d, "!", Vector2(-20, 20), 38, cr, 40)
			Fx.texte(d, ["URGENT", "VITE !", "PRIORITÉ"][v], Vector2(-90, 46), 20, ro, 180)
		else:
			var cols := [Fx.VERT, Fx.BLEU_POSTE, cu]
			var c: Color = cols[v]
			d.draw_rect(Rect2(-75, -70, 150, 140), c)
			d.draw_rect(Rect2(-75, -70, 150, 34), cr)
			Fx.texte(d, ["SOLDES", "-50 %", "PROMO !"][v], Vector2(-75, -44), 24, Fx.ARDOISE, 150)
			for i in 3:
				d.draw_rect(Rect2(-60, -18 + i * 28, 120 - i * 25, 10), cr)
		return
	match v:
		0:
			if bon:
				d.draw_rect(Rect2(-50, -35, 90, 75), cr)
				d.draw_arc(Vector2(40, 0), 26, -PI / 2, PI / 2, 16, cr, 10.0)
				d.draw_rect(Rect2(-75, 40, 140, 10), cu)
			else:
				d.draw_colored_polygon(PackedVector2Array([Vector2(-50, -38), Vector2(30, -26), Vector2(44, 40), Vector2(-50, 40)]), cr.darkened(0.25))
				d.draw_polyline(PackedVector2Array([Vector2(-10, -35), Vector2(2, -8), Vector2(-14, 10), Vector2(0, 38)]), ro, 4.0)
				d.draw_arc(Vector2(50, 8), 24, -PI / 2, PI / 2, 16, cr.darkened(0.25), 10.0)
				d.draw_rect(Rect2(-75, 40, 140, 10), cu.darkened(0.4))
		1:
			if bon:
				d.draw_rect(Rect2(-7, -10, 14, 90), cr)
				d.draw_rect(Rect2(-28, -26, 56, 16), cr)
				for dx in [-24.0, 0.0, 24.0]:
					d.draw_rect(Rect2(dx - 5.0, -80, 10, 58), cr)
			else:
				var g := cr.darkened(0.25)
				d.draw_polyline(PackedVector2Array([Vector2(0, -10), Vector2(16, 25), Vector2(-14, 55), Vector2(2, 85)]), g, 14.0)
				d.draw_rect(Rect2(-28, -26, 56, 16), g)
				d.draw_polyline(PackedVector2Array([Vector2(-24, -24), Vector2(-36, -52), Vector2(-20, -80)]), g, 10.0)
				d.draw_line(Vector2(0, -24), Vector2(8, -80), g, 10.0)
				d.draw_polyline(PackedVector2Array([Vector2(24, -24), Vector2(42, -45), Vector2(52, -72)]), g, 10.0)
		_:
			if bon:
				Fx.ellipse(d, Vector2(0, -42), 28, 38, cr)
				d.draw_rect(Rect2(-7, -6, 14, 88), cr)
			else:
				var g2 := cr.darkened(0.25)
				Fx.ellipse(d, Vector2(-12, -44), 28, 36, g2)
				d.draw_circle(Vector2(-18, -50), 8, ro)
				d.draw_polyline(PackedVector2Array([Vector2(-6, -8), Vector2(12, 24), Vector2(-12, 52), Vector2(4, 82)]), g2, 14.0)
