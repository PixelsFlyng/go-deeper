--!nonstrict
--[[
	CONFIG / CONFIGURACION: lo unico que se edita a mano. Va al cliente: nada secreto aca.

	EN: How to set up purchases (Creator Hub, creator.roblox.com > your experience > Monetization):
	  1. Passes: create 4 passes (2x Backpack, 2x Sell, Auto-Sell, Extra Sub) and paste each "Pass ID"
	     in PASES below (the id field of that pass).
	  2. Developer Products: create 2 products (Air Boost, Treasure Boost) and paste each "Product ID"
	     in PRODUCTOS below.
	  3. Set each price in Creator Hub. precioSugerido is only the Robux price this file suggests
	     (what the shop shows until Roblox answers); Roblox charges the real price.
	  An id of 0 means "not created yet": that item shows as unavailable.
	  Audio: paste "rbxassetid://..." ids you are licensed to use in SONIDOS and MUSICA. Empty = silence.

	ES: Como configurar las compras (Creator Hub > tu experiencia > Monetizacion):
	  1. Pases: crea 4 pases (2x Backpack, 2x Sell, Auto-Sell, Extra Sub) y pega el id de cada uno en
	     PASES (campo id).
	  2. Productos: crea 2 productos (Air Boost, Treasure Boost) y pega el id de cada uno en PRODUCTOS.
	  3. Pone el precio en Creator Hub. precioSugerido es solo el precio en Robux que muestra la tienda
	     hasta que Roblox responde; Roblox cobra el real.
	  id = 0 significa "todavia no creado": ese item aparece como no disponible.
	  Audio: pega ids "rbxassetid://..." con licencia en SONIDOS y MUSICA. Vacio = sin sonido.
]]

local Config = {}

Config.PASES = {
	mochila2 = { id = 0, precioSugerido = 199 },
	venta2 = { id = 0, precioSugerido = 249 },
	autoventa = { id = 0, precioSugerido = 299 },
	dronExtra = { id = 0, precioSugerido = 199 },
}

Config.PRODUCTOS = {
	boostOxigeno = { id = 0, precioSugerido = 29 },
	boostSuerte = { id = 0, precioSugerido = 39 },
}

Config.SIMULADOR_STUDIO = true -- solo vale en Studio: el servidor lo controla con RunService:IsStudio()
Config.DATASTORE = "GoDeeper_v2" -- formato nuevo: la clave de la v1 no se lee
Config.PREFIJO_CLAVE = "p_"
Config.MAX_JUGADORES = 8
Config.AUTOGUARDADO_SEG = 120
Config.SESION_TTL_SEG = 600
Config.TICK_SEG = 0.2
Config.SINCRO_SEG = 0.5
Config.LIMITE_PEDIDOS = { tasa = 8, rafaga = 16 }
Config.LIMITE_ACCIONES = { tasa = 10, rafaga = 20 }
-- Los de respaldo los pone Sonido (cliente); vacio = el de respaldo.
Config.SONIDOS = {
	oxigenoBajo = "", agarrar = "", captura = "", vender = "", mejora = "", jefeAviso = "",
	golpe = "", victoria = "", error = "", boton = "", chapuzon = "",
	torpedo = "", explosion = "", tesoro = "", compuerta = "", jefeMuere = "", aireCritico = "",
}
Config.MUSICA = {} -- ids "rbxassetid://..." de audio con licencia; vacio = sin musica
Config.VERSION_JUEGO = "3.0.0"

return Config
