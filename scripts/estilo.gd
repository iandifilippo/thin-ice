class_name Estilo
extends RefCounted

# ESTILO DE LA INTERFAZ. LA IDEA: CASI NADA DE CAJAS. TEXTO BLANCO SOBRE EL JUEGO CON UNA SOMBRA
# SUAVE (LA PONE fuentes/tema.tres A TODOS LOS LABEL), DOS LETRAS (UNBOUNDED PARA LOS TÍTULOS Y
# NÚMEROS, SORA PARA EL RESTO) Y BOTONES QUE SON SOLO TEXTO HASTA QUE SE LES PASA POR ENCIMA.

const TITULO := preload("res://fuentes/titulo.tres")   # UNBOUNDED 700
const FUERTE := preload("res://fuentes/fuerte.tres")   # SORA 600
const BLANCO := Color(0.94, 0.97, 1.0)
const TENUE := Color(0.7, 0.78, 0.88)
const ACENTO := Color(0.55, 0.95, 0.85)   # EL COLOR DE LA AURORA DEL MENÚ: FOCO Y DETALLES

# CADA MODO TIENE SU COLOR: SE USA EN SU TARJETA, EN EL TÍTULO DE SU LISTA Y EN SUS NIVELES
const COLOR_MODO := {
	"facil": Color(0.6, 0.88, 1.0), "intermedio": Color(0.35, 0.72, 1.0), "dificil": Color(0.5, 0.55, 1.0),
	"puentes": Color(0.45, 0.9, 0.6), "troll": Color(0.82, 0.55, 1.0),
	"portales": Color(0.75, 0.5, 1.0), "pintura": Color(1.0, 0.7, 0.35), "resbaloso": Color(0.7, 0.92, 1.0), "resbaloso2": Color(0.6, 0.85, 1.0),
	"deshielo": Color(1.0, 0.6, 0.4), "deshielo2": Color(1.0, 0.5, 0.35), "forja": Color(1.0, 0.55, 0.3), "prismas": Color(1.0, 0.5, 0.75), "cumbres": Color(0.85, 0.85, 1.0), "imposible": Color(1.0, 0.4, 0.4), "mundial": Color(1.0, 0.82, 0.4), "despegue": Color(0.45, 0.95, 1.0), "tutorial_bloque": Color(0.55, 0.85, 1.0), "tutorial_cubo": Color(0.6, 1.0, 0.8), "tutorial_pro": Color(1.0, 0.85, 0.35), "quiebre": Color(1.0, 0.55, 0.4), "rebote": Color(1.0, 0.82, 0.3), "expedicion": Color(0.5, 1.0, 0.7), "agarre": Color(0.45, 0.95, 1.0), "sombra": Color(1.0, 0.3, 0.4), "aventura": Color(0.75, 0.55, 1.0), "maestro": Color(0.55, 0.8, 1.0), "relampago": Color(1.0, 0.9, 0.35), "travesia": Color(0.4, 0.9, 0.8), "cumbres2": Color(0.85, 0.85, 1.0), "prismas2": Color(1.0, 0.5, 0.75), "forja2": Color(1.0, 0.55, 0.3), "portales2": Color(0.75, 0.5, 1.0), "pintura2": Color(1.0, 0.7, 0.35), "deshielo3": Color(1.0, 0.6, 0.4), "puentes2": Color(0.45, 0.9, 0.6), "imanes": Color(0.78, 0.6, 1.0), "imanes2": Color(0.78, 0.6, 1.0), "archipielago": Color(0.7, 0.6, 1.0),
	"mania6": Color(0.4, 0.9, 0.8), "mania7": Color(0.42, 0.85, 0.9), "mania8": Color(0.45, 0.8, 1.0), "mania9": Color(0.5, 0.72, 1.0), "mania10": Color(0.55, 0.65, 1.0), "mania12": Color(0.65, 0.6, 1.0),
	"mios": Color(1.0, 0.65, 0.4), "editor": Color(1.0, 0.65, 0.4),
}

# RECTÁNGULO DE ESQUINAS CASI RECTAS. SI borde ES TRANSPARENTE NO SE DIBUJA
static func caja(fondo: Color, borde: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(1 if borde.a > 0.0 else 0)
	s.set_corner_radius_all(4)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 6
	s.content_margin_bottom = 8
	return s

# BOTÓN DE TEXTO: SIN FONDO. AL PASAR EL RATÓN O TENER EL FOCO SE ACLARA EL FONDO
# Y APARECE UNA RAYA DEL COLOR DE ACENTO A LA IZQUIERDA
static func boton(b: Button, tam := 26) -> void:
	var nada := caja(Color(1, 1, 1, 0.0), Color(0, 0, 0, 0))
	var encima := caja(Color(1, 1, 1, 0.08), Color(0, 0, 0, 0))
	encima.border_width_left = 3
	encima.border_color = ACENTO
	var hundido := caja(Color(1, 1, 1, 0.14), Color(0, 0, 0, 0))
	hundido.border_width_left = 3
	hundido.border_color = ACENTO
	b.add_theme_stylebox_override("normal", nada)
	b.add_theme_stylebox_override("hover", encima)
	b.add_theme_stylebox_override("focus", encima)
	b.add_theme_stylebox_override("pressed", hundido)
	b.add_theme_stylebox_override("disabled", nada)
	b.add_theme_font_size_override("font_size", tam)
	b.add_theme_font_override("font", FUERTE)
	b.add_theme_color_override("font_color", TENUE)
	b.add_theme_color_override("font_hover_color", BLANCO)
	b.add_theme_color_override("font_focus_color", BLANCO)
	b.add_theme_color_override("font_pressed_color", BLANCO)
	b.add_theme_color_override("font_disabled_color", Color(TENUE, 0.35))
	b.add_theme_color_override("font_shadow_color", Color(0, 0.02, 0.06, 0.5))
	b.add_theme_constant_override("shadow_offset_y", 2)
	b.add_theme_constant_override("shadow_outline_size", 4)

# TEXTO SUELTO CON LA LETRA, EL TAMAÑO Y EL COLOR DADOS
static func texto(t: String, tam: int, color := BLANCO, letra: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if letra:
		l.add_theme_font_override("font", letra)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# FONDO OSCURO Y SIN BORDE PARA LO POCO QUE NECESITA CAJA (EDITOR, BARRAS)
static func placa() -> StyleBoxFlat:
	var s := caja(Color(0.01, 0.03, 0.07, 0.55), Color(0, 0, 0, 0))
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 10
	s.content_margin_bottom = 12
	return s

# VELO PARA LA PAUSA, LA DERROTA Y LA VICTORIA: OSCURECE EL JUEGO DE ABAJO HACIA ARRIBA
static func velo(fuerza := 0.6) -> TextureRect:
	var degradado := Gradient.new()
	degradado.set_color(0, Color(0.0, 0.01, 0.04, fuerza * 0.55))
	degradado.set_color(1, Color(0.0, 0.01, 0.04, fuerza))
	var tex := GradientTexture2D.new()
	tex.gradient = degradado
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 64
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
