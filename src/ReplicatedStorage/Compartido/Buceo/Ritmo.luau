--!nonstrict
-- Todas las constantes de ritmo del buceo, juntas. Los numeros de cada mejora estan en Datos/Mejoras
-- y los valores de cada cosa en Datos/*; aca va lo que no depende de un nivel. Se ajusta con sim/.
local Ritmo = {}

-- Oxigeno: consumo = 1 + porMetro * metros por segundo; con metros <= superficie recarga en recargaSeg.
Ritmo.OXIGENO = table.freeze({ porMetro = 0.0015, superficie = 2, recargaSeg = 3, bajo = 0.25 })

Ritmo.VELOCIDAD_MIN = 16 -- studs/s: debajo de 10.1 Roblox no nada; nunca bajamos de 16
Ritmo.RADIO_RECOGER = 5 -- studs: luces y tesoros se agarran solos a esta distancia
-- Fraccion de la velocidad que rinde nadando de verdad (rodeos, girar la camara). La usan Consejo y sim/.
Ritmo.EFICIENCIA_NADO = 0.75

Ritmo.ARPON = table.freeze({ cadencia = 0.8, alcance = 30, alcancePorNivel = 0.5 })
-- nivelRed = base + floor(nivel de la red / nivelCada).
Ritmo.RED = table.freeze({ nivelBase = 1, nivelCada = 4, alcance = 12, alcancePorNivel = 0.5 })
Ritmo.DRON = table.freeze({ radio = 10, radioPorNivel = 1 })

-- El record avisa (suceso `record`) cada vez que cruza un multiplo de esto (no en cada tick).
Ritmo.RECORD_AVISO = 10

-- Caminando en el pueblo: velocidadTierra = velocidad x TIERRA.
Ritmo.TIERRA = 1.6

-- Torpedos de cada submarino: cadencia (s) = max(cadenciaMin, cadencia - porNivel x (nivel - 1)); alcance
-- en studs desde el jugador hasta el borde del jefe.
Ritmo.TORPEDO = table.freeze({ cadencia = 2.5, cadenciaMin = 1, porNivel = 0.06, alcance = 60 })

-- Supuestos de la pelea (los usa Consejo.jefe para decidir si alcanza el equipo, y la simulacion).
-- No hay fase "expuesto": se le pega siempre. El aire de la pelea es solo el del tanque.
Ritmo.JEFE = table.freeze({
	punteria = 0.8, -- fraccion de los arponazos posibles que pegan
	-- fraccion de los ataques que alcanzan a quien esquiva bien (nado en linea recta y a tiempo). Cada golpe
	-- saca una fraccion del aire maximo (el tanque no lo compensa).
	golpesRecibidos = 0.15,
	golpesMalo = 0.45, -- la de quien esquiva mal (~3 veces)
	duracionMax = 90, -- s: si la pelea tarda mas que esto, hay que mejorar el arpon o el submarino
	-- bajar + margenAire x lo que gasta la pelea + subir tiene que entrar en el aire maximo
	margenAire = 1.5,
})

-- Supuestos de la simulacion (sim/Simular.luau). No los usa el juego.
Ritmo.SIM = table.freeze({
	busqueda = 16, -- studs que se desvia para agarrar una luz o una criatura que ve
	pueblo = 20, -- s en el pueblo por vuelta: salir del agua, vender, comprar y volver al agujero
	reserva = 1.3, -- sube cuando el aire que queda es reserva x lo que cuesta subir
	aireBajada = 0.5, -- baja hasta donde ida y vuelta gastan esta fraccion del aire
	tesorosAgarrados = 0.7, -- fraccion de los tesoros de la pelea que agarra
	fraccionZona = 0.5, -- junta a esta altura de la zona mas honda que tiene abierta (0 = arriba)
})

return table.freeze(Ritmo)
