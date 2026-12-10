--!nonstrict
-- El aire (puro): se gasta mas rapido cuanto mas hondo y se recarga en la superficie (C29).
-- El servidor manda; el cliente usa lo mismo para interpolar la barra entre parches.
local Ritmo = require("./Ritmo")

local Oxigeno = {}

local O = Ritmo.OXIGENO
Oxigeno.BAJO = O.bajo

local function finito(x)
	return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end

-- Aire por segundo a esa profundidad (1 en la superficie).
function Oxigeno.consumo(metros)
	if not finito(metros) or metros <= 0 then
		return 1
	end
	return 1 + O.porMetro * metros
end

-- Nuevo valor del aire despues de dt segundos a `metros`. Nunca baja de 0 ni pasa de max.
function Oxigeno.paso(actual, metros, dt, max)
	if not finito(max) or max <= 0 then
		return 0
	end
	actual = if finito(actual) then math.clamp(actual, 0, max) else 0
	if not finito(dt) or dt <= 0 then
		return actual
	end
	if finito(metros) and metros <= O.superficie then
		return math.min(max, actual + max / O.recargaSeg * dt)
	end
	return math.max(0, actual - Oxigeno.consumo(metros) * dt)
end

function Oxigeno.fraccion(actual, max)
	if not finito(actual) or not finito(max) or max <= 0 then
		return 0
	end
	return math.clamp(actual / max, 0, 1)
end

-- Aire que se gasta yendo de la superficie a `metros` (o volviendo) a `mps` metros por segundo.
function Oxigeno.viaje(metros, mps)
	if not finito(metros) or metros <= 0 then
		return 0
	end
	if not finito(mps) or mps <= 0 then
		return math.huge
	end
	return metros / mps * (1 + O.porMetro * metros / 2)
end

return table.freeze(Oxigeno)
