--!nonstrict
local Marco = require("./Marco")
local C = "../src/ReplicatedStorage/Compartido/"
local Num = require(C .. "Num")
local Estado = require(C .. "Estado")
local Guardado = require(C .. "Guardado")
local Sincro = require(C .. "Sincro")
local t = Marco.nuevo("base_guardado")

local function nuevo()
	return Estado.nuevo(1800000000, 42)
end

-- Un estado con de todo.
local function lleno()
	local e = nuevo()
	e.monedas = 123456
	e.mochila = { ["luz-1"] = 3, pezlinterna = 2, ["tesoro-jefe1"] = 1 }
	e.mejoras = { tanque = 2, arpon = 1 }
	e.jefes = { jefe1 = true }
	e.record = 340
	e.boosts = { oxigeno = 900.5, suerte = 8100 }
	e.guia.hecha = true
	e.ajustes = { sonido = false, musica = true, movimiento = true, texto = 3 }
	e.stats = { bajadas = 5, luces = 40, capturas = 7, tesoros = 2, vendido = 9999, sinAire = 1 }
	e.tienda.recibos = { "abc-123", "h00ff00ff00ff00ff" }
	return e
end

local function plano()
	return Guardado.serializar(lleno())
end

t:prueba("estado nuevo: la forma del contrato", function()
	local e = nuevo()
	t:igual(e.version, 2)
	t:igual(e.monedas, 0)
	t:igual(e.mochila, {})
	t:igual(e.mejoras, {})
	t:igual(e.jefes, {})
	t:igual(e.record, 0)
	t:igual(e.boosts, { oxigeno = 0, suerte = 0 })
	t:igual(e.guia, { hecha = false })
	t:igual(e.ajustes, { sonido = true, musica = true, movimiento = false, texto = 1 })
	t:igual(e.stats, { bajadas = 0, luces = 0, capturas = 0, tesoros = 0, vendido = 0, sinAire = 0 })
	t:igual(e.tienda, { recibos = {} })
	t:igual(e.creadoEn, 1800000000)
	t:igual(e.azar, 42)
	t:verdadero(Estado.nuevo(1800000000).azar == 1800000000 % 4294967296)
	t:verdadero(Estado.nuevo(0).azar == 1)
	t:verdadero(Estado.nuevo(5, 4294967296).azar == 1, "0 mod 2^32 pasa a 1")
	t:igual(Estado.pasesVacios(), { mochila2 = false, venta2 = false, autoventa = false, dronExtra = false })
end)

t:prueba("ida y vuelta de un estado lleno", function()
	local e = lleno()
	local ok, r = Guardado.deserializar(Guardado.serializar(e))
	t:verdadero(ok, tostring(r))
	t:igual(r, e)
	local ok2, r2 = Guardado.deserializar(Guardado.serializar(nuevo()))
	t:verdadero(ok2)
	t:igual(r2, nuevo())
end)

t:prueba("serializar copia: no comparte tablas y acepta `vivo` sin cambiar nada", function()
	local e = lleno()
	local p = Guardado.serializar(e, true)
	t:igual(p, Guardado.serializar(e))
	p.mochila["luz-1"] = 99
	t:igual(e.mochila["luz-1"], 3)
	t:igual(Guardado.serializarClave(e, "mejoras"), e.mejoras)
	t:verdadero(Guardado.serializarClave(e, "mejoras") ~= e.mejoras)
	local ok = Guardado.deserializar(Guardado.serializar(e), true)
	t:verdadero(ok)
end)

t:prueba("lo plano no tiene metatablas", function()
	local function revisa(v)
		t:verdadero(type(v) ~= "table" or (getmetatable(v) == nil and not Num.es(v)))
		if type(v) == "table" then
			for _, x in v do
				revisa(x)
			end
		end
	end
	revisa(plano())
end)

t:prueba("CLAVES cubre todo el estado y nada de mas", function()
	local e = nuevo()
	local en = {}
	for _, c in Guardado.CLAVES do
		en[c] = true
		t:verdadero(e[c] ~= nil, "sobra la clave " .. c)
	end
	for k in e do
		t:verdadero(en[k], "falta la clave " .. k)
	end
	t:igual(#Guardado.CLAVES, 14)
end)

t:prueba("rechaza lo que no es una partida", function()
	t:igual((Guardado.deserializar(nil)), false)
	t:igual((Guardado.deserializar("texto")), false)
	t:igual((Guardado.deserializar({})), false)
	local ok, motivo = Guardado.deserializar({})
	t:igual(ok, false)
	t:igual(motivo, "invalid data")
end)

t:prueba("rechaza la version 1 y cualquier otra", function()
	for _, v in { 0, 1, 3, 99, 1.5, -1, "2", 0 / 0 } do
		local p = plano()
		p.version = v
		t:igual((Guardado.deserializar(p)), false, "version " .. tostring(v))
	end
end)

t:prueba("rechaza una partida de la v1", function()
	local p = plano()
	p.luz = "1e3"
	p.criaturas = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
	t:igual((Guardado.deserializar(p)), false)
end)

t:prueba("rechaza claves de mas o de menos", function()
	local casos = {
		function(p) p.extra = 1 end,
		function(p) p.respaldo = {} end,
		function(p) p.monedas = nil end,
		function(p) p.boosts = nil end,
		function(p) p.stats.nueva = 1 end,
		function(p) p.stats.sinAire = nil end,
		function(p) p.ajustes.vibracion = true end,
		function(p) p.ajustes.texto = nil end,
		function(p) p.guia.otra = true end,
		function(p) p.guia = {} end,
		function(p) p.boosts.otro = 1 end,
		function(p) p.tienda.boostSeg = 0 end,
	}
	for i, caso in casos do
		local p = plano()
		caso(p)
		t:igual((Guardado.deserializar(p)), false, "caso " .. i)
	end
end)

t:prueba("rechaza NaN, inf, tipos, rangos y negativos", function()
	local casos = {
		function(p) p.monedas = 0 / 0 end,
		function(p) p.monedas = math.huge end,
		function(p) p.monedas = -1 end,
		function(p) p.monedas = 1.5 end,
		function(p) p.monedas = "5" end,
		function(p) p.monedas = 1e15 + 2 end,
		function(p) p.record = -1 end,
		function(p) p.record = 1e6 + 1 end,
		function(p) p.record = 0.5 end,
		function(p) p.azar = 0 end,
		function(p) p.azar = 4294967296 end,
		function(p) p.azar = 0 / 0 end,
		function(p) p.creadoEn = -1 end,
		function(p) p.guardadoEn = 1e10 + 1 end,
		function(p) p.guardadoEn = "hoy" end,
		function(p) p.boosts.oxigeno = -1 end,
		function(p) p.boosts.oxigeno = 8101 end,
		function(p) p.boosts.suerte = 0 / 0 end,
		function(p) p.boosts.suerte = math.huge end,
		function(p) p.guia.hecha = 1 end,
		function(p) p.ajustes.sonido = 1 end,
		function(p) p.ajustes.movimiento = "si" end,
		function(p) p.ajustes.texto = 0 end,
		function(p) p.ajustes.texto = 4 end,
		function(p) p.ajustes.texto = 1.5 end,
		function(p) p.ajustes.texto = true end,
		function(p) p.stats.luces = -1 end,
		function(p) p.stats.vendido = 1e15 + 2 end,
		function(p) p.stats.bajadas = 0.5 end,
		function(p) p.stats.tesoros = 0 / 0 end,
		function(p) p.tienda.recibos = { "a b" } end,
		function(p) p.tienda.recibos = { 5 } end,
		function(p) p.tienda.recibos = { string.rep("a", 81) } end,
		function(p) p.tienda.recibos = { [2] = "x" } end,
		function(p) p.tienda.recibos = table.create(101, "a") end,
	}
	for i, caso in casos do
		local p = plano()
		caso(p)
		t:igual((Guardado.deserializar(p)), false, "caso " .. i)
	end
end)

t:prueba("rechaza mochila, mejoras y jefes mal formados", function()
	local casos = {
		function(p) p.mochila = { ["luz 1"] = 1 } end,
		function(p) p.mochila = { ["luz-1"] = 0 } end,
		function(p) p.mochila = { ["luz-1"] = -2 } end,
		function(p) p.mochila = { ["luz-1"] = 1.5 } end,
		function(p) p.mochila = { ["luz-1"] = 1e6 + 1 } end,
		function(p) p.mochila = { ["luz-1"] = "3" } end,
		function(p) p.mochila = { [1] = 3 } end,
		function(p) p.mochila = { [string.rep("a", 41)] = 3 } end,
		function(p) p.mejoras = { tanque = 0 } end,
		function(p) p.mejoras = { tanque = 1001 } end,
		function(p) p.mejoras = { ["a b"] = 1 } end,
		function(p) p.jefes = { jefe1 = false } end,
		function(p) p.jefes = { jefe1 = 1 } end,
		function(p) p.jefes = { ["a b"] = true } end,
		function(p) p.jefes = { "jefe1" } end,
	}
	for i, caso in casos do
		local p = plano()
		caso(p)
		t:igual((Guardado.deserializar(p)), false, "caso " .. i)
	end
	local function muchos(n, valor)
		local m = {}
		for i = 1, n do
			m["k" .. i] = valor
		end
		return m
	end
	local p = plano()
	p.mochila = muchos(64, 1)
	t:verdadero((Guardado.deserializar(p)), "64 claves entran")
	p.mochila = muchos(65, 1)
	t:igual((Guardado.deserializar(p)), false, "mas de 64 items")
	p = plano()
	p.mejoras = muchos(32, 1)
	t:verdadero((Guardado.deserializar(p)), "32 mejoras entran")
	p.mejoras = muchos(33, 1)
	t:igual((Guardado.deserializar(p)), false, "mas de 32 mejoras")
	p = plano()
	p.jefes = muchos(65, true)
	t:igual((Guardado.deserializar(p)), false, "mas de 64 jefes")
end)

t:prueba("los topes exactos entran", function()
	local p = plano()
	p.monedas = 1e15
	p.record = 1e6
	p.boosts = { oxigeno = 8100, suerte = 0 }
	p.stats.luces = 1e15
	p.mochila = { ["luz-1"] = 1e6 }
	p.mejoras = { tanque = 1000 }
	p.ajustes.texto = 3
	p.tienda.recibos = table.create(100, "a")
	t:verdadero((Guardado.deserializar(p)))
end)

t:prueba("aPlano y dePlano", function()
	local suceso = { tipo = "vendio", monedas = Num.de("2.5e30"), lista = { 1, 2, Num.de(3) }, anidado = { a = { b = { c = true } } } }
	local p = Guardado.aPlano(suceso)
	t:igual(p.monedas, { ["$n"] = "2.5e30" })
	t:igual(p.lista[3], { ["$n"] = "3e0" })
	t:igual(p.tipo, "vendio")
	t:verdadero(getmetatable(p.monedas) == nil)
	t:igual(Guardado.dePlano(p), suceso)
	t:verdadero(Num.es(Guardado.dePlano(p).monedas))
	t:igual(Guardado.aPlano(5), 5)
	t:igual(Guardado.aPlano("x"), "x")
end)

t:prueba("aPlano y dePlano rechazan lo raro", function()
	t:igual(Guardado.aPlano({ f = print }), nil)
	t:igual(Guardado.aPlano({ n = 0 / 0 }), nil)
	t:igual(Guardado.aPlano({ n = math.huge }), nil)
	t:igual(Guardado.aPlano(0 / 0), nil)
	local hondo = { a = { b = { c = { d = { e = { f = { g = 1 } } } } } } }
	t:igual(Guardado.aPlano(hondo), nil, "mas de 6 niveles")
	t:verdadero(Guardado.aPlano({ a = { b = { c = { d = { e = 1 } } } } }) ~= nil)
	local ancho = {}
	for i = 1, 201 do
		ancho["k" .. i] = i
	end
	t:igual(Guardado.aPlano(ancho), nil, "mas de 200 claves")
	t:igual(Guardado.dePlano({ ["$n"] = "basura" }), nil)
	t:igual(Guardado.dePlano({ ["$n"] = 5 }), nil)
	t:igual(Guardado.dePlano({ ["$n"] = "1e1", otro = 1 }), nil)
	t:igual(Guardado.dePlano({ n = 0 / 0 }), nil)
	t:igual(Guardado.dePlano({ f = print }), nil)
end)

t:prueba("lo serializado se puede sincronizar", function()
	local e = nuevo()
	local ultimo = {}
	local primero = Sincro.diferencias(ultimo, Guardado.serializar(e))
	t:verdadero(primero ~= nil and primero.monedas ~= nil)
	t:igual(Sincro.diferencias(ultimo, Guardado.serializar(e)), nil)
	e.monedas = 10
	e.mochila["luz-1"] = 2
	local parche = Sincro.diferencias(ultimo, Guardado.serializar(e))
	t:igual(parche, { monedas = 10, mochila = { ["luz-1"] = 2 } })
	local base = Sincro.fusionar({}, primero)
	Sincro.fusionar(base, parche)
	local ok, r = Guardado.deserializar(base)
	t:verdadero(ok)
	t:igual(r, e)
end)

t:fin()
