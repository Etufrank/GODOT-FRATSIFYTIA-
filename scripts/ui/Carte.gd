extends Control
const LIEUX := [["Wagon-Restaurant", "res://scenes/WagonRestaurant.tscn"], ["Wagon-Poste", "res://scenes/WagonPoste.tscn"], ["Locomotive", "res://scenes/Locomotive.tscn"]]


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var titre := Label.new()
	titre.text = "Carte du train"
	titre.position = Vector2(540, 180)
	titre.add_theme_font_size_override("font_size", 36)
	add_child(titre)
	for i in LIEUX.size():
		var b := Button.new()
		b.text = LIEUX[i][0]
		b.position = Vector2(170 + i * 330, 320)
		b.size = Vector2(280, 100)
		b.disabled = i > 0 and not GameState.a_drapeau("ouvert_" + LIEUX[i][1])
		b.pressed.connect(func(): Fx.changer_scene(LIEUX[i][1], LIEUX[i][0]))
		add_child(b)
