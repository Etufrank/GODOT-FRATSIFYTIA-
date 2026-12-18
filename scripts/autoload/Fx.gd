extends CanvasLayer

var ARDOISE := Color.html("33294a")
var CREME := Color.html("fff1d6")
var CUIVRE := Color.html("e9914f")
var ROUGE := Color.html("d9535a")
var VERT := Color.html("5fa86a")
var BLEU_POSTE := Color.html("5a93a8")

const NOMS_OBJETS := {
	"cle_wagon_poste": "Clé du Wagon-Poste",
	"manuel_mecanicien": "Manuel du mécanicien",
}

var en_transition := false
var _cache: Dictionary = {}
var _flash: ColorRect
var _noir: ColorRect
var _titre: Label
var _toast: Label


class Pop extends Node2D:
	var kind := "cle"
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		if t > 2.0:
			queue_free()

	func _draw() -> void:
		var cu := Color.html("e9914f")
		var cr := Color.html("fff1d6")
		var fond := Color.html("33294a")
		var a := clampf(1.0 - maxf(t - 1.4, 0.0) / 0.6, 0.0, 1.0)
		var k := clampf(t / 0.3, 0.0, 1.0)
		var s := k + sin(k * PI) * 0.25
		for i in 4:
			draw_circle(Vector2.ZERO, (48.0 + i * 18.0 + sin(t * 10.0) * 4.0) * s, Color(cu, 0.16 * a))
		var r := Rect2(-45 * s, -45 * s, 90 * s, 90 * s)
		draw_rect(r, Color(fond, a))
		draw_rect(r, Color(cu, a), false, 3.0)
		if kind == "cle_wagon_poste":
			draw_arc(Vector2(-14, 0) * s, 14 * s, 0.0, TAU, 24, Color(cu, a), 6.0)
			draw_line(Vector2(0, 0) * s, Vector2(28, 0) * s, Color(cu, a), 6.0)
			draw_line(Vector2(18, 0) * s, Vector2(18, 11) * s, Color(cu, a), 5.0)
			draw_line(Vector2(28, 0) * s, Vector2(28, 11) * s, Color(cu, a), 5.0)
		else:
			draw_rect(Rect2(-22 * s, -28 * s, 44 * s, 56 * s), Color(cu, a))
			draw_rect(Rect2(-16 * s, -22 * s, 32 * s, 44 * s), Color(cr, a))
			for i in 3:
				draw_line(Vector2(-10, -12 + i * 12) * s, Vector2(10, -12 + i * 12) * s, Color(fond, a), 3.0)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.size = Vector2(1280, 720)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_noir = ColorRect.new()
	_noir.color = Color(ARDOISE, 0.0)
	_noir.size = Vector2(1280, 720)
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_noir)
	_titre = etiquette("", 64, CUIVRE, Vector2(0, 300), 1280, HORIZONTAL_ALIGNMENT_CENTER)
	_titre.modulate.a = 0.0
	add_child(_titre)


# ---------- Dessin / UI ----------

func texte(d: CanvasItem, t: String, pos: Vector2, taille: int, col: Color, largeur: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	d.draw_string(ThemeDB.fallback_font, pos, t, align, largeur, taille, col)


func ellipse(d: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	d.draw_colored_polygon(pts, col)


# Sprites originaux en pixel art : une lettre = un pixel.
# h coiffe, s peau, e yeux, c habit, d détail, p pantalon, b chaussures, m poils
const CORPS := ["............", "....hhhh....", "...hhhhhh...", "...hssssh...", "...sesses...", "...ssssss...", "....ssss....", "..ccddddcc..", ".cccccccccc.", ".sccccccccs.", ".sccccccccs.", "..cccccccc..", "...cccccc...", "...pp..pp...", "...pp..pp...", "..bbb..bbb.."]
# qui : [coiffe, habit, détail, rangées qui changent]
const PERSOS := {
	"joueur": ["d9443f", "f2c14e", "d9443f", {1: "...hhhhh....", 2: "..hhhhhhhh..", 8: "mccccccccc..", 9: "mmccccccccs.", 10: "mmccccccccs."}],
	"Mireille": ["ffffff", "c9566b", "fff1d6", {0: "...hhhhhh...", 1: "...hhhhhh...", 2: "....hhhh....", 3: "..mmssssmm..", 9: ".scddddddcs.", 10: ".scddddddcs.", 11: "..ddddddcc.."}],
	"Léon": ["2f5d8a", "4f86b5", "c98d4a", {2: "..hhhhhhhhh.", 5: "...smmmms...", 8: ".cddcccccc..", 10: ".sccccccddd.", 11: "..ccccccddd."}],
	"Gustave": ["6b5b53", "d9772f", "8fd0d8", {2: "...ddhhdd...", 5: "...mmmmmm...", 6: "...mmmmmm...", 7: "..ccmmmmcc..", 8: ".ccccmmcccc."}],
	"pnj0": ["5b3a29", "6aa37a", "fff1d6", {}], "pnj1": ["e0a84e", "8a6fb0", "f2c14e", {}],
	"pnj2": ["2d2a3a", "d9775f", "fff1d6", {}], "pnj3": ["b5573f", "5a93a8", "e9914f", {}],
}


func sprite(d: CanvasItem, qui: String, pied: Vector2, px: float, sens := 1.0, rangees := 16, a := 1.0) -> void:
	var fiche: Array = PERSOS.get(qui, PERSOS["pnj0"])
	var couleurs := {"h": Color(fiche[0]), "c": Color(fiche[1]), "d": Color(fiche[2]), "s": Color("f3c9a0"), "e": Color("2b2238"), "p": Color("4a4668"), "b": Color("33283a"), "m": Color("a0704f") if qui == "joueur" else Color("d8d0c8")}
	for y in rangees:
		var ligne: String = fiche[3].get(y, CORPS[y])
		for x in 12:
			var k := ligne[x]
			if k != ".":
				var col: Color = couleurs[k]
				col.a = a
				d.draw_rect(Rect2(pied.x + ((x - 6) if sens > 0 else (5 - x)) * px, pied.y - (rangees - y) * px, px, px), col)


func perso(d: CanvasItem, p: Vector2, _manteau: Color, a: float = 1.0, bob: float = 0.0) -> void:
	sprite(d, "joueur", p + Vector2(0, 30 + bob), 4.0, 1.0, 16, a)


func ciel(d: CanvasItem, t: float, soir: bool) -> void:
	var intensite_nuit := GameState.intensite_nuit()
	if soir:
		intensite_nuit = maxf(intensite_nuit, 0.72)
	var haut := Color("7fc4e0").lerp(Color("18264a"), intensite_nuit)
	var bas := Color("f6dcc0").lerp(Color("536080"), intensite_nuit)
	for i in 12:
		d.draw_rect(Rect2(0, i * 60, 1280, 60), haut.lerp(bas, i / 11.0))
	if intensite_nuit > 0.12:
		for i in 24:
			var x := fposmod(i * 173.0 + t * (4.0 + i % 3), 1280.0)
			var y := 28.0 + fposmod(i * 97.0, 300.0)
			d.draw_circle(Vector2(x, y), 1.5, Color(CREME, intensite_nuit * 0.9))
		d.draw_circle(Vector2(1050, 82), 28, Color("fff1c1", intensite_nuit))
		d.draw_circle(Vector2(1062, 72), 25, Color("26365d", intensite_nuit))
	for i in 34:
		var p := Vector2(fmod(i * 211.0 + t * (10.0 + i % 3 * 9.0), 1500.0) - 110.0, 40.0 + fmod(i * 137.0, 700.0))
		var col := Color(1.0, 0.96, 0.9, lerpf(0.95, 0.42, intensite_nuit))
		for o in [Vector3(0, 0, 40), Vector3(38, 8, 30), Vector3(-36, 10, 28)]:
			ellipse(d, p + Vector2(o.x, o.y), o.z * 1.4, o.z * 0.7, col)


func pixeliser() -> ColorRect:
	var r := ColorRect.new()
	r.size = Vector2(1280, 720)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform sampler2D ecran : hint_screen_texture, filter_nearest;\nvoid fragment() { vec2 g = vec2(640.0, 360.0); COLOR = texture(ecran, (floor(SCREEN_UV * g) + 0.5) / g); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	return r


func train(d: CanvasItem, x: float, y: float, t: float) -> void:
	var ciel := BLEU_POSTE.lerp(CREME, 0.5)
	for w in 2:
		var wx := x + w * 185.0
		var col := CUIVRE.darkened(0.5) if w == 0 else BLEU_POSTE
		d.draw_rect(Rect2(wx, y - 84, 175, 84), col)
		d.draw_rect(Rect2(wx - 4, y - 92, 183, 10), CUIVRE)
		for i in 3:
			d.draw_rect(Rect2(wx + 18 + i * 52, y - 66, 36, 30), ciel)
		for c in [30.0, 140.0]:
			d.draw_circle(Vector2(wx + c, y + 4), 15, ARDOISE.lightened(0.2))
			d.draw_circle(Vector2(wx + c, y + 4), 15, CREME, false, 2.0)
	var lx := x + 370.0
	d.draw_rect(Rect2(lx, y - 74, 190, 74), CUIVRE)
	d.draw_rect(Rect2(lx, y - 112, 62, 112), CUIVRE.darkened(0.25))
	d.draw_rect(Rect2(lx + 8, y - 98, 46, 30), ciel)
	d.draw_rect(Rect2(lx + 125, y - 120, 30, 46), ARDOISE.lightened(0.15))
	d.draw_rect(Rect2(lx + 119, y - 128, 42, 10), CUIVRE.lightened(0.2))
	d.draw_circle(Vector2(lx + 190, y - 38), 24, CUIVRE.lightened(0.15))
	for c in [40.0, 100.0, 160.0]:
		d.draw_circle(Vector2(lx + c, y + 6), 19, ARDOISE.lightened(0.2))
		d.draw_circle(Vector2(lx + c, y + 6), 19, CREME, false, 3.0)
	for i in 5:
		var k := fmod(t * 0.7 + i * 0.2, 1.0)
		d.draw_circle(Vector2(lx + 140 - k * 70, y - 135 - k * 90), 14 + k * 26, Color(CREME, 0.5 * (1.0 - k)))


func etiquette(t: String, taille: int, col: Color, pos: Vector2, larg: float = 0.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", col)
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if larg > 0.0:
		l.custom_minimum_size.x = larg
		l.size.x = larg
		l.horizontal_alignment = align
	return l


func boite_style(fond: Color, bord: Color, rayon: int = 12, epaisseur: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fond
	sb.border_color = bord
	sb.set_border_width_all(epaisseur)
	sb.set_corner_radius_all(rayon)
	return sb


func bouton(t: String, taille: Vector2 = Vector2(320, 64)) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = taille
	b.size = taille
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", CREME)
	b.add_theme_color_override("font_hover_color", ARDOISE)
	b.add_theme_color_override("font_pressed_color", ARDOISE)
	b.add_theme_stylebox_override("normal", boite_style(ARDOISE, CUIVRE))
	b.add_theme_stylebox_override("hover", boite_style(CUIVRE, CREME))
	b.add_theme_stylebox_override("pressed", boite_style(CUIVRE.darkened(0.2), CREME))
	b.add_theme_stylebox_override("focus", boite_style(ARDOISE, CREME))
	return b


func toast(msg: String, duree: float = 2.4) -> void:
	if is_instance_valid(_toast):
		_toast.queue_free()
	var l := etiquette(msg, 22, CREME, Vector2(0, 76))
	var sb := boite_style(Color(ARDOISE, 0.94), CUIVRE, 10, 2)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	l.add_theme_stylebox_override("normal", sb)
	add_child(l)
	_toast = l
	await get_tree().process_frame
	if not is_instance_valid(l):
		return
	l.position.x = (1280.0 - l.size.x) / 2.0
	await get_tree().create_timer(duree).timeout
	if is_instance_valid(l):
		var tw := create_tween()
		tw.tween_property(l, "modulate:a", 0.0, 0.3)
		tw.tween_callback(l.queue_free)


# ---------- Effets visuels ----------

func flash(col: Color, alpha: float = 0.35, duree: float = 0.45) -> void:
	_flash.color = Color(col, alpha)
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, duree)


func secousse(force: float = 8.0, duree: float = 0.3) -> void:
	var cible := get_tree().current_scene as Node2D
	if cible == null:
		return
	if not cible.has_meta("base_pos"):
		cible.set_meta("base_pos", cible.position)
	var base: Vector2 = cible.get_meta("base_pos")
	var tw := create_tween()
	tw.bind_node(cible)
	for i in int(duree / 0.04):
		tw.tween_property(cible, "position", base + Vector2(randf_range(-force, force), randf_range(-force, force)), 0.04)
	tw.tween_property(cible, "position", base, 0.04)


func succes() -> void:
	flash(VERT, 0.3, 0.6)
	jouer([523.0, 659.0, 784.0, 1047.0], 0.1, 0.25)


func echec() -> void:
	flash(ROUGE, 0.2, 0.5)
	secousse(9.0, 0.35)
	jouer([110.0, 82.0], 0.22, 0.32, "carre")


func objet_obtenu(cle: String) -> void:
	tintement()
	var pop := Pop.new()
	pop.kind = cle
	pop.position = Vector2(640, 270)
	add_child(pop)
	var l := etiquette("Objet obtenu : " + str(NOMS_OBJETS.get(cle, cle)), 28, CREME, Vector2(0, 345), 1280, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(l)
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func changer_scene(chemin: String, nom: String = "") -> void:
	if en_transition:
		return
	en_transition = true
	porte()
	var tw := create_tween()
	tw.tween_property(_noir, "color:a", 1.0, 0.25)
	await tw.finished
	GameState.dialogue_actif = false
	get_tree().change_scene_to_file(chemin)
	_titre.text = nom
	_titre.modulate.a = 1.0 if nom != "" else 0.0
	await get_tree().create_timer(0.8 if nom != "" else 0.15).timeout
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(_noir, "color:a", 0.0, 0.3)
	tw2.tween_property(_titre, "modulate:a", 0.0, 0.3)
	await tw2.finished
	en_transition = false


# ---------- Sons (synthétisés) ----------

func _son(freqs: Array, duree: float, vol: float, forme: String) -> AudioStreamWAV:
	var cle := "%s|%s|%s|%s" % [str(freqs), duree, vol, forme]
	if _cache.has(cle):
		return _cache[cle]
	var rate := 22050
	var n := int(rate * duree)
	var data := PackedByteArray()
	data.resize(n * freqs.size() * 2)
	for k in freqs.size():
		var f: float = freqs[k]
		for i in n:
			var t := float(i) / rate
			var env := minf((1.0 - float(i) / n) * 1.6, 1.0) * minf(float(i) / 150.0, 1.0)
			var v := 0.0
			if forme == "bruit":
				v = randf() * 2.0 - 1.0
			elif forme == "carre":
				v = 0.5 if sin(TAU * f * t) > 0.0 else -0.5
			else:
				v = sin(TAU * f * t)
			data.encode_s16((k * n + i) * 2, int(clampf(v * env * vol, -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = data
	_cache[cle] = s
	return s


func jouer(freqs: Array, duree: float = 0.1, vol: float = 0.25, forme: String = "sin") -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _son(freqs, duree, vol, forme)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func bip() -> void:
	jouer([740.0], 0.05, 0.14)


func bip_dialogue() -> void:
	jouer([660.0, 880.0], 0.045, 0.13)


func clic() -> void:
	jouer([520.0], 0.03, 0.15)


func point() -> void:
	jouer([988.0, 1319.0], 0.04, 0.17)


func erreur() -> void:
	jouer([200.0], 0.14, 0.25, "carre")


func tintement() -> void:
	jouer([1760.0, 2349.0, 2093.0], 0.09, 0.2)


func porte() -> void:
	jouer([0.0], 0.35, 0.16, "bruit")
	jouer([110.0, 90.0], 0.15, 0.25)
