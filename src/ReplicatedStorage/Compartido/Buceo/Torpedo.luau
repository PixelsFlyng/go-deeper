--!nonstrict
-- Torpedos del mini submarino (puro): cuando dispara cada submarino de un jugador y cuando llega cada torpedo.
-- No hay remoto: los dispara el servidor con el equipo del jugador. Tope S12: en cualquier ventana de T s, el dano
-- de un jugador es <= drones x danioTorpedo x (floor(T / cadenciaTorpedo) + 1).
local Torpedo = {}

Torpedo.VELOCIDAD = 45 -- studs/s
local MAX_SUBS = 4
local MAX_VUELO = 256 -- torpedos en el aire a la vez (de todos), por si algo se desboca

local function finito(x)
	return type(x) == "number" and x == x and x > -math.huge and x < math.huge
end

function Torpedo.nuevo()
	return { proximo = {}, vuelo = {} } -- proximo[userId][sub] = cuando puede volver a disparar
end

-- Dispara lo que toca ahora. `distancia` = studs del jugador al borde del jefe.
-- Devuelve { { sub = i, danio, impacto } } y los deja en el aire hasta `impacto`.
function Torpedo.disparos(t, userId, equipo, distancia, ahora)
	local salen = {}
	if type(equipo) ~= "table" or not finito(ahora) or not finito(distancia) or distancia < 0 then
		return salen
	end
	local subs = equipo.drones
	local danio, cadencia, alcance = equipo.danioTorpedo, equipo.cadenciaTorpedo, equipo.alcanceTorpedo
	if not finito(subs) or subs < 1 or not finito(danio) or danio <= 0 or not finito(cadencia) or cadencia <= 0
		or not finito(alcance) or distancia > alcance then
		return salen
	end
	local prox = t.proximo[userId]
	if prox == nil then
		prox = {}
		t.proximo[userId] = prox
	end
	local impacto = ahora + distancia / Torpedo.VELOCIDAD
	for i = 1, math.min(math.floor(subs), MAX_SUBS) do
		if (prox[i] == nil or ahora >= prox[i]) and #t.vuelo < MAX_VUELO then
			prox[i] = ahora + cadencia
			salen[#salen + 1] = { sub = i, danio = danio, impacto = impacto }
			t.vuelo[#t.vuelo + 1] = { userId = userId, sub = i, danio = danio, impacto = impacto }
		end
	end
	return salen
end

-- Los torpedos que ya llegaron (impacto <= ahora): salen del aire. Cada uno { userId, sub, danio, impacto }.
function Torpedo.vencidos(t, ahora)
	local llegan, quedan = {}, {}
	for _, v in t.vuelo do
		if v.impacto <= ahora then
			llegan[#llegan + 1] = v
		else
			quedan[#quedan + 1] = v
		end
	end
	t.vuelo = quedan
	return llegan
end

-- Saca los torpedos en el aire (termino la pelea: no le pegan a la proxima). La cadencia se conserva.
function Torpedo.limpiar(t)
	t.vuelo = {}
end

-- El jugador se fue: sin cadencia ni torpedos en el aire.
function Torpedo.olvidar(t, userId)
	t.proximo[userId] = nil
	local quedan = {}
	for _, v in t.vuelo do
		if v.userId ~= userId then
			quedan[#quedan + 1] = v
		end
	end
	t.vuelo = quedan
end

return table.freeze(Torpedo)
