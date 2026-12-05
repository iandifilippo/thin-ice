class_name NombresViejos
extends RefCounted

# LOS NIVELES SE RENOMBRARON (CADA MODO ES UNA REGIÓN DE LA EXPEDICIÓN). EL PROGRESO SE GUARDA POR NOMBRE,
# ASÍ QUE progreso.gd USA ESTA TABLA PARA PASAR LAS ESTRELLAS Y MARCAS DEL NOMBRE VIEJO AL NUEVO.
# MODO -> {NOMBRE VIEJO: NOMBRE NUEVO}

const TABLA := {
	"facil": {"Primeros pasos": "Primera huella", "Paso a paso": "Orilla", "Dando vueltas": "Remolino", "El pasillo largo": "Rompeolas", "La esquina": "Recodo", "El desvío": "Ensenada", "Tres islas": "Tres islotes", "Puente angosto": "Istmo", "La gran curva": "Arco de nieve", "Ida y vuelta": "Vaivén", "El muelle": "Muelle viejo", "Nieve fresca": "Nieve nueva", "Doble pasillo": "Dos orillas", "Escalones": "Terrazas", "El atajo": "Paso del norte", "La bahía": "Bahía quieta", "La vuelta larga": "Cabo largo", "La península": "Península", "El islote": "Islote", "El zigzag": "Costa quebrada", "El cruce": "Encrucijada", "Paso lateral": "Estrecho", "La herradura": "Herradura", "La cumbre": "Acantilado", "Último copo": "Fin de la costa"},
	"intermedio": {"Pisa suave": "Pisada leve", "Lago helado": "Lago dormido", "Patinaje": "Superficie", "Charco congelado": "Poza helada", "La primera grieta": "Primera fisura", "Camino que se gasta": "Hielo que cede", "Elegir ruta": "Bifurcación", "Sin repetir": "Una sola pasada", "Cuenta los pasos": "Pasos contados", "Río congelado": "Río dormido", "Glaciar": "Lengua de glaciar", "Brillo azul": "Azul profundo", "Escarcha doble": "Doble capa", "El deshielo": "Deshielo", "La orilla": "Orilla norte", "Pista resbalosa": "Espejo"},
	"dificil": {"Grietas por todos lados": "Red de grietas", "Un solo camino": "Sendero único", "Un solo intento": "Una oportunidad", "Grietas en cadena": "Reacción en cadena", "Pasos contados": "Cuenta exacta", "El final": "Corazón del hielo"},
	"reto": {"Hielo viejo": "Primer viento", "Sin vuelta atrás": "Sin regreso", "Última carrera": "Frente frío", "A toda prisa": "Ráfaga", "Carrera blanca": "Blanco total", "Sprint": "Viento en contra", "Hora punta": "Ojo de la tormenta", "Récord": "Granizo", "Meta volante": "Torbellino", "Relevos": "Relámpago", "Fotofinish": "Por un pelo", "Muerte súbita": "Ventarrón", "La última vuelta": "Calma"},
	"puentes": {"El primer interruptor": "Primer interruptor", "Con todo el peso": "Todo el peso", "Uno y luego otro": "Uno tras otro", "Todo junto": "Engranaje", "Laberinto de hielo": "Pasillos de servicio", "El botón escondido": "Botón escondido", "Cada uno por su lado": "Cada uno a lo suyo", "Abre y pasa": "Esclusa"},
	"troll": {"Naranja": "Hielo naranja", "El falso atajo": "Falso atajo", "Sin vuelta atrás": "Punto sin retorno", "El laberinto": "Laberinto", "Casi": "A un paso", "Te lo advertí": "Advertencia", "Sonrisa falsa": "Espejismo", "Naranja amarga": "Hielo podrido", "¿Seguro?": "Duda", "Ni lo pienses": "Cebo", "Tú puedes": "Fe ciega", "El jefe final": "La última trampa"},
	"laboratorio": {"Atajo morado": "Atajo violeta", "Ida sin vuelta": "Solo ida", "Rojo pasa": "Paso rojo", "Semáforo": "Tres luces", "Brocha gorda": "Pigmento", "Arcoíris": "Aurora", "Obra maestra": "Espectro", "Peso pluma": "Ligero", "Dieta": "Fundición", "Estirón": "Forja", "Metamorfosis": "Temple"},
}

# LOS PAQUETES QUE CAMBIARON DE NOMBRE: {NOMBRE VIEJO: NOMBRE NUEVO}
const PAQUETES_VIEJOS := {"extension": "puentes", "pruebas": "laboratorio"}

# EL PAQUETE RETO SE REPARTIÓ: SUS NIVELES CONTRA EL RELOJ AHORA VIVEN EN FÁCIL, INTERMEDIO Y DIFÍCIL.
# {NOMBRE DEL NIVEL: PAQUETE DONDE QUEDÓ}
const MOVIDOS := {"Primer viento": "facil", "Dos caminos": "facil", "El rodeo": "facil", "Sin regreso": "facil", "Frente frío": "facil", "Cuenta regresiva": "facil", "Contrarreloj": "facil", "Ráfaga": "facil", "Sin tiempo": "facil", "Último segundo": "facil", "Reloj de arena": "intermedio", "Prisa helada": "intermedio", "Blanco total": "intermedio", "Minuto final": "intermedio", "Tic tac": "intermedio", "Viento en contra": "intermedio", "Vuelta rápida": "intermedio", "Ojo de la tormenta": "intermedio", "Paso ligero": "intermedio", "Granizo": "intermedio", "Cronómetro": "dificil", "Segundos contados": "dificil", "Al límite": "dificil", "Sin respiro": "dificil", "Torbellino": "dificil", "Relámpago": "dificil", "Por un pelo": "dificil", "Tiempo extra": "dificil", "Ventarrón": "dificil", "Calma": "dificil"}
