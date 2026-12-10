--!nonstrict
-- Reglas de la red (puro): si un jugador puede tirarle a una criatura y cuanto tarda en atraparla.
-- `equipo` = Equipo.calcular(...); `criatura` = Criaturas.porId[tipo].
local Captura = {}

Captura.MARGEN = 3 -- studs de margen sobre alcanceRed (la posicion del jugador llega con atraso)
Captura.UMBRAL_OSCURO = 0.5 -- zonas con oscuridad >= esto piden linterna
Captura.DURACION_MIN = 0.2 -- s

local function finito(x)
	return type(x) == "number" and x == x and x > -math.huge and x < math.huge
end

-- (ok, motivo) con motivo "lejos" | "red" | "oscuro". Orden: alcance de la red, nivel de la red, linterna.
function Captura.puede(equipo, criatura, distancia, oscura)
	if type(equipo) ~= "table" or type(criatura) ~= "table" then
		return false, "red"
	end
	local alcance = equipo.alcanceRed
	if not finito(distancia) or distancia < 0 or not finito(alcance) or distancia > alcance + Captura.MARGEN then
		return false, "lejos"
	end
	if not finito(equipo.nivelRed) or not finito(criatura.nivelRed) or equipo.nivelRed < criatura.nivelRed then
		return false, "red"
	end
	if oscura and (not finito(equipo.alcanceLuz) or distancia > equipo.alcanceLuz) then
		return false, "oscuro"
	end
	return true, nil
end

-- Segundos de captura = dificultad x tiempoRed (con piso, para que un dato roto no la haga instantanea).
function Captura.duracion(equipo, criatura)
	local dificultad = if type(criatura) == "table" and finito(criatura.dificultad) then criatura.dificultad else 1
	local factor = if type(equipo) == "table" and finito(equipo.tiempoRed) then equipo.tiempoRed else 1
	return math.max(Captura.DURACION_MIN, dificultad * factor)
end

return table.freeze(Captura)
