--!nonstrict
-- La guía de la primera bajada: dado el estado, dice qué paso toca (puro; la parte que se ve es K/Guia).
local Guia = {}

local PASOS = table.freeze({
	table.freeze({ paso = 1, texto = "Grab that light.", objetivo = "luz" }),
	table.freeze({ paso = 2, texto = "Swim up before your air runs out.", objetivo = "superficie" }),
	table.freeze({ paso = 3, texto = "Sell at the Market.", objetivo = "mercado" }),
	table.freeze({ paso = 4, texto = "Buy a tank in the Workshop.", objetivo = "taller" }),
})
Guia.PASOS = PASOS

local function numero(t, clave)
	local v = if type(t) == "table" then t[clave] else nil
	return if type(v) == "number" and v == v then v else 0
end

-- Devuelve { paso, texto, objetivo } o nil (guía hecha, salteada o todo cumplido). `vivo` se acepta por si
-- más adelante un paso depende de dónde está el jugador.
function Guia.paso(estado, vivo)
	if type(estado) ~= "table" or (type(estado.guia) == "table" and estado.guia.hecha == true) then
		return nil
	end
	local stats = estado.stats
	if numero(stats, "luces") < 1 then
		return PASOS[1]
	elseif numero(stats, "bajadas") < 1 then
		return PASOS[2]
	elseif numero(stats, "vendido") <= 0 then
		return PASOS[3]
	elseif type(estado.mejoras) ~= "table" or next(estado.mejoras) == nil then
		return PASOS[4]
	end
	return nil
end

return table.freeze(Guia)
