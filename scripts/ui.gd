class_name UI
## Peças de interface, chapadas: botões, cartões e textos em Outfit. Só as peças e os efeitos são 3D.
static var display: Font
static var body: Font

static func init() -> void:
	display = _font(600); body = _font(500)

static func _font(w: int) -> FontVariation:
	var v := FontVariation.new(); v.base_font = load("res://assets/fonts/Outfit.ttf"); v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}; return v

## Cor de letra solta sobre o fundo dos menus: clara nas pinturas, escura no gesso.
static func ink() -> Color: return Pal.INK if Themes.look(Shop.now("theme")).is_empty() else Color("fff3dc")

static func box(col: Color, r: int, _lip := 0, pad := Vector2(28, 16)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = col; s.set_corner_radius_all(mini(r, 20)); s.corner_detail = 6
	s.content_margin_left = pad.x; s.content_margin_right = pad.x; s.content_margin_top = pad.y; s.content_margin_bottom = pad.y; return s

static func button(txt: String, col: Color, cb: Callable, icon := "", fs := 52, min_size := Vector2(120, 120), r := 38) -> Button:
	var b := Button.new(); b.text = txt; b.custom_minimum_size = min_size; b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", display); b.add_theme_font_size_override("font_size", fs)
	paint(b, col, r)
	if icon != "": b.icon = load("res://assets/icons/%s.svg" % icon); b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if txt == "" else HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_constant_override("icon_max_width", 62); b.add_theme_constant_override("h_separation", 18)
	b.button_down.connect(func(): Sfx.play("button"); Save.buzz(8); b.pivot_offset = b.size / 2; b.create_tween().tween_property(b, "scale", Vector2.ONE * .95, .06))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, .3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	b.pressed.connect(cb); return b

## Cor do botão (dá para trocar depois).
static func paint(b: Button, col: Color, r := 38) -> void:
	var ink := Pal.INK if col.get_luminance() > .55 else Color.WHITE
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color"]: b.add_theme_color_override(k, ink)
	var up := box(col, r, 13); var dn := box(col.darkened(.12), r); up.content_margin_left = 24; up.content_margin_right = 24
	b.add_theme_stylebox_override("normal", up); b.add_theme_stylebox_override("hover", up); b.add_theme_stylebox_override("pressed", dn); b.add_theme_stylebox_override("hover_pressed", dn)

static func label(txt: String, fs: int, col := Pal.INK, f: Font = null) -> Label:
	var l := Label.new(); l.text = txt; l.add_theme_font_override("font", f if f else display); l.add_theme_font_size_override("font_size", fs); l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l

static func image(n: String, sz: float) -> TextureRect:
	var t := TextureRect.new(); t.texture = load("res://assets/icons/%s" % (n if "." in n else n + (".svg" if ResourceLoader.exists("res://assets/icons/%s.svg" % n) else ".png"))); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(sz, sz); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; return t

## Mascote com a roupinha. A imagem vestida tem 200 px a mais em cima: ela sai da caixa e o corpo fica no lugar.
static func mascot(hat: String, w := 640.0) -> TextureRect:
	var t := image("mascot", 0); t.custom_minimum_size = Vector2(w, w * 560 / 640)
	var o := image("mascot", 0); o.name = "Hat"; o.set_anchors_preset(Control.PRESET_FULL_RECT); o.anchor_top = -200.0 / 560; t.add_child(o); dress(t, hat); return t

static func dress(t: TextureRect, hat: String) -> void:
	var path := "res://assets/icons/mascot_%s.png" % hat; var own := Made.image("hat", hat); var on := own != null or hat != "none" and ResourceLoader.exists(path)
	t.self_modulate.a = 0.0 if on else 1.0; t.get_node("Hat").visible = on
	if on: t.get_node("Hat").texture = own if own else load(path)

static func coins() -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", box(Color(1, 1, 1, .85), 34, 0, Vector2(18, 6))); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); p.add_child(h)
	h.add_child(image("coin", 52)); var l := label(str(Save.coins), 42); l.name = "N"; h.add_child(l); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.set_meta("label", l); return p

static func pop_in(c: Control, delay := 0.0) -> void:
	c.scale = Vector2.ONE * .01; c.pivot_offset = c.size / 2 if c.size != Vector2.ZERO else c.custom_minimum_size / 2
	var t := c.create_tween(); t.tween_interval(delay + .001); t.tween_callback(func(): c.pivot_offset = c.size / 2); t.tween_property(c, "scale", Vector2.ONE, .42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
