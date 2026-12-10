--!nonstrict
-- El estado de una partida y sus constantes. Es un contrato rigido: Estado.nuevo lo crea y
-- GuardadoValidar lo valida campo por campo. Un campo nuevo toca los dos (solo M1).
-- Todo son numeros, textos, booleanos y tablas: nada de metatablas, y se serializa tal cual.
local Estado = {}

Estado.VERSION_GUARDADO = 2
Estado.CLAVES_PASE = table.freeze({ "mochila2", "venta2", "autoventa", "dronExtra" })
Estado.CLAVES_BOOST = table.freeze({ "oxigeno", "suerte" })
Estado.MAX_RECIBOS = 100
Estado.TOPE_MONEDAS = 1e15
Estado.MAX_CLAVES_MOCHILA = 64
-- Un recibo pagado nunca se rechaza por el tope de 2 h: lo guardable llega a 2 h + un boost.
Estado.TOPE_BOOST_GUARDADO = 8100
-- Tipo de cada ajuste: "bool" o { min, max } (entero).
Estado.AJUSTES = table.freeze({
	sonido = "bool",
	musica = "bool",
	movimiento = "bool",
	texto = table.freeze({ 1, 3 }),
})

-- ahoraSeg: segundos UTC (os.time()). semilla: opcional (uint32).
function Estado.nuevo(ahoraSeg, semilla)
	local azar = math.floor(semilla or ahoraSeg) % 4294967296
	if azar == 0 then
		azar = 1
	end
	return {
		version = Estado.VERSION_GUARDADO,
		creadoEn = ahoraSeg,
		guardadoEn = ahoraSeg,
		azar = azar,
		monedas = 0,
		mochila = {},
		mejoras = {},
		jefes = {},
		record = 0,
		boosts = { oxigeno = 0, suerte = 0 },
		guia = { hecha = false },
		ajustes = { sonido = true, musica = true, movimiento = false, texto = 1 },
		stats = { bajadas = 0, luces = 0, capturas = 0, tesoros = 0, vendido = 0, sinAire = 0 },
		tienda = { recibos = {} },
	}
end

-- Los pases viven en la memoria del servidor, nunca en el estado guardado.
function Estado.pasesVacios()
	return { mochila2 = false, venta2 = false, autoventa = false, dronExtra = false }
end

return table.freeze(Estado)
