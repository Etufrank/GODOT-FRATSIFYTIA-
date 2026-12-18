class_name Persos
extends RefCounted
## Accès centralisé aux ressources graphiques (personnages, mobilier, ciel)
## et fonctions de dessin pixel art (échelle entière, sans déformation).

const DOSSIER_PERSOS := "res://assets/sprites/chars/"
const DOSSIER_MEUBLES := "res://assets/sprites/furniture/"
const DOSSIER_CIEL := "res://assets/sprites/sky/"

const CELL_W := 48
const CELL_H := 44
const NB_FRAMES := 8

## Nom affiché -> fichier de spritesheet (8 images de 48 × 44 px, voir SOURCES_GRAPHIQUES.md).
const NOMS_VERS_SPRITE := {
	"Joueur": "joueur",
	"Mireille": "mireille",
	"Léon": "leon",
	"Gustave": "gustave",
	"Rado": "pass_rado",
	"Soa": "pass_soa",
	"Tojo": "pass_tojo",
}

static var _cache: Dictionary = {}
static var _frames_cache: Dictionary = {}


static func texture_chemin(chemin: String) -> Texture2D:
	if not _cache.has(chemin):
		if ResourceLoader.exists(chemin):
			_cache[chemin] = load(chemin)
		else:
			push_warning("Ressource introuvable : " + chemin)
			_cache[chemin] = null
	return _cache[chemin]


static func perso(nom: String) -> Texture2D:
	return texture_chemin(DOSSIER_PERSOS + nom + ".png")


static func meuble(nom: String) -> Texture2D:
	return texture_chemin(DOSSIER_MEUBLES + nom + ".png")


static func ciel(nom: String) -> Texture2D:
	return texture_chemin(DOSSIER_CIEL + nom + ".png")


## Dessine une image du pack « ciel » centrée horizontalement, posée sur `bas`.
static func dessiner_ciel(canvas: CanvasItem, nom: String, centre_x: float, bas: float, echelle: float = 2.0, mod: Color = Color.WHITE) -> void:
	var tex := ciel(nom)
	if tex == null:
		return
	var taille := tex.get_size() * echelle
	canvas.draw_texture_rect(tex, Rect2(Vector2(centre_x - taille.x / 2.0, bas - taille.y), taille), false, mod)


## Numéros des images réellement dessinées dans la planche `nom`.
## Les planches actuelles ne contiennent qu'une image (la 0) : demander l'image 3 ou 5
## affichait une case VIDE, d'où les personnages qui clignotaient ou disparaissaient.
## On ne retient donc que les images non vides ; si une vraie animation est ajoutée
## plus tard dans la planche, elle sera utilisée automatiquement.
static func frames_valides(nom: String) -> Array:
	if _frames_cache.has(nom):
		return _frames_cache[nom]
	var res: Array = []
	var tex := perso(nom)
	if tex != null:
		var img := tex.get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			for k in NB_FRAMES:
				if (k + 1) * CELL_W > img.get_width():
					break
				var zone := img.get_region(Rect2i(k * CELL_W, 0, CELL_W, CELL_H))
				if not zone.is_invisible():
					res.append(k)
	if res.is_empty():
		res.append(0)
	_frames_cache[nom] = res
	return res


## Dessine un personnage (pieds au centre `centre`, image retournée si `flip`).
static func dessiner_perso(canvas: CanvasItem, nom: String, centre: Vector2, echelle: float = 2.0, flip: bool = false, frame: int = 0, alpha: float = 1.0, mod: Color = Color.WHITE) -> void:
	var tex := perso(nom)
	if tex == null:
		return
	var valides := frames_valides(nom)
	var numero: int = valides[posmod(frame, valides.size())]
	# Une seule image disponible : petit « souffle » d'un pixel à l'arrêt, pour que
	# le personnage reste vivant sans jamais disparaître.
	if valides.size() == 1 and frame < 3:
		centre.y -= echelle * float(posmod(int(Time.get_ticks_msec() / 450.0) + hash(nom), 2))
	var src := Rect2(numero * CELL_W, 0, CELL_W, CELL_H)
	var taille := Vector2(CELL_W, CELL_H) * echelle
	var pos := centre - Vector2(taille.x / 2.0, taille.y)
	var col := Color(mod.r, mod.g, mod.b, alpha)
	if flip:
		canvas.draw_set_transform(Vector2(pos.x + taille.x, pos.y), 0.0, Vector2(-1.0, 1.0))
		canvas.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, taille), src, col)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		canvas.draw_texture_rect_region(tex, Rect2(pos, taille), src, col)


## Dessine un meuble (bas de l'image au centre `centre`).
static func dessiner_meuble(canvas: CanvasItem, nom: String, centre: Vector2, echelle: float = 2.0, flip: bool = false, alpha: float = 1.0, mod: Color = Color.WHITE) -> void:
	var tex := meuble(nom)
	if tex == null:
		return
	var taille := tex.get_size() * echelle
	var pos := centre - Vector2(taille.x / 2.0, taille.y)
	var col := Color(mod.r, mod.g, mod.b, alpha)
	if flip:
		canvas.draw_set_transform(Vector2(pos.x + taille.x, pos.y), 0.0, Vector2(-1.0, 1.0))
		canvas.draw_texture_rect(tex, Rect2(Vector2.ZERO, taille), false, col)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		canvas.draw_texture_rect(tex, Rect2(pos, taille), false, col)


## Dessine un fragment de meuble (pour superposer un coussin sur les jambes).
static func dessiner_fragment(canvas: CanvasItem, nom: String, region: Rect2, centre: Vector2, echelle: float = 2.0, flip: bool = false, alpha: float = 1.0) -> void:
	var tex := meuble(nom)
	if tex == null:
		return
	var taille := region.size * echelle
	var pos := centre - Vector2(taille.x / 2.0, taille.y)
	var col := Color(1, 1, 1, alpha)
	if flip:
		canvas.draw_set_transform(Vector2(pos.x + taille.x, pos.y), 0.0, Vector2(-1.0, 1.0))
		canvas.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, taille), region, col)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		canvas.draw_texture_rect_region(tex, Rect2(pos, taille), region, col)
