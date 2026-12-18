extends CanvasLayer
## Effets visuels, sons et petites briques d'interface (autoload « Fx »).
## Palette chaleureuse inspirée de A Short Hike : prune, crème, cuivre, vert tendre.

var ARDOISE := Color.html("2e2438")
var ARDOISE_CLAIR := Color.html("453758")
var CREME := Color.html("fff1d6")
var CUIVRE := Color.html("f08a4b")
var CUIVRE_FONCE := Color.html("c96a34")
var ROUGE := Color.html("d9535a")
var VERT := Color.html("6fbf73")
var VERT_FONCE := Color.html("3f8a5a")
var BLEU_POSTE := Color.html("5a9fb8")
var JAUNE := Color.html("ffd166")
var ROSE := Color.html("f4a6b8")
var BOIS := Color.html("8a5a3c")
var NUIT := Color.html("1b2444")

const NOMS_OBJETS := {
	"cle_wagon_poste": "Clé du Wagon-Poste",
	"manuel_mecanicien": "Manuel du mécanicien",
}

var en_transition := false
var police: Font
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
		var cu := Color.html("f08a4b")
		var cr := Color.html("fff1d6")
		var fond := Color.html("2e2438")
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
	if ResourceLoader.exists("res://assets/fonts/PixelifySans.ttf"):
		police = load("res://assets/fonts/PixelifySans.ttf")
	if police == null:
		police = ThemeDB.fallback_font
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
	d.draw_string(police, pos, t, align, largeur, taille, col)


func ellipse(d: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	d.draw_colored_polygon(pts, col)


func etiquette(t: String, taille: int, col: Color, pos: Vector2, larg: float = 0.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", police)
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
	sb.shadow_color = Color(0.08, 0.05, 0.12, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
	return sb


func bouton(t: String, taille: Vector2 = Vector2(320, 64)) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = taille
	b.size = taille
	b.add_theme_font_override("font", police)
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", CREME)
	b.add_theme_color_override("font_hover_color", ARDOISE)
	b.add_theme_color_override("font_pressed_color", ARDOISE)
	b.add_theme_color_override("font_focus_color", CREME)
	b.add_theme_stylebox_override("normal", boite_style(ARDOISE, CUIVRE, 14, 3))
	b.add_theme_stylebox_override("hover", boite_style(CUIVRE, CREME, 14, 3))
	b.add_theme_stylebox_override("pressed", boite_style(CUIVRE_FONCE, CREME, 14, 3))
	b.add_theme_stylebox_override("focus", boite_style(ARDOISE, CREME, 14, 3))
	b.mouse_entered.connect(func() -> void: clic())
	return b


func panneau(pos: Vector2, taille: Vector2, fond: Color = Color(0.18, 0.14, 0.22, 0.94), bord: Color = CUIVRE, rayon: int = 16, epaisseur: int = 3) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = taille
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", boite_style(fond, bord, rayon, epaisseur))
	return p


func toast(msg: String, duree: float = 2.4) -> void:
	if is_instance_valid(_toast):
		_toast.queue_free()
	var l := etiquette(msg, 24, CREME, Vector2(0, 76))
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
	var l := etiquette("Objet obtenu : " + str(NOMS_OBJETS.get(cle, cle)), 30, CREME, Vector2(0, 345), 1280, HORIZONTAL_ALIGNMENT_CENTER)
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
