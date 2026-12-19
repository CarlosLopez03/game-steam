extends RefCounted
## Tema visual común (colores, botones, paneles, fuentes).

const PANEL = Color(0.07, 0.075, 0.125, 0.92)
const BORDER = Color("3a3f5c")
const ACCENT = Color("d9455f")
const GOLD = Color("e8b04a")
const TEXT = Color("ece8f5")
const MUTED = Color("9a98b0")
const GOOD = Color("6fd39a")
const CHAKRA = Color("4ab3ff")


static func box(bg: Color, border: Color, radius := 8, border_width := 2, margin := 10.0) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	return sb


## Fuente propia (B-002): Noto Sans, licencia OFL (assets/fonts/OFL.txt), para que el juego se vea
## igual en Windows, Linux y Steam Deck. Los signos que no tiene (▲ ◆ ✦ ★ ✓ 🔒 →) salen de
## Noto Sans Symbols 2 y Noto Sans Symbols.
const FONT_REGULAR = preload("res://assets/fonts/NotoSans-Regular.ttf")
const FONT_BOLD = preload("res://assets/fonts/NotoSans-Bold.ttf")
const FONT_SYMBOLS2 = preload("res://assets/fonts/NotoSansSymbols2-Regular.ttf")
const FONT_SYMBOLS = preload("res://assets/fonts/NotoSansSymbols-Regular.ttf")
static var _fonts := {}


static func font(weight := 400) -> Font:
	var bold = weight >= 600
	if not _fonts.has(bold):
		var f: FontFile = (FONT_BOLD if bold else FONT_REGULAR).duplicate()
		f.fallbacks = [FONT_SYMBOLS2, FONT_SYMBOLS]
		_fonts[bold] = f
	return _fonts[bold]


static func build() -> Theme:
	var t = Theme.new()
	t.default_font = font(400)
	t.default_font_size = 16

	t.set_stylebox("normal", "Button", box(Color("232740"), Color("3d4366")))
	t.set_stylebox("hover", "Button", box(Color("2d3356"), ACCENT))
	t.set_stylebox("pressed", "Button", box(Color("1b1e33"), ACCENT))
	t.set_stylebox("disabled", "Button", box(Color("1c1f33"), Color("2c3049")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", MUTED)

	t.set_stylebox("panel", "PanelContainer", box(PANEL, BORDER, 10, 2, 12))
	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_stylebox("panel", "TooltipPanel", box(Color("101225"), BORDER, 6, 1, 8))
	t.set_color("font_color", "TooltipLabel", TEXT)
	return t


## Etiqueta con estilo, para no repetir código en cada pantalla.
static func label(text: String, size := 16, color := TEXT, bold := false) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", font(700))
	return l
