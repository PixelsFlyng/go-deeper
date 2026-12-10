--!nonstrict
-- La mochila (puro, sin estado propio): que vale cada clave, contar, agregar, vender y perder la mitad.
-- Claves: "luz-<idZona>", "<idCriatura>", "tesoro-<idJefe>". La usa Partida.
local Zonas = require("./Datos/Zonas")
local Criaturas = require("./Datos/Criaturas")
local Jefes = require("./Datos/Jefes")

local Mochila = {}

-- Monedas por unidad (sin pases); 0 si la clave no existe en los datos.
function Mochila.valor(clave)
	if type(clave) ~= "string" or #clave > 40 then
		return 0
	end
	local c = Criaturas.porId[clave]
	if c then
		return c.valor
	end
	local zona = string.match(clave, "^luz%-(.+)$")
	if zona and Zonas.porId[zona] then
		return Zonas.porId[zona].luces.valor
	end
	local jefe = string.match(clave, "^tesoro%-(.+)$")
	if jefe and Jefes.porId[jefe] then
		return Jefes.porId[jefe].tesoros.valor
	end
	return 0
end

function Mochila.esTesoro(clave)
	return type(clave) == "string" and string.sub(clave, 1, 7) == "tesoro-"
end

function Mochila.ocupado(mochila)
	local n = 0
	for _, c in mochila do
		n += c
	end
	return n
end

-- Monedas de vender n unidades de esa clave con el multiplicador de venta (redondeo al entero).
function Mochila.precio(clave, n, venta)
	return math.floor(Mochila.valor(clave) * n * venta + 0.5)
end

-- Vende todo: devuelve (monedas, items) y deja la mochila vacia.
function Mochila.vender(mochila, venta)
	local monedas, items = 0, 0
	for clave, n in mochila do
		monedas += Mochila.precio(clave, n, venta)
		items += n
	end
	table.clear(mochila)
	return monedas, items
end

-- Pierde floor(n/2) de cada clave (se queda con ceil(n/2): a favor del jugador). Devuelve lo perdido.
function Mochila.perderMitad(mochila)
	local perdidos = {}
	for clave, n in mochila do
		local p = n // 2
		if p > 0 then
			perdidos[clave] = p
			mochila[clave] = n - p
		end
	end
	return perdidos
end

return table.freeze(Mochila)
