--!nonstrict
local Marco = require("./Marco")
local C = "../src/ReplicatedStorage/Compartido/"
local Tienda = require(C .. "Tienda")
local Estado = require(C .. "Estado")
local Config = require(C .. "Config")
local t = Marco.nuevo("base_tienda")

t:prueba("las listas, en orden fijo y con los textos del contrato", function()
	local claves = {}
	for _, p in Tienda.PASES do
		table.insert(claves, p.clave)
	end
	t:igual(claves, { "mochila2", "venta2", "autoventa", "dronExtra" })
	claves = {}
	for _, p in Tienda.PRODUCTOS do
		table.insert(claves, p.clave)
	end
	t:igual(claves, { "boostOxigeno", "boostSuerte" })
	t:igual(Tienda.PASES[1].nombre, "2x Backpack")
	t:igual(Tienda.PASES[1].texto, "Carry twice as much. Forever.")
	t:igual(Tienda.PASES[2].nombre, "2x Sell")
	t:igual(Tienda.PASES[2].texto, "Everything sells for double. Forever.")
	t:igual(Tienda.PASES[3].nombre, "Auto-Sell")
	t:igual(Tienda.PASES[3].texto, "Sell from the water as you collect. You still need air.")
	t:igual(Tienda.PASES[4].nombre, "Extra Sub")
	t:igual(Tienda.PASES[4].texto, "A second mini sub follows you and fires torpedoes.")
	t:igual(Tienda.PRODUCTOS[1].nombre, "Air Boost (15 min)")
	t:igual(Tienda.PRODUCTOS[1].texto, "50% more air for 15 minutes. Stacks up to 2 hours.")
	t:igual(Tienda.PRODUCTOS[2].nombre, "Treasure Boost (15 min)")
	t:igual(Tienda.PRODUCTOS[2].texto, "Treasures pay 50% more for 15 minutes. Stacks up to 2 hours.")
	-- Todo lo que ve el jugador es ASCII (nada de caracteres raros en las fuentes)
	for _, lista in { Tienda.PASES, Tienda.PRODUCTOS } do
		for _, p in lista do
			t:verdadero(string.match(p.nombre .. p.texto, "^[\32-\126]+$") ~= nil, p.clave)
		end
	end
end)

t:prueba("las claves coinciden con Config y Estado", function()
	for _, p in Tienda.PASES do
		t:verdadero(Config.PASES[p.clave] ~= nil, p.clave)
		t:verdadero(table.find(Estado.CLAVES_PASE, p.clave) ~= nil, p.clave)
	end
	for _, p in Tienda.PRODUCTOS do
		t:verdadero(Config.PRODUCTOS[p.clave] ~= nil, p.clave)
	end
	t:igual(#Tienda.PASES, 4)
	t:igual(#Tienda.PRODUCTOS, 2)
end)

t:prueba("EFECTOS y BOOST_DE", function()
	t:igual(Tienda.EFECTOS, { mochila2 = 2, venta2 = 2, dronExtra = 1, boostOxigeno = 1.5, boostSuerte = 1.5 })
	t:igual(Tienda.BOOST_DE, { boostOxigeno = "oxigeno", boostSuerte = "suerte" })
	t:igual(Tienda.BOOST_SEG, 900)
	t:igual(Tienda.TOPE_BOOST_SEG, 7200)
	for _, b in Tienda.BOOST_DE do
		t:verdadero(table.find(Estado.CLAVES_BOOST, b) ~= nil)
	end
end)

t:prueba("otorgar suma 900 s y llega a 8100", function()
	local e = Estado.nuevo(1000, 1)
	t:igual(Tienda.otorgar(e, "boostOxigeno"), { ok = true })
	t:igual(e.boosts, { oxigeno = 900, suerte = 0 })
	t:igual(Tienda.otorgar(e, "boostSuerte"), { ok = true })
	t:igual(e.boosts, { oxigeno = 900, suerte = 900 })
	for _ = 1, 8 do
		t:verdadero(Tienda.otorgar(e, "boostOxigeno").ok)
	end
	t:igual(e.boosts.oxigeno, 8100)
	t:verdadero(Tienda.otorgar(e, "boostOxigeno").ok, "un recibo pagado nunca se rechaza por el tope")
	t:igual(e.boosts.oxigeno, 8100, "tope guardable")
end)

t:prueba("otorgar siempre suma aunque ya pase de 2 h", function()
	local e = Estado.nuevo(1000, 1)
	e.boosts.suerte = 7200
	t:verdadero(Tienda.otorgar(e, "boostSuerte").ok)
	t:igual(e.boosts.suerte, 8100)
	e.boosts.suerte = 7500
	Tienda.otorgar(e, "boostSuerte")
	t:igual(e.boosts.suerte, 8100)
end)

t:prueba("otorgar lo desconocido (y los pases) no hace nada", function()
	local e = Estado.nuevo(1000, 1)
	for _, k in { "gemas", "mochila2", "", 5, "__index" } do
		local r = Tienda.otorgar(e, k)
		t:igual(r.ok, false, tostring(k))
	end
	t:igual(Tienda.otorgar(e, nil).ok, false)
	t:igual(e.boosts, { oxigeno = 0, suerte = 0 })
end)

t:prueba("descontar baja los dos boosts y nunca pasa de 0", function()
	local e = Estado.nuevo(1000, 1)
	e.boosts = { oxigeno = 100, suerte = 5 }
	Tienda.descontar(e, 10)
	t:igual(e.boosts, { oxigeno = 90, suerte = 0 })
	Tienda.descontar(e, 1000)
	t:igual(e.boosts, { oxigeno = 0, suerte = 0 })
	Tienda.descontar(e, 5)
	t:igual(e.boosts, { oxigeno = 0, suerte = 0 })
end)

t:prueba("descontar ignora dt raro", function()
	local e = Estado.nuevo(1000, 1)
	e.boosts = { oxigeno = 100, suerte = 50 }
	for _, dt in { 0, -5, 0 / 0, math.huge, -math.huge, "3", {}, true } do
		Tienda.descontar(e, dt)
	end
	Tienda.descontar(e, nil)
	t:igual(e.boosts, { oxigeno = 100, suerte = 50 })
end)

t:prueba("info: pases y productos en orden, con ids y precios de Config", function()
	local e = Estado.nuevo(1000, 1)
	local i = Tienda.info(e, { mochila2 = true })
	t:igual(i.pie, "Nothing here is random. Everything is optional.")
	t:igual(#i.pases, 4)
	t:igual(#i.productos, 2)
	t:igual(i.pases[1].clave, "mochila2")
	t:igual(i.pases[1].comprado, true)
	t:igual(i.pases[2].comprado, false)
	t:igual(i.pases[4].clave, "dronExtra")
	t:igual(i.pases[1].nombre, "2x Backpack")
	t:igual(i.pases[1].texto, "Carry twice as much. Forever.")
	t:igual(i.pases[1].id, 0)
	t:igual(i.pases[1].precioSugerido, 199)
	t:igual(i.pases[3].precioSugerido, 299)
	t:igual(i.productos[1].clave, "boostOxigeno")
	t:igual(i.productos[2].clave, "boostSuerte")
	t:igual(i.productos[1].precioSugerido, 29)
	t:igual(i.productos[2].precioSugerido, 39)
	t:igual(i.productos[1].restante, 0)
end)

t:prueba("info: disponible = restante + 900 <= 7200", function()
	local e = Estado.nuevo(1000, 1)
	e.boosts.oxigeno = 6300
	e.boosts.suerte = 6301
	local i = Tienda.info(e, {})
	t:igual(i.productos[1].restante, 6300)
	t:igual(i.productos[1].disponible, true, "6300 + 900 = 7200 entra")
	t:igual(i.productos[2].restante, 6301)
	t:igual(i.productos[2].disponible, false)
	e.boosts.oxigeno = 0
	t:igual(Tienda.info(e, {}).productos[1].disponible, true)
end)

t:prueba("info: usa el id de Config cuando esta cargado y tolera pases nil", function()
	local antes = Config.PASES.venta2.id
	Config.PASES.venta2.id = 777
	local i = Tienda.info(Estado.nuevo(1000, 1), nil)
	Config.PASES.venta2.id = antes
	t:igual(i.pases[2].id, 777)
	t:igual(i.pases[2].comprado, false)
	local j = Tienda.info(nil, nil)
	t:igual(j.productos[1].restante, 0)
	t:igual(j.productos[1].disponible, true)
end)

t:fin()
