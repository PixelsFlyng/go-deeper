--!nonstrict
-- Trayectoria de una criatura alrededor de su ancla (puro). La usan el servidor (validar la red)
-- y el cliente (animar el modelo): la formula es contrato. t = GetServerTimeNow() - T0.
local Trayecto = {}

local function parametros(semilla, velocidad)
	local r = 6 + (semilla % 7)
	return r, velocidad / r, (semilla % 360) * math.pi / 180
end

function Trayecto.posicion(ancla, semilla, velocidad, t)
	local r, w, f = parametros(semilla, velocidad)
	local a = w * t + f
	return {
		x = ancla.x + r * math.cos(a),
		y = ancla.y + 2 * math.sin(0.5 * w * t + f),
		z = ancla.z + 0.8 * r * math.sin(a),
	}
end

-- Derivada de `posicion` respecto de t (para orientar el modelo). Con velocidad 0 devuelve {0, 0, 1}.
function Trayecto.direccion(_ancla, semilla, velocidad, t)
	local r, w, f = parametros(semilla, velocidad)
	local a = w * t + f
	local d = {
		x = -r * w * math.sin(a),
		y = w * math.cos(0.5 * w * t + f),
		z = 0.8 * r * w * math.cos(a),
	}
	if d.x * d.x + d.y * d.y + d.z * d.z < 1e-12 then
		return { x = 0, y = 0, z = 1 }
	end
	return d
end

return table.freeze(Trayecto)
