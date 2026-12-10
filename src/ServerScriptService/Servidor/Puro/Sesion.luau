--!nonstrict
-- Bloqueo de sesion (puro): que un solo servidor a la vez use la partida de un jugador.
-- registro = { formato, estado, sesion = { job, t } | nil }; t en segundos UTC.
local Sesion = {}

local function sesionDe(registro)
	if type(registro) ~= "table" or type(registro.sesion) ~= "table" then
		return nil
	end
	local s = registro.sesion
	if type(s.job) ~= "string" or type(s.t) ~= "number" or s.t ~= s.t then
		return nil
	end
	return s
end

-- "tomar" (libre o ya nuestra), "esperar" (de otro servidor y fresca) o "robar" (de otro y vencida).
function Sesion.alCargar(registro, job, ahora, ttl)
	local s = sesionDe(registro)
	if s == nil or s.job == job then
		return "tomar"
	end
	local edad = ahora - s.t
	-- Una marca del futuro lejano (reloj roto) cuenta como vencida para no trabar la partida para siempre.
	if edad >= ttl or edad < -ttl then
		return "robar"
	end
	return "esperar"
end

-- Solo se escribe si la sesion sigue siendo nuestra.
function Sesion.alGuardar(registro, job)
	local s = sesionDe(registro)
	return s ~= nil and s.job == job
end

return table.freeze(Sesion)
