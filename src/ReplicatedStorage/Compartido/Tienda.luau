--!nonstrict
-- Tienda con Robux (pura): que da cada pase y producto, sus efectos y la lista para el panel.
-- Los precios los cobra Roblox; aca solo se describe y se acredita lo que el servidor ya verifico.
local Config = require("./Config")
local Estado = require("./Estado")

local Tienda = {}

Tienda.BOOST_SEG = 900
Tienda.TOPE_BOOST_SEG = 7200

local function item(clave, nombre, texto)
	return table.freeze({ clave = clave, nombre = nombre, texto = texto })
end

Tienda.PASES = table.freeze({
	item("mochila2", "2x Backpack", "Carry twice as much. Forever."),
	item("venta2", "2x Sell", "Everything sells for double. Forever."),
	item("autoventa", "Auto-Sell", "Sell from the water as you collect. You still need air."),
	item("dronExtra", "Extra Sub", "A second mini sub follows you and fires torpedoes."),
})

Tienda.PRODUCTOS = table.freeze({
	item("boostOxigeno", "Air Boost (15 min)", "50% more air for 15 minutes. Stacks up to 2 hours."),
	item("boostSuerte", "Treasure Boost (15 min)", "Treasures pay 50% more for 15 minutes. Stacks up to 2 hours."),
})

-- Multiplicadores y cantidades que da cada uno (autoventa es un si/no: no tiene numero).
Tienda.EFECTOS = table.freeze({ mochila2 = 2, venta2 = 2, dronExtra = 1, boostOxigeno = 1.5, boostSuerte = 1.5 })
Tienda.BOOST_DE = table.freeze({ boostOxigeno = "oxigeno", boostSuerte = "suerte" })
Tienda.PIE = "Nothing here is random. Everything is optional."

local function finito(x)
	return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end

-- Acredita un producto ya cobrado: suma BOOST_SEG siempre (hasta lo guardable), aunque pase de 2 h.
function Tienda.otorgar(estado, clave)
	local boost = type(clave) == "string" and Tienda.BOOST_DE[clave] or nil
	if boost == nil then
		return { ok = false, motivo = "Unknown item." }
	end
	local b = estado.boosts
	b[boost] = math.min(Estado.TOPE_BOOST_GUARDADO, (b[boost] or 0) + Tienda.BOOST_SEG)
	return { ok = true }
end

-- Solo en juego activo (la ausencia no gasta boost).
function Tienda.descontar(estado, dt)
	if not finito(dt) or dt <= 0 then
		return
	end
	local b = estado.boosts
	for _, k in ipairs(Estado.CLAVES_BOOST) do
		b[k] = math.max(0, (b[k] or 0) - dt)
	end
end

local function idDe(lista, clave)
	local c = lista[clave]
	if c == nil then
		return 0, 0
	end
	return (if finito(c.id) then c.id else 0), c.precioSugerido
end

-- Para el panel, en orden fijo. pases = { [clave] = bool }.
function Tienda.info(estado, pases)
	pases = pases or {}
	local r = { pases = {}, productos = {}, pie = Tienda.PIE }
	for _, p in ipairs(Tienda.PASES) do
		local id, precio = idDe(Config.PASES, p.clave)
		table.insert(r.pases, {
			clave = p.clave, nombre = p.nombre, texto = p.texto,
			id = id, precioSugerido = precio, comprado = pases[p.clave] == true,
		})
	end
	for _, p in ipairs(Tienda.PRODUCTOS) do
		local id, precio = idDe(Config.PRODUCTOS, p.clave)
		local restante = estado and estado.boosts and estado.boosts[Tienda.BOOST_DE[p.clave]] or 0
		table.insert(r.productos, {
			clave = p.clave, nombre = p.nombre, texto = p.texto,
			id = id, precioSugerido = precio, restante = restante,
			disponible = restante + Tienda.BOOST_SEG <= Tienda.TOPE_BOOST_SEG,
		})
	end
	return r
end

return table.freeze(Tienda)
