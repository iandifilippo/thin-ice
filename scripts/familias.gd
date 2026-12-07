class_name Familias
extends RefCounted

# LOS PAQUETES AGRUPADOS POR MODO, COMO EN FLOW FREE: CADA MODO TIENE SU PAQUETE NORMAL Y SUS MANÍAS (MÁS GRANDES
# Y MÁS DIFÍCILES). LOS PAQUETES NORMALES ESTÁN ABIERTOS; CADA MANÍA SE ABRE AL TERMINAR EL PAQUETE QUE PIDE
# (TODOS SUS NIVELES GANADOS). "DESBLOQUEAR TODO" (tienda.gd) LOS ABRE TODOS.
# SOLO SE MUESTRAN LOS PAQUETES QUE EXISTEN EN niveles.gd

const LISTA := [
	{"id": "fam_clasico", "paquetes": ["facil", "intermedio", "dificil", "mania6", "mania7", "mania8", "mania9", "mania10", "mania12", "maestro"]},
	{"id": "fam_aventura", "paquetes": ["despegue", "quiebre", "rebote", "agarre", "sombra", "expedicion", "aventura"]},
	{"id": "fam_puentes", "paquetes": ["puentes", "puentes2", "troll"]},
	{"id": "fam_resbaloso", "paquetes": ["resbaloso", "resbaloso2"]},
	{"id": "fam_deshielo", "paquetes": ["deshielo", "deshielo2", "deshielo3"]},
	{"id": "fam_pintura", "paquetes": ["pintura", "pintura2"]},
	{"id": "fam_portales", "paquetes": ["portales", "portales2"]},
	{"id": "fam_forja", "paquetes": ["forja", "forja2"]},
	{"id": "fam_prismas", "paquetes": ["prismas", "prismas2"]},
	{"id": "fam_cumbres", "paquetes": ["cumbres", "imanes", "cumbres2", "imanes2", "archipielago"]},
	{"id": "fam_especial", "paquetes": ["relampago", "travesia", "mundial", "imposible"]},
]
# LOS TUTORIALES (DEBAJO DE JUGAR) SE MUESTRAN COMO UN MODO MÁS, PERO NO ESTÁN EN LA LISTA DE MODOS
const TUTORIAL := {"id": "fam_tutorial", "paquetes": ["tutorial_bloque", "tutorial_cubo", "tutorial_pro"]}
# QUÉ PAQUETE HAY QUE TERMINAR PARA ABRIR CADA MANÍA (LOS QUE NO ESTÁN AQUÍ VIENEN ABIERTOS)
const PIDE_ANTES := {
	"mania6": "dificil", "mania7": "mania6", "mania8": "mania7", "mania9": "mania8", "mania10": "mania9", "mania12": "mania10",
	"puentes2": "puentes", "troll": "puentes2", "resbaloso2": "resbaloso", "deshielo2": "deshielo", "deshielo3": "deshielo2",
	"pintura2": "pintura", "portales2": "portales", "forja2": "forja", "prismas2": "prismas", "cumbres2": "cumbres", "imanes2": "imanes", "archipielago": "imanes",
	"aventura": "despegue", "expedicion": "despegue", "maestro": "dificil", "travesia": "relampago", "mundial": "dificil", "imposible": "mundial",
}

static func familias() -> Array:
	var out := []
	for f in LISTA:
		var hay := paquetes(f)
		if not hay.is_empty():
			out.append(f)
	return out

static func paquetes(f: Dictionary) -> Array:
	var out := []
	for p in f["paquetes"]:
		if Niveles.PAQUETES.has(p):
			out.append(p)
	return out

static func de(pack: String) -> Dictionary:
	if (TUTORIAL["paquetes"] as Array).has(pack):
		return TUTORIAL
	for f in LISTA:
		if (f["paquetes"] as Array).has(pack):
			return f
	return {}

# EL PAQUETE QUE HAY QUE TERMINAR ANTES DE ABRIR ESTE ("" = NINGUNO)
static func requisito(pack: String) -> String:
	var antes: String = PIDE_ANTES.get(pack, "")
	return antes if Niveles.PAQUETES.has(antes) else ""

static func abierto(pack: String) -> bool:
	if Tienda.todo_libre():
		return true
	var antes := requisito(pack)
	return antes == "" or completo(antes)

# TODOS LOS NIVELES DEL PAQUETE GANADOS (CON AL MENOS UNA ESTRELLA)
static func completo(pack: String) -> bool:
	var n := Niveles.lista_de(pack).size()
	for i in n:
		if Progreso.estrellas(pack, i) <= 0:
			return false
	return n > 0
