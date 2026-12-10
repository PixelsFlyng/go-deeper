--!nonstrict
-- El mundo (puro): medidas, puestos del pueblo, anillos de jefe y distancias. Posiciones = { x, y, z } en studs.
-- 1 metro = 2 studs. Todo el mundo queda sobre Y = 0 (debajo de -500 Roblox borra lo que cae).
-- Los bordes de Terrain van en multiplos de 4 (voxels de 4 studs).
local Mapa = {}

Mapa.STUDS_POR_METRO = 2
Mapa.Y_SUPERFICIE = 1300
Mapa.POZO_MEDIO = 80 -- el pozo de buceo mide 160 x 160, centrado en x = 0, z = 0
Mapa.PARED = 16
Mapa.PUEBLO_MEDIO = 168
Mapa.MAR_MEDIO = 1024 -- el agua de la superficie llega hasta +-1024 studs
Mapa.LIMITE_MEDIO = 400 -- paredes invisibles: nadie sale de +-400 en x y z
Mapa.CUBIERTA = Mapa.Y_SUPERFICIE + 1
Mapa.RADIO_PUESTO = 16
Mapa.ANILLO_RADIO = 70
Mapa.ANILLO_ALTO = 30

local function puesto(x, z, nombre)
	return table.freeze({ pos = table.freeze({ x = x, y = Mapa.CUBIERTA, z = z }), nombre = nombre })
end

Mapa.PUESTOS = table.freeze({
	mercado = puesto(0, -120, "Market"),
	taller = puesto(120, 0, "Workshop"),
	forja = puesto(-120, 0, "Forge"),
	hangar = puesto(0, 120, "Hangar"),
	records = puesto(110, -110, "Records"),
})

Mapa.SPAWN = table.freeze({ x = -20, y = Mapa.Y_SUPERFICIE + 4, z = -110 })

Mapa.CARPETAS = table.freeze({
	raiz = "Mar", compuertas = "Compuertas", puestos = "Puestos", luces = "Luces",
	tesoros = "Tesoros", criaturas = "Criaturas", jefes = "Jefes", records = "Records",
})

function Mapa.metrosDeY(y)
	return math.max(0, (Mapa.Y_SUPERFICIE - y) / Mapa.STUDS_POR_METRO)
end

function Mapa.yDeMetros(m)
	return Mapa.Y_SUPERFICIE - m * Mapa.STUDS_POR_METRO
end

-- El ring del jefe de la zona que termina en `hastaM` metros: un cilindro sobre su compuerta.
function Mapa.anillo(hastaM)
	return {
		centro = { x = 0, y = Mapa.yDeMetros(hastaM) + 30, z = 0 },
		radio = Mapa.ANILLO_RADIO,
		alto = Mapa.ANILLO_ALTO,
	}
end

local function esPos(p)
	return type(p) == "table" and type(p.x) == "number" and type(p.y) == "number" and type(p.z) == "number"
end

-- Distancia horizontal <= radio y |dy| <= alto.
function Mapa.enAnillo(pos, anillo)
	if not esPos(pos) or type(anillo) ~= "table" or not esPos(anillo.centro) then
		return false
	end
	local c = anillo.centro
	local dx, dz = pos.x - c.x, pos.z - c.z
	return dx * dx + dz * dz <= anillo.radio * anillo.radio and math.abs(pos.y - c.y) <= anillo.alto
end

function Mapa.distancia(a, b)
	local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Cerca de un puesto = a RADIO_PUESTO studs o menos (distancia en 3D, como el ProximityPrompt).
function Mapa.cercaDePuesto(pos, idPuesto)
	local p = if type(idPuesto) == "string" then Mapa.PUESTOS[idPuesto] else nil
	if p == nil or not esPos(pos) then
		return false
	end
	return Mapa.distancia(pos, p.pos) <= Mapa.RADIO_PUESTO
end

return table.freeze(Mapa)
