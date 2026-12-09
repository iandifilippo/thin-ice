class_name Niveles
extends RefCounted

# PAQUETE Y NIVEL QUE SE ESTÁN JUGANDO
static var pack := "facil"
static var actual := 0
static var volver_a_niveles := false   # AL SALIR DE UN NIVEL, EL MENÚ ABRE LA SELECCIÓN DE NIVEL

# LETRAS: . AGUA, N NIEVE, I INICIO, H HIELO (AGUANTA 2), G GRIETA (AGUANTA 1), M META, P PARED
# CADA PAQUETE ES UN ARCHIVO EN scripts/niveles/. EL ORDEN DE AQUÍ ES EL ORDEN DEL MENÚ
const PAQUETES := {
	"tutorial_bloque": preload("res://scripts/niveles/tutorial_bloque.gd"),
	"tutorial_cubo": preload("res://scripts/niveles/tutorial_cubo.gd"),
	"tutorial_pro": preload("res://scripts/niveles/tutorial_pro.gd"),
	"despegue": preload("res://scripts/niveles/despegue.gd"),
	"quiebre": preload("res://scripts/niveles/quiebre.gd"),
	"rebote": preload("res://scripts/niveles/rebote.gd"),
	"expedicion": preload("res://scripts/niveles/expedicion.gd"),
	"sombra": preload("res://scripts/niveles/sombra.gd"),
	"aventura": preload("res://scripts/niveles/aventura.gd"),
	"volcan": preload("res://scripts/niveles/volcan.gd"),
	"facil": preload("res://scripts/niveles/facil.gd"),
	"intermedio": preload("res://scripts/niveles/intermedio.gd"),
	"dificil": preload("res://scripts/niveles/dificil.gd"),
	"mania6": preload("res://scripts/niveles/mania6.gd"),
	"mania7": preload("res://scripts/niveles/mania7.gd"),
	"mania8": preload("res://scripts/niveles/mania8.gd"),
	"mania9": preload("res://scripts/niveles/mania9.gd"),
	"mania10": preload("res://scripts/niveles/mania10.gd"),
	"mania12": preload("res://scripts/niveles/mania12.gd"),
	"puentes": preload("res://scripts/niveles/puentes.gd"),
	"puentes2": preload("res://scripts/niveles/puentes2.gd"),
	"troll": preload("res://scripts/niveles/troll.gd"),
	"resbaloso": preload("res://scripts/niveles/resbaloso.gd"),
	"resbaloso2": preload("res://scripts/niveles/resbaloso2.gd"),
	"deshielo": preload("res://scripts/niveles/deshielo.gd"),
	"deshielo2": preload("res://scripts/niveles/deshielo2.gd"),
	"deshielo3": preload("res://scripts/niveles/deshielo3.gd"),
	"pintura": preload("res://scripts/niveles/pintura.gd"),
	"pintura2": preload("res://scripts/niveles/pintura2.gd"),
	"portales": preload("res://scripts/niveles/portales.gd"),
	"portales2": preload("res://scripts/niveles/portales2.gd"),
	"forja": preload("res://scripts/niveles/forja.gd"),
	"forja2": preload("res://scripts/niveles/forja2.gd"),
	"prismas": preload("res://scripts/niveles/prismas.gd"),
	"prismas2": preload("res://scripts/niveles/prismas2.gd"),
	"cumbres": preload("res://scripts/niveles/cumbres.gd"),
	"imanes": preload("res://scripts/niveles/imanes.gd"),
	"imanes2": preload("res://scripts/niveles/imanes2.gd"),
	"archipielago": preload("res://scripts/niveles/archipielago.gd"),
	"cumbres2": preload("res://scripts/niveles/cumbres2.gd"),
	"maestro": preload("res://scripts/niveles/maestro.gd"),
	"relampago": preload("res://scripts/niveles/relampago.gd"),
	"travesia": preload("res://scripts/niveles/travesia.gd"),
	"mundial": preload("res://scripts/niveles/mundial.gd"),
	"imposible": preload("res://scripts/niveles/imposible.gd"),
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
