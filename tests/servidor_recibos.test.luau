--!nonstrict
local Marco = require("./Marco")
local C = "../src/ReplicatedStorage/Compartido/"
local P = "../src/ServerScriptService/Servidor/Puro/"
local Recibos = require(P .. "Recibos")
local Cobro = require(P .. "Cobro")
local Estado = require(C .. "Estado")
local Config = require(C .. "Config")
local Tienda = require(C .. "Tienda")
local t = Marco.nuevo("servidor_recibos")

local function recibo(id)
	return { PurchaseId = id, PlayerId = 42, ProductId = 999, CurrencySpent = 39 }
end

-- Un cobro como el de Compras: la partida, cuantas veces se acredito y un guardado que puede fallar.
local function caja()
	local c = { estado = Estado.nuevo(1000, 3), otorgados = 0, guardados = 0, guardarOk = true }
	c.e = function(rec, clave)
		return {
			cargado = true, estado = c.estado, recibo = rec, clave = clave or "boostOxigeno",
			otorgar = function(k)
				c.otorgados += 1
				return Tienda.otorgar(c.estado, k)
			end,
			guardar = function()
				c.guardados += 1
				return c.guardarOk
			end,
		}
	end
	return c
end

t:prueba("Recibos: el mismo PurchaseId dos veces se acredita una sola vez", function()
	local e = Estado.nuevo(1000, 1)
	t:igual(Recibos.procesar(e, recibo("abc-1"), "boostOxigeno"), "otorgar")
	t:igual(Recibos.procesar(e, recibo("abc-1"), "boostOxigeno"), "repetido")
	t:igual(Recibos.procesar(e, recibo("abc-2"), "boostOxigeno"), "otorgar")
	t:igual(e.tienda.recibos, { "abc-1", "abc-2" })
end)

t:prueba("Recibos: guarda los ultimos MAX_RECIBOS (FIFO)", function()
	local e = Estado.nuevo(1000, 1)
	for i = 1, Estado.MAX_RECIBOS + 5 do
		Recibos.procesar(e, recibo("r" .. i), "boostSuerte")
	end
	t:igual(#e.tienda.recibos, Estado.MAX_RECIBOS)
	t:igual(e.tienda.recibos[1], "r6")
	t:igual(Recibos.procesar(e, recibo("r" .. (Estado.MAX_RECIBOS + 5)), "boostSuerte"), "repetido")
end)

t:prueba("Recibos: producto desconocido o recibo roto -> invalido sin anotar", function()
	local e = Estado.nuevo(1000, 1)
	t:igual(Recibos.procesar(e, recibo("x"), "gemas"), "invalido")
	t:igual(Recibos.procesar(e, recibo("x"), nil), "invalido")
	t:igual(Recibos.procesar(e, recibo(nil), "boostOxigeno"), "invalido")
	t:igual(Recibos.procesar(e, recibo(""), "boostOxigeno"), "invalido")
	t:igual(Recibos.procesar(e, "recibo", "boostOxigeno"), "invalido")
	t:igual(Recibos.procesar(e, recibo(string.rep("a", 500)), "boostOxigeno"), "invalido")
	t:igual(#e.tienda.recibos, 0)
end)

t:prueba("Recibos.idDe: numeros, ids raros y largos quedan con el formato de la partida", function()
	t:igual(Recibos.idDe(123456789), "123456789")
	t:igual(Recibos.idDe("studio-ab12"), "studio-ab12")
	local raro = Recibos.idDe("{1234-abcd} con espacios")
	t:verdadero(raro ~= nil and string.match(raro, "^[A-Za-z0-9_%-]+$") ~= nil and #raro <= 80)
	t:igual(Recibos.idDe("{1234-abcd} con espacios"), raro, "estable")
	t:verdadero(Recibos.idDe("{1234-abcd} con espacioz") ~= raro)
	local largo = string.rep("9", 120)
	t:verdadero(#Recibos.idDe(largo) <= 80)
	t:igual(Recibos.idDe(1.5), nil)
	t:igual(Recibos.idDe(-1), nil)
	t:igual(Recibos.idDe(0 / 0), nil)
end)

t:prueba("Cobro: se acredita, se guarda y recien ahi PurchaseGranted", function()
	local c = caja()
	local d, motivo = Cobro.procesar(c.e(recibo("p1")))
	t:igual(d, Cobro.OTORGADO)
	t:igual(motivo, "otorgado")
	t:igual(c.otorgados, 1)
	t:igual(c.guardados, 1)
	t:igual(c.estado.boosts.oxigeno, 900, "15 min")
end)

t:prueba("Cobro: el mismo PurchaseId repetido no da dos veces", function()
	local c = caja()
	Cobro.procesar(c.e(recibo("p1")))
	local d, motivo = Cobro.procesar(c.e(recibo("p1")))
	t:igual(d, Cobro.OTORGADO)
	t:igual(motivo, "repetido")
	t:igual(c.otorgados, 1)
	t:igual(c.estado.boosts.oxigeno, 900)
end)

t:prueba("Cobro: falla el guardado -> NotProcessedYet, y el reintento no duplica", function()
	local c = caja()
	c.guardarOk = false
	local d, motivo = Cobro.procesar(c.e(recibo("p1")))
	t:igual(d, Cobro.PENDIENTE)
	t:igual(motivo, "sin-guardar")
	c.guardarOk = true
	d, motivo = Cobro.procesar(c.e(recibo("p1")))
	t:igual(d, Cobro.OTORGADO)
	t:igual(motivo, "repetido")
	t:igual(c.otorgados, 1)
	t:igual(c.estado.boosts.oxigeno, 900)
end)

t:prueba("Cobro: un guardado que tira error tambien es NotProcessedYet", function()
	local c = caja()
	local e = c.e(recibo("p1"))
	e.guardar = function()
		error("caida")
	end
	t:igual(Cobro.procesar(e), Cobro.PENDIENTE)
end)

t:prueba("Cobro: si acreditar falla, se olvida el recibo para que el reintento acredite", function()
	local c = caja()
	local e = c.e(recibo("p1"))
	e.otorgar = function()
		return { ok = false }
	end
	local d, motivo = Cobro.procesar(e)
	t:igual(d, Cobro.PENDIENTE)
	t:igual(motivo, "fallo")
	t:igual(#c.estado.tienda.recibos, 0)
	t:igual(c.guardados, 0)
	t:igual(Cobro.procesar(c.e(recibo("p1"))), Cobro.OTORGADO)
	t:igual(c.otorgados, 1)
end)

t:prueba("Cobro: jugador ausente o sin partida cargada -> NotProcessedYet sin tocar nada", function()
	local c = caja()
	local e = c.e(recibo("p1"))
	e.cargado = false
	local d, motivo = Cobro.procesar(e)
	t:igual(d, Cobro.PENDIENTE)
	t:igual(motivo, "ausente")
	t:igual(c.otorgados + c.guardados, 0)
	t:igual(#c.estado.tienda.recibos, 0)
end)

t:prueba("Cobro: producto desconocido -> NotProcessedYet", function()
	local c = caja()
	local d, motivo = Cobro.procesar(c.e(recibo("p1"), "gemas"))
	t:igual(d, Cobro.PENDIENTE)
	t:igual(motivo, "invalido")
	t:igual(c.otorgados + c.guardados, 0)
end)

t:prueba("Cobro.claveProducto / clavePase: solo ids > 0 de Config", function()
	t:igual(Cobro.claveProducto(0), nil, "id 0 = no creado")
	t:igual(Cobro.claveProducto(-1), nil)
	t:igual(Cobro.claveProducto("123"), nil)
	t:igual(Cobro.claveProducto(0 / 0), nil)
	local antes = Config.PRODUCTOS.boostOxigeno.id
	Config.PRODUCTOS.boostOxigeno.id = 123
	t:igual(Cobro.claveProducto(123), "boostOxigeno")
	Config.PRODUCTOS.boostOxigeno.id = antes
	local antesPase = Config.PASES.mochila2.id
	Config.PASES.mochila2.id = 77
	t:igual(Cobro.clavePase(77), "mochila2")
	t:igual(Cobro.clavePase(78), nil)
	Config.PASES.mochila2.id = antesPase
end)

t:fin()
