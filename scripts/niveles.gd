class_name Niveles
extends RefCounted

# PAQUETE Y NIVEL QUE SE ESTÁN JUGANDO
static var pack := "facil"
static var actual := 0
static var volver_a_niveles := false   # AL SALIR DE UN NIVEL, EL MENÚ ABRE LA SELECCIÓN DE NIVEL

# LETRAS: . AGUA, N NIEVE, I INICIO, H HIELO (AGUANTA 2), G GRIETA (AGUANTA 1), M META, P PARED
# CADA PAQUETE ES UN ARCHIVO EN scripts/niveles/. EL ORDEN DE AQUÍ ES EL ORDEN DEL MENÚ
const PAQUETES := {
	"facil": preload("res://scripts/niveles/facil.gd"),
	"intermedio": preload("res://scripts/niveles/intermedio.gd"),
	"dificil": preload("res://scripts/niveles/dificil.gd"),
	"puentes": preload("res://scripts/niveles/puentes.gd"),
	"laboratorio": preload("res://scripts/niveles/laboratorio.gd"),
	"troll": preload("res://scripts/niveles/troll.gd"),
	"cumbres": preload("res://scripts/niveles/cumbres.gd"),
	"prismas": preload("res://scripts/niveles/prismas.gd"),
	"derrumbe": preload("res://scripts/niveles/derrumbe.gd"),
	"portales": preload("res://scripts/niveles/portales.gd"),
	"pintura": preload("res://scripts/niveles/pintura.gd"),
	"resbaloso": preload("res://scripts/niveles/resbaloso.gd"),
	"deshielo": preload("res://scripts/niveles/deshielo.gd"),
	"forja": preload("res://scripts/niveles/forja.gd"),
	"mania6": preload("res://scripts/niveles/mania6.gd"),
	"mania8": preload("res://scripts/niveles/mania8.gd"),
	"mania10": preload("res://scripts/niveles/mania10.gd"),
}

static func lista() -> Array:
	return lista_de(pack)

static func lista_de(cual: String) -> Array:
	if PAQUETES.has(cual):
		return PAQUETES[cual].LISTA
	match cual:
		"mios":
			return MisNiveles.lista()
		"editor":
			return [MisNiveles.nivel_borrador()]   # EL NIVEL QUE SE ESTÁ PROBANDO EN EL MODO CREATIVO
	return []

# TODOS LOS PAQUETES DEL JUEGO (SIN "mios"), EN EL ORDEN DEL MENÚ
static func paquetes() -> Array:
	return PAQUETES.keys()

static func nivel() -> Dictionary:
	return lista()[actual]

static func cantidad() -> int:
	return lista().size()
