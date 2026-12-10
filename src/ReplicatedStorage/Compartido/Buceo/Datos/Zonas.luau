--!nonstrict
-- Las zonas del mar (datos). Agregar una zona es agregar un bloque a LISTA: el codigo no cambia (C38).
-- desde/hasta en metros, contiguas; colores 0..255; niebla en studs; luzMinima = alcance de linterna
-- (studs) que hace falta para ver las criaturas (Consejo.oscuridad).
local Zonas = {}

local function zona(z)
	z.ambiente = table.freeze(z.ambiente)
	z.agua = table.freeze(z.agua)
	z.nieblaColor = table.freeze(z.nieblaColor)
	z.luces.color = table.freeze(table.clone(z.luces.color))
	z.luces = table.freeze(z.luces)
	z.criaturas = table.freeze(z.criaturas)
	return table.freeze(z)
end

local LUZ = { 255, 224, 138 }

local LISTA = {
	zona({
		id = "shallows", nombre = "Shallows", desde = 0, hasta = 100, matiz = 180, oscuridad = 0,
		ambiente = { 120, 150, 160 }, agua = { 47, 184, 196 }, transparencia = 0.6,
		niebla = 400, nieblaColor = { 14, 90, 102 }, luzMinima = 0,
		luces = { cantidad = 90, valor = 3, reaparece = 20, color = LUZ },
		criaturas = { "glimmerfish", "bubblejelly", "lanternray" }, cantidadCriaturas = 12,
		jefe = "cangrejo",
	}),
	zona({
		id = "twilight", nombre = "Twilight", desde = 100, hasta = 300, matiz = 217, oscuridad = 0.55,
		ambiente = { 40, 55, 90 }, agua = { 42, 95, 168 }, transparencia = 0.75,
		niebla = 150, nieblaColor = { 10, 31, 74 }, luzMinima = 26,
		luces = { cantidad = 150, valor = 15, reaparece = 20, color = LUZ },
		criaturas = { "dusksquid", "echoeel", "prismjelly", "moonscale" }, cantidadCriaturas = 16,
		jefe = "anguila",
	}),
	zona({
		id = "midnight", nombre = "Midnight", desde = 300, hasta = 600, matiz = 254, oscuridad = 0.92,
		ambiente = { 8, 8, 14 }, agua = { 58, 42, 122 }, transparencia = 0.8,
		niebla = 45, nieblaColor = { 5, 3, 15 }, luzMinima = 38,
		luces = { cantidad = 200, valor = 100, reaparece = 20, color = LUZ },
		criaturas = { "gloomangler", "voideel", "starmaw", "abyssseraph" }, cantidadCriaturas = 20,
		jefe = "pulpo",
	}),
}

-- Arma el modulo a partir de una lista (lo usa el test de C38 con una zona de mas).
function Zonas.armar(lista)
	local porId = {}
	for i, z in lista do
		assert(porId[z.id] == nil, "zona repetida: " .. tostring(z.id))
		assert(z.hasta > z.desde and (i == 1 or z.desde == lista[i - 1].hasta), "zonas no contiguas")
		porId[z.id] = z
	end
	local M = { LISTA = table.freeze(lista), porId = table.freeze(porId), armar = Zonas.armar }
	-- Indice de la zona de esa profundidad (recorta a 1..#LISTA).
	function M.deMetros(m)
		if type(m) ~= "number" or m ~= m then
			return 1
		end
		for i, z in lista do
			if m < z.hasta then
				return i
			end
		end
		return #lista
	end
	return table.freeze(M)
end

return Zonas.armar(LISTA)
