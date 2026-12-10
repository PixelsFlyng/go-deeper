--!nonstrict
-- Que le falta al equipo y donde mejorarlo (C42), en ingles y con el puesto. Devuelve nil si alcanza.
-- estimarPelea tiene los supuestos de la pelea (Ritmo.JEFE): la usa tambien la simulacion.
local Mapa = require("../Mapa")
local Ritmo = require("./Ritmo")
local Oxigeno = require("./Oxigeno")
local Equipo = require("./Equipo")
local Zonas = require("./Datos/Zonas")
local Criaturas = require("./Datos/Criaturas")
local Jefes = require("./Datos/Jefes")
local Mejoras = require("./Datos/Mejoras")

local Consejo = {}

Consejo.TEXTOS = table.freeze({
	arpon = "The fight is too long: upgrade your harpoon in the Forge or your Mini Sub in the Hangar.",
	luz = "It's too dark down here: upgrade your lantern in the Workshop.",
	tanque = "You'd run out of air: upgrade your tank in the Workshop.",
	mochila = "Your pack is too small: upgrade it in the Workshop.",
	red = "Your net is too slow for these creatures: upgrade it in the Forge.",
})

local function mps(studs)
	return studs / Mapa.STUDS_POR_METRO * Ritmo.EFICIENCIA_NADO
end

-- Una pelea a solas con ese equipo: { dps, duracion (s), aire (lo que gasta bajar, pelear y subir),
-- viaje (lo que gastan bajar y subir), metros, porSeg (aire por segundo en la pelea, golpes incluidos),
-- margen (cuantas peleas entran en el aire que queda despues del viaje) }.
-- `golpes` = fraccion de los ataques que alcanzan al jugador (por defecto, la de quien esquiva bien).
-- Se le pega siempre (arpon y torpedos) y todo el aire sale del tanque: no hay de donde sacar mas en el ring.
function Consejo.estimarPelea(equipo, idJefe, golpes)
	local def = Jefes.porId[idJefe]
	local zona = def and Zonas.porId[def.zona]
	if zona == nil then
		return nil
	end
	local J = Ritmo.JEFE
	golpes = golpes or J.golpesRecibidos
	local ciclo, danio = 0, 0
	for _, a in def.ataques do
		ciclo += (a.aviso + a.duracion + a.pausa) / #def.ataques
		danio += a.danio / #def.ataques
	end
	local dps = equipo.danio / equipo.cadencia * J.punteria + equipo.drones * equipo.danioDron
	local duracion = if dps > 0 then Jefes.vidaMax(def, 1) / dps else math.huge
	local m = zona.hasta
	local porSeg = Oxigeno.consumo(m) + golpes / ciclo * danio * equipo.oxigenoMax
	local viaje = Oxigeno.viaje(m, mps(equipo.velocidad)) + Oxigeno.viaje(m, mps(equipo.velocidadSubida))
	local gasto = duracion * porSeg
	return {
		dps = dps, duracion = duracion, aire = viaje + gasto, viaje = viaje, metros = m, porSeg = porSeg,
		margen = if gasto > 0 then (equipo.oxigenoMax - viaje) / gasto else 0,
	}
end

-- Si con su arpon y sus submarinos no le gana a tiempo, o el aire del tanque no le alcanza para bajar,
-- pelear y subir. `malo` = cuenta con los golpes de quien esquiva mal.
function Consejo.jefe(estado, pases, idJefe, malo)
	if type(estado) ~= "table" or Jefes.porId[idJefe] == nil or estado.jefes[idJefe] then
		return nil
	end
	local eq = Equipo.calcular(estado.mejoras, pases, estado.boosts)
	local est = Consejo.estimarPelea(eq, idJefe, if malo then Ritmo.JEFE.golpesMalo else nil)
	if est.duracion > Ritmo.JEFE.duracionMax then
		return Consejo.TEXTOS.arpon
	end
	if est.margen < Ritmo.JEFE.margenAire then
		return Consejo.TEXTOS.tanque
	end
	return nil
end

function Consejo.criatura(equipo, idCriatura)
	local c = if type(idCriatura) == "string" then Criaturas.porId[idCriatura] else nil
	if c == nil or type(equipo) ~= "table" or equipo.nivelRed >= c.nivelRed then
		return nil
	end
	return Consejo.TEXTOS.red
end

function Consejo.oscuridad(equipo, indiceZona)
	local z = if type(indiceZona) == "number" then Zonas.LISTA[indiceZona] else nil
	if z == nil or type(equipo) ~= "table" or equipo.alcanceLuz >= z.luzMinima then
		return nil
	end
	return Consejo.TEXTOS.luz
end

-- Al quedarse sin aire bajo el agua: mejorar el tanque, si todavia se puede.
function Consejo.sinAire(estado, pases, metros)
	if type(estado) ~= "table" or type(metros) ~= "number" or not (metros > Ritmo.OXIGENO.superficie) then
		return nil
	end
	local nivel = estado.mejoras.tanque or 0
	if nivel >= Mejoras.porId.tanque.max then
		return nil
	end
	return Consejo.TEXTOS.tanque
end

return table.freeze(Consejo)
