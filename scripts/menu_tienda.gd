class_name PantallaTienda
extends VBoxContainer

# PANTALLA DE LA TIENDA DEL MENÚ: LOS CRISTALES QUE HAY Y UNA FILA POR CLASE (METAL, ESTELA, CIELO).
# CADA FILA: ‹ NOMBRE › PARA VER LAS COSAS Y UN BOTÓN PARA COMPRAR O PONER LA QUE SE ESTÁ VIENDO.
# EL BLOQUE DE LA ISLA DEL FONDO SE PINTA DEL METAL QUE SE ESTÁ VIENDO

const CLASES := ["metal", "estela", "cielo"]

var menu: Control
var _cristales: Label
var _vista := {}      # CLASE -> ÍNDICE QUE SE ESTÁ VIENDO
var _nombres := {}    # CLASE -> Label
var _acciones := {}   # CLASE -> Button
var primero: Button

func _init(m: Control) -> void:
	menu = m
	add_theme_constant_override("separation", 16)
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(menu._texto(Idioma.t("tienda"), 30))
	_cristales = menu._texto("", 22)
	_cristales.add_theme_color_override("font_color", Color(0.7, 0.92, 1.0))
	add_child(_cristales)
	var ayuda: Label = menu._texto(Idioma.t("tienda_ayuda"), 15)
	ayuda.add_theme_color_override("font_color", Estilo.TENUE)
	add_child(ayuda)
	for clase in CLASES:
		_vista[clase] = Tienda.puesta(clase)
		add_child(_fila(clase))
	add_child(menu._centrado(menu._boton(Idioma.t("volver"), menu._mostrar.bind("principal"), Vector2(220, 52))))
	pintar()

func _fila(clase: String) -> Control:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 10)
	var titulo: Label = menu._texto(Idioma.t("clase_" + clase), 20)
	titulo.custom_minimum_size = Vector2(130, 0)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	titulo.add_theme_color_override("font_color", Estilo.TENUE)
	fila.add_child(titulo)
	var izq: Button = menu._boton("‹", _mover.bind(clase, -1), Vector2(52, 52), 26)
	fila.add_child(izq)
	if primero == null:
		primero = izq
	var nombre: Label = menu._texto("", 22)
	nombre.custom_minimum_size = Vector2(300, 0)
	fila.add_child(nombre)
	_nombres[clase] = nombre
	fila.add_child(menu._boton("›", _mover.bind(clase, 1), Vector2(52, 52), 26))
	var accion: Button = menu._boton("", _accion.bind(clase), Vector2(220, 52), 20)
	fila.add_child(accion)
	_acciones[clase] = accion
	return fila

func _mover(clase: String, cuanto: int) -> void:
	var n := Tienda.lista(clase).size()
	_vista[clase] = (int(_vista[clase]) + cuanto + n) % n
	if clase == "metal" and menu._vitrina:
		menu._vitrina.poner_metal(_vista[clase])
	pintar()

func _accion(clase: String) -> void:
	var i: int = _vista[clase]
	if not Tienda.tiene(clase, i):
		if not Tienda.comprar(clase, i):
			return
	Tienda.poner(clase, i)
	if clase == "cielo" and Ambiente.actual:
		Ambiente.actual.refrescar_cielo()
	pintar()

func pintar() -> void:
	_cristales.text = "❄  %d" % Tienda.cristales() + ("   ·   " + Idioma.t("todo_libre_si") if Tienda.todo_libre() else "")
	for clase in CLASES:
		var i: int = _vista[clase]
		var cosa: Dictionary = Tienda.lista(clase)[i]
		(_nombres[clase] as Label).text = Idioma.t(cosa["id"])
		var b: Button = _acciones[clase]
		if Tienda.puesta(clase) == i:
			b.text = Idioma.t("puesto")
			menu._tenir(b, Color(0.5, 1.0, 0.75))
		elif Tienda.tiene(clase, i):
			b.text = Idioma.t("poner")
			menu._tenir(b, Color(0.6, 0.85, 1.0))
		else:
			b.text = "%s  ❄ %d" % [Idioma.t("comprar"), int(cosa["precio"])]
			var alcanza := Tienda.cristales() >= int(cosa["precio"])
			menu._tenir(b, Color(1.0, 0.85, 0.35) if alcanza else Color(0.45, 0.5, 0.6))
