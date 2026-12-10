--!nonstrict
-- Una estrategia razonable de jugador para la simulacion (no va al juego): compra lo que le falta
-- segun Consejo y, mientras ahorra, lo barato; baja a la zona mas honda que tiene abierta y pelea
-- con el jefe cuando Consejo dice que le alcanza el equipo.
local Mapa = require("../src/ReplicatedStorage/Compartido/Mapa")
local Ritmo = require("../src/ReplicatedStorage/Compartido/Buceo/Ritmo")
local Oxigeno = require("../src/ReplicatedStorage/Compartido/Buceo/Oxigeno")
local Consejo = require("../src/ReplicatedStorage/Compartido/Buceo/Consejo")
local Partida = require("../src/ReplicatedStorage/Compartido/Buceo/Partida")
local Zonas = require("../src/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Criaturas = require("../src/ReplicatedStorage/Compartido/Buceo/Datos/Criaturas")

local Estrategia = {}

-- Ahorrando para algo, igual compra lo que cueste hasta esta fraccion de eso.
local BARATO = 0.3

-- Indice de la zona del primer jefe que no vencio (nil si vencio todos).
function Estrategia.proximoJefe(estado)
	for i, z in Zonas.LISTA do
		if not estado.jefes[z.jefe] then
			return i
		end
	end
	return nil
end

-- La zona mas honda abierta: la del proximo jefe, o la ultima.
function Estrategia.zonaAbierta(estado)
	return Estrategia.proximoJefe(estado) or #Zonas.LISTA
end

-- Lo que le falta segun Consejo: la luz de su zona, la red para lo comun de su zona y el equipo del jefe.
function Estrategia.objetivo(p)
	local e, eq = p:estado(), p:equipo()
	local iz = Estrategia.zonaAbierta(e)
	if Consejo.oscuridad(eq, iz) then
		return "linterna"
	end
	for _, id in Zonas.LISTA[iz].criaturas do
		if Criaturas.porId[id].rareza == 1 and Consejo.criatura(eq, id) then
			return "red"
		end
	end
	local ij = Estrategia.proximoJefe(e)
	local texto = ij and Consejo.jefe(e, p:pases(), Zonas.LISTA[ij].jefe)
	if texto == Consejo.TEXTOS.arpon then
		-- el dron tambien le pega: elige lo mas barato de los dos
		local ca, cd = p:costoMejora("arpon"), p:costoMejora("dron")
		if ca and (cd == nil or ca <= cd) then
			return "arpon"
		end
		return if cd then "dron" else nil
	elseif texto == Consejo.TEXTOS.tanque then
		return if p:costoMejora("tanque") then "tanque" else "aletas"
	end
	return nil
end

-- Que comprar ahora (o nil): el objetivo si le alcanza; si no, lo mas barato si es barato.
function Estrategia.elegir(p)
	local e = p:estado()
	local obj = Estrategia.objetivo(p)
	local costoObj = obj and p:costoMejora(obj)
	if costoObj and e.monedas >= costoObj then
		return obj
	end
	local prox = Partida.proximaMejora(e, p:pases())
	if prox and prox.falta == 0 and (costoObj == nil or prox.costo <= costoObj * BARATO) then
		return prox.id
	end
	return nil
end

local function mps(studs)
	return studs / Mapa.STUDS_POR_METRO * Ritmo.EFICIENCIA_NADO
end

-- La proxima bajada: { metros, zona, jefe? }. Pelea si Consejo no tiene nada que decir.
function Estrategia.plan(p)
	local e, eq = p:estado(), p:equipo()
	local ij = Estrategia.proximoJefe(e)
	if ij and Consejo.jefe(e, p:pases(), Zonas.LISTA[ij].jefe) == nil and Consejo.oscuridad(eq, ij) == nil then
		return { metros = Zonas.LISTA[ij].hasta, zona = ij, jefe = Zonas.LISTA[ij].jefe }
	end
	-- Lo mas hondo donde ida y vuelta gastan como mucho S.aireBajada del aire.
	local S = Ritmo.SIM
	local limite = 0
	local iz = Estrategia.zonaAbierta(e)
	local fondo = Zonas.LISTA[iz].hasta
	for m = 5, fondo, 5 do
		local costo = Oxigeno.viaje(m, mps(eq.velocidad)) + Oxigeno.viaje(m, mps(eq.velocidadSubida))
		if costo > eq.oxigenoMax * S.aireBajada then
			break
		end
		limite = m
	end
	local z = Zonas.LISTA[iz]
	local meta = z.desde + (z.hasta - z.desde) * S.fraccionZona
	local metros = math.max(5, math.min(limite, meta))
	return { metros = metros, zona = Zonas.deMetros(metros) }
end

return table.freeze(Estrategia)
