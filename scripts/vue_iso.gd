class_name VueIso
extends Node2D
## Vue isométrique 2D en pixel art d'un wagon de L'Express des Nuages.
## Tout est dessiné en 2D (Node2D + _draw) : aucun nœud 3D.
## Les entités (joueur, PNJ, bornes, porte) gardent leurs coordonnées logiques
## (x : 0..1280, y : 250..690) ; cette vue les projette en isométrique.

const TW := 128.0
const TH := 64.0
const OX := 480.0
const OY := 215.0
const WALL_H := 190.0
const ECHELLE := 2.0
const FLOOR_Y0 := 250.0
const FLOOR_H := 440.0
const U_MAX := 10.0
const V_MAX := 5.0

var lieu: Node
var decor := "restaurant"
var t := 0.0

var sieges: Array = []
var tables: Array = []
var meubles: Array = []
var debout: Array = []
var rugs: Array = []
var obstacles: Array = []

var textes: Node2D
var _ombre: Polygon2D
var _halo: Polygon2D
var _rayon := 0.0

## Obscurité de la locomotive : un voile sombre percé d'un disque de lumière autour du joueur.
const SHADER_OMBRE := """
shader_type canvas_item;
uniform vec2 centre = vec2(640.0, 360.0);
uniform float rayon = 0.0;
uniform float obscurite = 0.80;
varying vec2 lpos;
void vertex() { lpos = VERTEX; }
void fragment() {
	vec2 q = (lpos - centre) * vec2(1.0, 1.65);
	float d = length(q);
	float k = rayon > 4.0 ? smoothstep(rayon * 0.35, rayon, d) : 1.0;
	COLOR = vec4(0.03, 0.05, 0.12, obscurite * k);
}
"""

## Halo chaud additif : la lumière de la lampe-tempête teinte ce qu'elle éclaire.
const SHADER_HALO := """
shader_type canvas_item;
render_mode blend_add;
uniform vec2 centre = vec2(640.0, 360.0);
uniform float rayon = 0.0;
varying vec2 lpos;
void vertex() { lpos = VERTEX; }
void fragment() {
	vec2 q = (lpos - centre) * vec2(1.0, 1.65);
	float g = rayon > 4.0 ? 1.0 - smoothstep(0.0, rayon, length(q)) : 0.0;
	COLOR = vec4(1.0, 0.72, 0.36, 0.30 * g * g);
}
"""


func _ready() -> void:
	lieu = get_parent()
	decor = str(lieu.get("decor")) if lieu.get("decor") != null else "restaurant"
	_configurer()
	_retirer_debout_sous_pnj()
	lieu.move_child.call_deferred(self, 0)
	# Les nœuds logiques restent actifs (collisions, interaction) mais invisibles :
	# c'est cette vue qui les dessine en perspective isométrique.
	# IMPORTANT : tous les PNJ (principaux ET passagers) doivent être cachés, sinon
	# ils sont dessinés deux fois : une fois ici, une fois à plat à leur position logique.
	for n in lieu.get_children():
		if n is Joueur or n is Interactif or n is Sortie:
			n.visible = false
	_creer_lampe()
	textes = Node2D.new()
	textes.name = "Textes"
	textes.draw.connect(_dessiner_textes)
	add_child(textes)


func _silhouette() -> PackedVector2Array:
	return PackedVector2Array([
		iso_grid(0, 0, WALL_H), iso_grid(U_MAX, 0, WALL_H), iso_grid(U_MAX, 0, 0),
		iso_grid(U_MAX, V_MAX, 26), iso_grid(0, V_MAX, 26), iso_grid(0, V_MAX, WALL_H),
	])


func _creer_lampe() -> void:
	var sh_ombre := Shader.new()
	sh_ombre.code = SHADER_OMBRE
	var m1 := ShaderMaterial.new()
	m1.shader = sh_ombre
	_ombre = Polygon2D.new()
	_ombre.name = "Ombre"
	_ombre.polygon = _silhouette()
	_ombre.material = m1
	_ombre.visible = false
	add_child(_ombre)
	var sh_halo := Shader.new()
	sh_halo.code = SHADER_HALO
	var m2 := ShaderMaterial.new()
	m2.shader = sh_halo
	_halo = Polygon2D.new()
	_halo.name = "Halo"
	_halo.polygon = _silhouette()
	_halo.material = m2
	_halo.visible = false
	add_child(_halo)


func _maj_lampe(delta: float) -> void:
	var sombre := decor == "loco" and not GameState.a_drapeau("chaudiere_reparee")
	_ombre.visible = sombre
	_halo.visible = sombre
	if not sombre:
		return
	var allumee := bool(lieu.get("lampe_allumee"))
	# Éteinte : un tout petit cercle de visibilité autour du joueur, pour ne pas le perdre.
	var cible := 340.0 if allumee else 60.0
	_rayon = lerpf(_rayon, cible, clampf(delta * 8.0, 0.0, 1.0))
	var j: Variant = lieu.get("joueur")
	var centre := Vector2(640, 380)
	if j != null:
		centre = iso(j.position, 40.0)
	var vacille := 1.0 + 0.025 * sin(t * 17.0) + 0.015 * sin(t * 29.0) if allumee else 1.0
	for m in [_ombre.material, _halo.material]:
		var mat := m as ShaderMaterial
		mat.set_shader_parameter("centre", centre)
		mat.set_shader_parameter("rayon", _rayon * vacille if allumee else _rayon)
	(_halo.material as ShaderMaterial).set_shader_parameter("rayon", _rayon * vacille if allumee else 0.0)


func _configurer() -> void:
	match decor:
		"poste":
			sieges = [
				{"u": 1.3, "v": 2.0, "face": 1, "sprite": "pass_prof"},
				{"u": 3.7, "v": 2.0, "face": -1, "sprite": "pass_jeune"},
				{"u": 5.3, "v": 3.4, "face": 1, "sprite": "pass_curieux"},
				{"u": 7.7, "v": 3.4, "face": -1, "sprite": "pass_rose"},
				{"u": 8.3, "v": 1.3, "face": 1, "sprite": "pass_casquette"},
			]
			tables = [
				{"u": 2.5, "v": 2.0, "nom": "table_rect2"},
				{"u": 6.5, "v": 3.4, "nom": "table_rect3"},
				{"u": 8.3, "v": 2.3, "nom": "table_rect"},
			]
			meubles = [
				{"u": 0.5, "v": 0.5, "nom": "shelf"},
				{"u": 9.5, "v": 0.5, "nom": "cabinet2"},
				{"u": 0.4, "v": 4.6, "nom": "crate"},
				{"u": 9.6, "v": 4.5, "nom": "barrel"},
				{"u": 4.8, "v": 0.4, "nom": "clock"},
				{"u": 3.0, "v": 4.7, "nom": "crate"},
			]
			rugs = [
				{"u": 2.4, "v": 1.3, "nom": "rug_red"},
				{"u": 5.0, "v": 2.5, "nom": "rug_blue"},
				{"u": 7.6, "v": 3.7, "nom": "rug_pink"},
			]
			debout = [
				{"u": 2.2, "v": 0.8, "sprite": "pass_casquette2", "face": 1},
				{"u": 7.2, "v": 0.8, "sprite": "pass_vert", "face": -1},
				{"u": 4.4, "v": 4.3, "sprite": "pass_rouge", "face": 1},
			]
		"loco":
			sieges = [
				{"u": 1.8, "v": 3.6, "face": 1, "sprite": "pass_ancien"},
				{"u": 4.2, "v": 3.6, "face": -1, "sprite": "pass_rousse"},
				{"u": 6.0, "v": 3.6, "face": 1, "sprite": "pass_manteau"},
			]
			tables = [
				{"u": 3.0, "v": 3.6, "nom": "table_wood"},
			]
			meubles = [
				{"u": 0.6, "v": 0.6, "nom": "stove"},
				{"u": 9.4, "v": 0.5, "nom": "cabinet"},
				{"u": 0.4, "v": 4.6, "nom": "barrel"},
				{"u": 9.6, "v": 4.5, "nom": "crate"},
				{"u": 5.0, "v": 0.4, "nom": "clock"},
				{"u": 7.8, "v": 4.7, "nom": "plant"},
			]
			rugs = [
				{"u": 5.0, "v": 2.5, "nom": "rug_blue"},
				{"u": 7.6, "v": 3.7, "nom": "rug_pink"},
			]
			debout = [
				{"u": 2.2, "v": 0.8, "sprite": "pass_casquette2", "face": 1},
				{"u": 7.2, "v": 0.8, "sprite": "pass_vert", "face": -1},
			]
		_:
			sieges = [
				{"u": 1.3, "v": 2.5, "face": 1, "sprite": "pass_mamie"},
				{"u": 3.7, "v": 2.5, "face": -1, "sprite": "pass_vieux"},
				{"u": 4.3, "v": 2.5, "face": 1, "sprite": "pass_blonde"},
				{"u": 6.7, "v": 2.5, "face": -1, "sprite": "pass_suit"},
				{"u": 7.3, "v": 2.5, "face": 1, "sprite": "pass_enfant"},
				{"u": 9.7, "v": 2.5, "face": -1, "sprite": "pass_dame"},
			]
			tables = [
				{"u": 2.5, "v": 2.5, "nom": "table_cloth"},
				{"u": 5.5, "v": 2.5, "nom": "table_round"},
				{"u": 8.5, "v": 2.5, "nom": "table_blue"},
			]
			meubles = [
				{"u": 0.5, "v": 0.5, "nom": "shelf"},
				{"u": 9.5, "v": 0.5, "nom": "cabinet"},
				{"u": 0.4, "v": 4.6, "nom": "plant"},
				{"u": 9.6, "v": 4.5, "nom": "plant"},
				{"u": 4.9, "v": 0.4, "nom": "clock"},
				{"u": 5.8, "v": 4.7, "nom": "bush"},
			]
			rugs = [
				{"u": 2.4, "v": 1.3, "nom": "rug_red"},
				{"u": 5.0, "v": 2.5, "nom": "rug_blue"},
				{"u": 7.6, "v": 3.7, "nom": "rug_pink"},
			]
			debout = [
				{"u": 2.2, "v": 0.8, "sprite": "pass_casquette2", "face": 1},
				{"u": 7.2, "v": 0.8, "sprite": "pass_vert", "face": -1},
				{"u": 4.4, "v": 4.3, "sprite": "pass_rouge", "face": 1},
			]
	for s in sieges:
		obstacles.append(Rect2(float(s.u) * 128.0 - 26.0, FLOOR_Y0 + float(s.v) * 88.0 - 20.0, 52.0, 38.0))
	for tb in tables:
		obstacles.append(Rect2(float(tb.u) * 128.0 - 34.0, FLOOR_Y0 + float(tb.v) * 88.0 - 24.0, 68.0, 44.0))
	for m in meubles:
		obstacles.append(Rect2(float(m.u) * 128.0 - 24.0, FLOOR_Y0 + float(m.v) * 88.0 - 18.0, 48.0, 36.0))
	for d in debout:
		obstacles.append(Rect2(float(d.u) * 128.0 - 14.0, FLOOR_Y0 + float(d.v) * 88.0 - 8.0, 28.0, 20.0))


func _retirer_debout_sous_pnj() -> void:
	var garder: Array = []
	for d in debout:
		var p := Vector2(float(d.u) * 128.0, FLOOR_Y0 + float(d.v) * 88.0)
		var occupe := false
		for n in get_parent().get_children():
			if n is Pnj and n != lieu.get("pnj") and n.position.distance_to(p) < 40.0:
				occupe = true
		if not occupe:
			garder.append(d)
	debout = garder


# ---------- Projection ----------

func iso_grid(u: float, v: float, h: float = 0.0) -> Vector2:
	return Vector2(OX + (u - v) * TW / 2.0, OY + (u + v) * TH / 2.0 - h)


func iso(p: Vector2, h: float = 0.0) -> Vector2:
	return iso_grid(p.x / 128.0, (p.y - FLOOR_Y0) / 88.0, h)


func _poly(pts: Array, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array(pts), col)


func _ligne(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	draw_line(a, b, col, w)


func _process(delta: float) -> void:
	t += delta
	_maj_lampe(delta)
	queue_redraw()
	if is_instance_valid(textes):
		textes.queue_redraw()


# ---------- Rendu ----------

func _draw() -> void:
	var nuit := GameState.intensite_nuit()
	_dessiner_ciel(nuit)
	_dessiner_rails()
	_dessiner_chassis()
	_dessiner_sol()
	_dessiner_murs()
	_dessiner_etageres()
	_dessiner_objets()
	_dessiner_murs_avant()
	_dessiner_ambiance(nuit)


func _dessiner_ciel(nuit: float) -> void:
	var haut: Color
	var milieu: Color
	var bas: Color
	if nuit < 0.5:
		var k := nuit / 0.5
		haut = Color("60aad6").lerp(Color("465ca0"), k)
		milieu = Color("a8d8e8").lerp(Color("f0966e"), k)
		bas = Color("ffe4b8").lerp(Color("ffa060"), k)
	else:
		var k := (nuit - 0.5) / 0.5
		haut = Color("465ca0").lerp(Color("121a3a"), k)
		milieu = Color("f0966e").lerp(Color("283460"), k)
		bas = Color("ffa060").lerp(Color("565482"), k)
	var bandes := 90
	for i in bandes:
		var f := float(i) / float(bandes - 1)
		var col := haut.lerp(milieu, f / 0.55) if f < 0.55 else milieu.lerp(bas, (f - 0.55) / 0.45)
		draw_rect(Rect2(0, i * 720.0 / bandes, 1280, 720.0 / bandes + 1.0), col)
	# Soleil / lune / étoiles
	if nuit < 0.6:
		var sx := 980.0
		var sy := 120.0 + nuit * 160.0
		draw_circle(Vector2(sx, sy), 70, Color(1.0, 0.94, 0.74, 0.16))
		draw_circle(Vector2(sx, sy), 52, Color(1.0, 0.94, 0.74, 0.28))
		draw_circle(Vector2(sx, sy), 38, Color(1.0, 0.94, 0.74, 1.0))
	else:
		draw_circle(Vector2(1070, 100), 30, Color("faf4d6"))
		draw_circle(Vector2(1082, 92), 30, Color("182246"))
		for i in 40:
			var x := fposmod(i * 173.0 + 37.0, 1280.0)
			var y := fposmod(i * 97.0 + 23.0, 300.0)
			draw_rect(Rect2(x, y, 2, 2), Color(1.0, 0.98, 0.9, 0.8))
	# Montagnes lointaines (sprites externes, teintés pour la profondeur)
	var teinte_mont := Color(0.59, 0.75, 0.86, 0.82)
	for m in [[-40.0, 250.0, "mtn_a"], [520.0, 230.0, "mtn_b"], [1000.0, 260.0, "mtn_a"]]:
		var tex := Persos.ciel(str(m[2]))
		if tex != null:
			var sc := 3.0
			var taille := tex.get_size() * sc
			Persos.dessiner_ciel(self, str(m[2]), float(m[0]) + taille.x / 2.0, float(m[1]) + taille.y, sc, teinte_mont)
	# Nuages qui défilent
	var teinte_nuage := Color(1.0, 0.98, 0.94, 0.92)
	for i in 4:
		var x := fposmod(i * 400.0 + 120.0 - t * (10.0 + i * 4.0), 1700.0) - 200.0
		var y := 90.0 + (i % 2) * 70.0
		var tex := Persos.ciel("cloud_d")
		if tex != null:
			Persos.dessiner_ciel(self, "cloud_d", x, y + tex.get_size().y * 2.0, 2.0, teinte_nuage)
	# Mer de nuages en bas
	for i in 9:
		var nom := "cloud_d" if i % 2 == 0 else "cloud_c"
		var tex := Persos.ciel(nom)
		if tex == null:
			continue
		var x := i * 190.0 - 120.0 - fposmod(t * 14.0, 190.0)
		var y := 640.0 + (i % 3) * 26.0
		var teinte := Color(1.0, 0.96, 0.9, 1.0) if nom == "cloud_d" else Color(1.0, 0.89, 0.78, 1.0)
		Persos.dessiner_ciel(self, nom, x, y + tex.get_size().y * 3.0, 3.0, teinte)


func _dessiner_rails() -> void:
	# Voie ferrée sur un viaduc, dans l'axe du train (u).
	for vv in [1.5, 2.9]:
		var a := iso_grid(-1.4, vv, -70.0)
		var b := iso_grid(11.4, vv, -70.0)
		_ligne(a, b, Color("5c463e"), 12.0)
		_ligne(a + Vector2(0, -4), b + Vector2(0, -4), Color("d6dae4"), 4.0)
	for i in 36:
		var u := -1.4 + fposmod(i * 0.36 - t * 1.8, 12.96)
		var a := iso_grid(u, 0.8, -72.0)
		var b := iso_grid(u, 3.6, -72.0)
		_ligne(a, b, Color("60423a"), 7.0)
		_ligne(a + Vector2(0, -2), b + Vector2(0, -2), Color("7a5648"), 3.0)
	# Tablier et arches du viaduc
	_poly([iso_grid(-1.4, 0.6, -92), iso_grid(11.4, 0.6, -92), iso_grid(11.4, 3.8, -92), iso_grid(-1.4, 3.8, -92)], Color("7e6256"))
	_poly([iso_grid(-1.4, 3.8, -92), iso_grid(11.4, 3.8, -92), iso_grid(11.4, 3.8, -70), iso_grid(-1.4, 3.8, -70)], Color("624a42"))
	for u in [0.2, 3.4, 6.6, 9.8]:
		var a := iso_grid(u, 3.8, -92.0)
		var b := iso_grid(u, 3.8, -300.0)
		_ligne(a, b, Color("70564c"), 30.0)
		_ligne(a + Vector2(-10, 0), b + Vector2(-10, 0), Color("8e6e60"), 7.0)
		draw_arc(b, 86.0, PI, TAU, 24, Color("70564c"), 14.0)


func _dessiner_chassis() -> void:
	_poly([iso_grid(-0.35, -0.35, -34), iso_grid(10.35, -0.35, -34), iso_grid(10.35, 5.35, -34), iso_grid(-0.35, 5.35, -34)], Color("4a343e"))
	_poly([iso_grid(-0.35, 5.35, -34), iso_grid(10.35, 5.35, -34), iso_grid(10.35, 5.35, 0), iso_grid(-0.35, 5.35, 0)], Color("3a2832"))
	_poly([iso_grid(10.35, -0.35, -34), iso_grid(10.35, 5.35, -34), iso_grid(10.35, 5.35, 0), iso_grid(10.35, -0.35, 0)], Color("30222c"))
	for u in [0.8, 2.2, 7.8, 9.2]:
		var c := iso_grid(u, 5.35, -52.0)
		draw_circle(c, 26, Color("2e2434"))
		draw_arc(c, 26, 0, TAU, 28, Color("e6be78"), 4.0)
		draw_circle(c, 8, Color("e6be78"))


func _dessiner_sol() -> void:
	var sols := {"restaurant": Color("c98b5b"), "poste": Color("b89b72"), "loco": Color("8b91a0")}
	_poly([iso_grid(0, 0), iso_grid(U_MAX, 0), iso_grid(U_MAX, V_MAX), iso_grid(0, V_MAX)], sols.get(decor, sols["restaurant"]))
	var tile := Persos.meuble("floor_wood")
	if tile != null:
		for u in range(int(U_MAX)):
			for v in range(int(V_MAX)):
				draw_texture_rect(tile, Rect2(iso_grid(u, v), Vector2(TW, TH)), false)
	for u in range(int(U_MAX) + 1):
		_ligne(iso_grid(u, 0), iso_grid(u, V_MAX), Color(0, 0, 0, 0.1), 2.0)
	for v in range(int(V_MAX) + 1):
		_ligne(iso_grid(0, v), iso_grid(U_MAX, v), Color(0, 0, 0, 0.1), 2.0)
	# Tapis (à plat sur le sol, dessinés avant tout le reste)
	for r in rugs:
		Persos.dessiner_meuble(self, str(r.nom), iso_grid(float(r.u), float(r.v)), ECHELLE)


func _couleur_mur() -> Color:
	match decor:
		"poste":
			return Color("38648e")
		"loco":
			return Color("704a38")
	return Color("ac483c")


func _dessiner_murs() -> void:
	var mur := _couleur_mur()
	var bois := Color("6c4234")
	var moulure := Color("f0c882")
	var fenetres := {"A": [[1.1, 2.7], [4.2, 5.8], [7.3, 8.9]], "B": [[0.8, 2.2], [2.8, 4.2]]}
	for paroi in ["A", "B"]:
		var longueur := U_MAX if paroi == "A" else V_MAX
		_piece_mur(paroi, 0.0, longueur, 0.0, 62.0, bois)
		var curseur := 0.0
		for f in fenetres[paroi]:
			_piece_mur(paroi, curseur, float(f[0]), 62.0, WALL_H, mur)
			_piece_mur(paroi, float(f[0]), float(f[1]), 62.0, 72.0, mur)
			_piece_mur(paroi, float(f[0]), float(f[1]), 160.0, WALL_H, mur)
			curseur = float(f[1])
		_piece_mur(paroi, curseur, longueur, 62.0, WALL_H, mur)
		# Rayures de papier peint
		for i in range(int(longueur * 4.0)):
			var s := i * 0.25 + 0.12
			if paroi == "A":
				_ligne(iso_grid(s, 0, 64), iso_grid(s, 0, WALL_H - 4), Color(0, 0, 0, 0.07), 3.0)
			else:
				_ligne(iso_grid(0, s, 64), iso_grid(0, s, WALL_H - 4), Color(0, 0, 0, 0.07), 3.0)
		# Lambris et plinthes
		if paroi == "A":
			_ligne(iso_grid(0, 0, 62), iso_grid(longueur, 0, 62), moulure, 6.0)
			_ligne(iso_grid(0, 0, 0), iso_grid(longueur, 0, 0), Color("462a26"), 6.0)
		else:
			_ligne(iso_grid(0, 0, 62), iso_grid(0, longueur, 62), moulure, 6.0)
			_ligne(iso_grid(0, 0, 0), iso_grid(0, longueur, 0), Color("462a26"), 6.0)
		# Fenêtres : cadre, croisillons, rideaux, reflet de verre
		for f in fenetres[paroi]:
			var s0 := float(f[0])
			var s1 := float(f[1])
			var mid := (s0 + s1) / 2.0
			var pts: Array
			if paroi == "A":
				pts = [iso_grid(s0, 0, 72), iso_grid(s1, 0, 72), iso_grid(s1, 0, 160), iso_grid(s0, 0, 160)]
				_ligne(iso_grid(mid, 0, 72), iso_grid(mid, 0, 160), moulure, 5.0)
				_ligne(iso_grid(s0, 0, 116), iso_grid(s1, 0, 116), moulure, 4.0)
				_ligne(iso_grid(s0 - 0.12, 0, 68), iso_grid(s1 + 0.12, 0, 68), moulure, 8.0)
				_poly([iso_grid(s0, 0, 160), iso_grid(s0 + 0.35, 0, 160), iso_grid(s0 + 0.12, 0, 112), iso_grid(s0, 0, 100)], Color("f5d6a0"))
				_poly([iso_grid(s1, 0, 160), iso_grid(s1 - 0.35, 0, 160), iso_grid(s1 - 0.12, 0, 112), iso_grid(s1, 0, 100)], Color("f5d6a0"))
				_poly([iso_grid(s0 + 0.1, 0, 150), iso_grid(s0 + 0.55, 0, 150), iso_grid(s0 + 0.4, 0, 130), iso_grid(s0 + 0.1, 0, 130)], Color(1, 1, 1, 0.16))
			else:
				pts = [iso_grid(0, s0, 72), iso_grid(0, s1, 72), iso_grid(0, s1, 160), iso_grid(0, s0, 160)]
				_ligne(iso_grid(0, mid, 72), iso_grid(0, mid, 160), moulure, 5.0)
				_ligne(iso_grid(0, s0, 116), iso_grid(0, s1, 116), moulure, 4.0)
				_ligne(iso_grid(0, s0 - 0.12, 68), iso_grid(0, s1 + 0.12, 68), moulure, 8.0)
				_poly([iso_grid(0, s0, 160), iso_grid(0, s0 + 0.35, 160), iso_grid(0, s0 + 0.12, 112), iso_grid(0, s0, 100)], Color("f5d6a0"))
				_poly([iso_grid(0, s1, 160), iso_grid(0, s1 - 0.35, 160), iso_grid(0, s1 - 0.12, 112), iso_grid(0, s1, 100)], Color("f5d6a0"))
				_poly([iso_grid(0, s0 + 0.1, 150), iso_grid(0, s0 + 0.55, 150), iso_grid(0, s0 + 0.4, 130), iso_grid(0, s0 + 0.1, 130)], Color(1, 1, 1, 0.16))
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), moulure, 6.0)
	# Bandeau de toit
	_ligne(iso_grid(0, 0, WALL_H), iso_grid(U_MAX, 0, WALL_H), Color("3c2830"), 14.0)
	_ligne(iso_grid(0, 0, WALL_H), iso_grid(0, V_MAX, WALL_H), Color("3c2830"), 14.0)
	_ligne(iso_grid(0, 0, WALL_H - 10), iso_grid(U_MAX, 0, WALL_H - 10), Color("e6aa5a"), 4.0)
	_ligne(iso_grid(0, 0, WALL_H - 10), iso_grid(0, V_MAX, WALL_H - 10), Color("e6aa5a"), 4.0)


func _piece_mur(paroi: String, s0: float, s1: float, h0: float, h1: float, col: Color) -> void:
	if paroi == "A":
		_poly([iso_grid(s0, 0, h0), iso_grid(s1, 0, h0), iso_grid(s1, 0, h1), iso_grid(s0, 0, h1)], col)
	else:
		_poly([iso_grid(0, s0, h0), iso_grid(0, s1, h0), iso_grid(0, s1, h1), iso_grid(0, s0, h1)], col)


func _dessiner_etageres() -> void:
	# Lanternes suspendues sous le bandeau de toit.
	for u in [2.4, 5.4, 8.4]:
		Persos.dessiner_meuble(self, "lantern", iso_grid(u, 0.15, WALL_H - 26.0), ECHELLE)
	for v in [1.5, 3.5]:
		Persos.dessiner_meuble(self, "lantern", iso_grid(0.15, v, WALL_H - 26.0), ECHELLE)


func _frame_idle(graine: float) -> int:
	return int(t * 2.0 + graine * 1.7) % 3


func _dessiner_objets() -> void:
	var liste: Array = []
	for s in sieges:
		liste.append({"d": float(s.u) + float(s.v), "k": "siege", "o": s})
	for tb in tables:
		liste.append({"d": float(tb.u) + float(tb.v), "k": "table", "o": tb})
	for m in meubles:
		liste.append({"d": float(m.u) + float(m.v), "k": "meuble", "o": m})
	for d in debout:
		liste.append({"d": float(d.u) + float(d.v), "k": "debout", "o": d})
	for n in get_parent().get_children():
		if n is Pnj:
			var p: Vector2 = n.position
			liste.append({"d": p.x / 128.0 + (p.y - FLOOR_Y0) / 88.0, "k": "pnj", "o": n})
		elif n is Interactif:
			var p2: Vector2 = n.position
			liste.append({"d": p2.x / 128.0 + (p2.y - FLOOR_Y0) / 88.0, "k": "borne", "o": n})
		elif n is Sortie:
			var p3: Vector2 = n.position
			liste.append({"d": p3.x / 128.0 + (p3.y - FLOOR_Y0) / 88.0, "k": "porte", "o": n})
	var joueur: Variant = lieu.get("joueur")
	if joueur != null:
		var pj: Vector2 = joueur.position
		liste.append({"d": pj.x / 128.0 + (pj.y - FLOOR_Y0) / 88.0, "k": "joueur", "o": joueur})
	# Tri par profondeur ; à profondeur égale on garde l'ordre d'insertion (tri STABLE),
	# sinon deux objets proches s'échangeaient d'une image à l'autre et clignotaient.
	for i in liste.size():
		liste[i]["i"] = i
	liste.sort_custom(func(a, b):
		if is_equal_approx(float(a.d), float(b.d)):
			return int(a.i) < int(b.i)
		return float(a.d) < float(b.d))
	for e in liste:
		match str(e.k):
			"siege":
				_dessiner_siege(e.o)
			"table":
				Persos.dessiner_meuble(self, str(e.o.nom), iso_grid(float(e.o.u), float(e.o.v)) + Vector2(0, 8), ECHELLE)
			"meuble":
				Persos.dessiner_meuble(self, str(e.o.nom), iso_grid(float(e.o.u), float(e.o.v)) + Vector2(0, 12), ECHELLE)
			"debout":
				_dessiner_debout(e.o)
			"pnj":
				_dessiner_pnj(e.o)
			"borne":
				_dessiner_borne(e.o)
			"porte":
				_dessiner_porte(e.o)
			"joueur":
				_dessiner_joueur(e.o)


func _dessiner_siege(s: Dictionary) -> void:
	var c := iso_grid(float(s.u), float(s.v))
	var face := int(s.face)
	var cname := str(s.sprite)
	var chaise := "chair_a" if face > 0 else "chair_b"
	var sens := 1.0 if face > 0 else -1.0
	# 1) la chaise, dossier derrière le dos du passager
	var pos_chaise := c + Vector2(-sens * 10.0, 6.0)
	Persos.dessiner_meuble(self, chaise, pos_chaise, ECHELLE)
	# 2) le passager, assis un peu en avant sur l'assise
	Persos.dessiner_perso(self, cname, c + Vector2(sens * 4.0, 4.0), ECHELLE, face < 0, _frame_idle(float(s.u)))
	# 3) le bord avant de l'assise et les pieds de la chaise, par-dessus les jambes
	Persos.dessiner_fragment(self, chaise, Rect2(0, 14, 18, 16), pos_chaise + Vector2(sens * 8.0, 0), ECHELLE)


func _dessiner_debout(d: Dictionary) -> void:
	var c := iso_grid(float(d.u), float(d.v))
	Fx.ellipse(self, c + Vector2(0, 4), 30, 11, Color(0, 0, 0, 0.25))
	Persos.dessiner_perso(self, str(d.sprite), c + Vector2(0, 8), ECHELLE, int(d.face) < 0, _frame_idle(float(d.u)))


func _dessiner_pnj(n: Pnj) -> void:
	var c := iso(n.position)
	Fx.ellipse(self, c + Vector2(0, 4), 30, 11, Color(0, 0, 0, 0.25))
	Persos.dessiner_perso(self, n.sprite, c + Vector2(0, 8), ECHELLE, n.face < 0, _frame_idle(n.position.x / 128.0))


func _dessiner_joueur(j: Joueur) -> void:
	var c := iso(j.position)
	var bouge := j.velocity.length() > 5.0
	var bob := absf(sin(t * 11.0)) * 5.0 if bouge else 0.0
	var frame := 3 + int(t * 10.0) % 4 if bouge else int(t * 2.0) % 3
	var flip := j.velocity.x - j.velocity.y < 0.0 and bouge
	Fx.ellipse(self, c + Vector2(0, 4), 30, 11, Color(0, 0, 0, 0.25))
	Persos.dessiner_perso(self, "joueur", c + Vector2(0, 8 - bob), ECHELLE, flip, frame)


func _dessiner_borne(b: Interactif) -> void:
	var c := iso(b.position)
	var etat := Fx.CUIVRE
	if b.verrouillee:
		etat = Fx.ARDOISE_CLAIR
	elif b.fait():
		etat = Fx.VERT
	Fx.ellipse(self, c + Vector2(0, 6), 34, 12, Color(0, 0, 0, 0.25))
	Persos.dessiner_meuble(self, "small_table", c + Vector2(0, 10), ECHELLE)
	# Terminal lumineux posé sur le petit meuble
	var haut := c + Vector2(0, -48)
	draw_rect(Rect2(haut.x - 22, haut.y - 26, 44, 34), Fx.ARDOISE_CLAIR)
	draw_rect(Rect2(haut.x - 22, haut.y - 26, 44, 34), Fx.CUIVRE, false, 3.0)
	draw_rect(Rect2(haut.x - 15, haut.y - 19, 30, 20), etat.darkened(0.35))
	draw_rect(Rect2(haut.x - 15, haut.y - 19, 30, 20), etat, false, 2.0)
	if b.fait():
		draw_polyline(PackedVector2Array([haut + Vector2(-9, -9), haut + Vector2(-2, -2), haut + Vector2(10, -16)]), Fx.CREME, 4.0)
	elif not b.verrouillee:
		var p := 0.5 + 0.5 * sin(t * 4.0)
		draw_circle(haut + Vector2(0, -9), 6.0 + p * 2.5, Color(etat, 0.95))
		draw_circle(haut + Vector2(0, -9), 12.0 + p * 5.0, Color(etat, 0.22))
	else:
		draw_rect(Rect2(haut.x - 6, haut.y - 16, 12, 10), Fx.CREME)
		draw_arc(haut + Vector2(0, -16), 6, PI, TAU, 12, Fx.CREME, 3.0)


func _dessiner_porte(s: Sortie) -> void:
	var c := iso(s.position)
	var ouvert := not s.verrouillee()
	Fx.ellipse(self, c + Vector2(0, 8), 46, 15, Color(0, 0, 0, 0.28))
	# Encadrement et battant de porte
	draw_rect(Rect2(c.x - 38, c.y - 118, 76, 126), Fx.ARDOISE_CLAIR)
	draw_rect(Rect2(c.x - 38, c.y - 118, 76, 126), Fx.CUIVRE, false, 4.0)
	draw_rect(Rect2(c.x - 30, c.y - 110, 60, 118), Fx.BOIS)
	draw_rect(Rect2(c.x - 30, c.y - 110, 60, 118), Fx.CUIVRE_FONCE, false, 3.0)
	draw_rect(Rect2(c.x - 20, c.y - 96, 40, 42), Fx.BLEU_POSTE.lerp(Fx.CREME, 0.45))
	draw_rect(Rect2(c.x - 20, c.y - 96, 40, 42), Fx.CUIVRE_FONCE, false, 3.0)
	draw_circle(Vector2(c.x + 18, c.y - 28), 5, Fx.CREME)
	var lampe := Fx.VERT if ouvert else Fx.ROUGE
	draw_circle(Vector2(c.x, c.y - 132), 10, lampe)
	if ouvert:
		draw_circle(Vector2(c.x, c.y - 132), 17.0 + sin(t * 5.0) * 3.0, Color(lampe, 0.3))


func _dessiner_murs_avant() -> void:
	var mur := _couleur_mur()
	var col := Color(mur.r * 0.55 + 0.08, mur.g * 0.55 + 0.06, mur.b * 0.55 + 0.06)
	_poly([iso_grid(U_MAX, 0, 0), iso_grid(U_MAX, V_MAX, 0), iso_grid(U_MAX, V_MAX, 26), iso_grid(U_MAX, 0, 26)], col)
	_poly([iso_grid(0, V_MAX, 0), iso_grid(U_MAX, V_MAX, 0), iso_grid(U_MAX, V_MAX, 26), iso_grid(0, V_MAX, 26)], col)
	_ligne(iso_grid(U_MAX, 0, 26), iso_grid(U_MAX, V_MAX, 26), Color("f0c882"), 8.0)
	_ligne(iso_grid(0, V_MAX, 26), iso_grid(U_MAX, V_MAX, 26), Color("f0c882"), 8.0)


func _dessiner_ambiance(nuit: float) -> void:
	# Voile de nuit léger (le noir de la locomotive est géré par _ombre / _halo).
	var loco_sombre := decor == "loco" and not GameState.a_drapeau("chaudiere_reparee")
	if not loco_sombre and nuit > 0.02:
		draw_colored_polygon(_silhouette(), Color(0.1, 0.14, 0.3, 0.24 * nuit))


# ---------- Étiquettes (calque au-dessus de la scène) ----------

func _dessiner_textes() -> void:
	if not is_instance_valid(textes):
		return
	for n in get_parent().get_children():
		if n is Pnj:
			var texte: String = n.nom_affiche
			if n.proche:
				texte += "  [E]"
			elif n.alerte:
				texte += "  !"
			_etiquette(n.position, texte, Fx.CUIVRE if n.alerte else Fx.CREME, 118.0)
		elif n is Interactif:
			var texte2: String = n.nom_affiche
			if n.proche:
				texte2 += "  [E]"
			var col := Fx.VERT if n.fait() else (Fx.ARDOISE_CLAIR.lightened(0.4) if n.verrouillee else Fx.CUIVRE)
			_etiquette(n.position, texte2, col, 150.0)
		elif n is Sortie:
			var texte3: String = n.libelle
			if n.proche:
				texte3 += "  [E]"
			_etiquette(n.position, texte3, Fx.VERT if not n.verrouillee() else Fx.ROUGE, 150.0)


func _etiquette(p_logique: Vector2, texte: String, col: Color, hauteur: float) -> void:
	var p := iso(p_logique, hauteur)
	var taille := Fx.police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	var larg := taille.x + 18.0
	textes.draw_rect(Rect2(p.x - larg / 2.0, p.y - 20, larg, 26), Color(0.16, 0.12, 0.2, 0.82))
	textes.draw_rect(Rect2(p.x - larg / 2.0, p.y - 20, larg, 26), Color(col, 0.55), false, 2.0)
	Fx.texte(textes, texte, Vector2(p.x - larg / 2.0, p.y - 1), 18, col, larg)
