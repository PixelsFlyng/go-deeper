--!nonstrict
-- Los numeros del buzo segun sus mejoras, pases y boosts (puro; lo usan servidor y cliente).
-- Tolera datos raros: niveles que no son enteros o que pasan del maximo se recortan.
local Tienda = require("../Tienda")
local Ritmo = require("./Ritmo")
local Mejoras = require("./Datos/Mejoras")

local Equipo = {}

local function nivelDe(mejoras, id)
	local m = Mejoras.porId[id]
	local n = if type(mejoras) == "table" then mejoras[id] else nil
	if m == nil or type(n) ~= "number" or n ~= n or n < 1 then
		return 0
	end
	return math.min(math.floor(n), m.max)
end

local efecto = Mejoras.efecto

-- Escalon visual: 0 sin mejora; despues 1 + (nivel - 1) // cada, hasta la cantidad de colores.
function Equipo.tier(id, nivel)
	local m = Mejoras.porId[id]
	if m == nil or nivel < 1 then
		return 0
	end
	return math.min(1 + (nivel - 1) // m.visual.cada, #m.visual.colores)
end

-- mejoras = { [id] = nivel }, pases = { [clave] = bool }, boosts = { oxigeno = s, suerte = s }.
function Equipo.calcular(mejoras, pases, boosts)
	pases = if type(pases) == "table" then pases else {}
	boosts = if type(boosts) == "table" then boosts else {}
	local function activo(k)
		local s = boosts[k]
		return type(s) == "number" and s > 0
	end

	local n = {}
	for _, m in Mejoras.LISTA do
		n[m.id] = nivelDe(mejoras, m.id)
	end

	local oxigeno = efecto("tanque", n.tanque)
	if activo("oxigeno") then
		oxigeno *= Tienda.EFECTOS.boostOxigeno
	end
	local velocidad = math.max(Ritmo.VELOCIDAD_MIN, efecto("aletas", n.aletas))
	local capacidad = math.floor(efecto("mochila", n.mochila))
	if pases.mochila2 == true then
		capacidad *= Tienda.EFECTOS.mochila2
	end

	local drones = (if n.dron >= 1 then 1 else 0) + (if pases.dronExtra == true then Tienda.EFECTOS.dronExtra else 0)
	local nivelDron = math.max(1, n.dron) -- los submarinos del pase usan el nivel del Hangar (minimo 1)

	local danioTorpedo = if drones > 0 then efecto("dron", nivelDron - 1) else 0
	local cadenciaTorpedo = math.max(Ritmo.TORPEDO.cadenciaMin, Ritmo.TORPEDO.cadencia - Ritmo.TORPEDO.porNivel * (nivelDron - 1))

	local tiers = {}
	for id, nivel in n do
		tiers[id] = Equipo.tier(id, nivel)
	end

	return table.freeze({
		oxigenoMax = oxigeno,
		velocidad = velocidad,
		velocidadSubida = velocidad,
		velocidadTierra = velocidad * Ritmo.TIERRA,
		capacidad = capacidad,
		radioRecoger = Ritmo.RADIO_RECOGER,
		alcanceLuz = efecto("linterna", n.linterna),
		danio = efecto("arpon", n.arpon),
		cadencia = Ritmo.ARPON.cadencia,
		alcanceArpon = Ritmo.ARPON.alcance + Ritmo.ARPON.alcancePorNivel * n.arpon,
		nivelRed = Ritmo.RED.nivelBase + n.red // Ritmo.RED.nivelCada,
		tiempoRed = 1 / (1 + efecto("red", n.red)),
		alcanceRed = Ritmo.RED.alcance + Ritmo.RED.alcancePorNivel * n.red,
		drones = drones,
		danioTorpedo = danioTorpedo,
		cadenciaTorpedo = cadenciaTorpedo,
		alcanceTorpedo = Ritmo.TORPEDO.alcance,
		danioDron = danioTorpedo / cadenciaTorpedo, -- por segundo de cada submarino
		radioDron = if drones > 0 then Ritmo.DRON.radio + Ritmo.DRON.radioPorNivel * (nivelDron - 1) else 0,
		venta = if pases.venta2 == true then Tienda.EFECTOS.venta2 else 1,
		autoventa = pases.autoventa == true,
		suerteTesoros = if activo("suerte") then Tienda.EFECTOS.boostSuerte else 1,
		tiers = table.freeze(tiers),
	})
end

return table.freeze(Equipo)
