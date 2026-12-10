--!nonstrict
-- Guardado: pasar una partida a forma plana (para DataStore y red) y volver, validando todo.
local Num = require("./Num")
local V = require("./GuardadoValidar")

local Guardado = {}

-- Las claves de primer nivel del estado, en orden.
Guardado.CLAVES = table.freeze({
	"version", "creadoEn", "guardadoEn", "azar", "monedas", "mochila", "mejoras", "jefes", "record",
	"boosts", "guia", "ajustes", "stats", "tienda",
})

local MAX_PROFUNDIDAD = 6
local MAX_CLAVES = 200

-- Copia profunda del estado (no comparte tablas con el original).
local function copia(v)
	if type(v) == "table" then
		local r = {}
		for k, x in pairs(v) do
			r[k] = copia(x)
		end
		return r
	end
	return v
end

-- `vivo` se acepta por compatibilidad y se ignora: no hay estado que solo viaje por la red.
function Guardado.serializarClave(estado, clave, vivo)
	return copia(estado[clave])
end

function Guardado.serializar(estado, vivo)
	local r = {}
	for _, clave in ipairs(Guardado.CLAVES) do
		if estado[clave] ~= nil then
			r[clave] = copia(estado[clave])
		end
	end
	return r
end

-- Devuelve (true, estado) o (false, motivo). Rechaza todo lo que no valida: no corrige nada.
function Guardado.deserializar(datos, vivo)
	if type(datos) ~= "table" then
		return false, "invalid data"
	end
	return V.validar(datos, vivo)
end

-- Sucesos y datos genericos: Num <-> { ["$n"] = "<texto>" }. Devuelven nil si no se puede
-- (funcion, NaN, inf, claves que no son texto o entero, mas de 6 niveles o de 200 claves).
local function aP(v, prof)
	local t = type(v)
	if t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			return nil, true
		end
		return v
	elseif t == "string" or t == "boolean" then
		return v
	elseif t == "table" then
		if prof >= MAX_PROFUNDIDAD then
			return nil, true
		end
		if Num.es(v) then
			return { ["$n"] = v:aTexto() }
		end
		local r, n = {}, 0
		for k, x in pairs(v) do
			n += 1
			if n > MAX_CLAVES or (type(k) ~= "string" and type(k) ~= "number") or k == "$n" then
				return nil, true
			end
			local y, mal = aP(x, prof + 1)
			if mal then
				return nil, true
			end
			r[k] = y
		end
		return r
	end
	return nil, v ~= nil
end

local function deP(v, prof)
	local t = type(v)
	if t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			return nil, true
		end
		return v
	elseif t == "string" or t == "boolean" then
		return v
	elseif t == "table" then
		if prof >= MAX_PROFUNDIDAD then
			return nil, true
		end
		local texto = v["$n"]
		if texto ~= nil then
			local n = if type(texto) == "string" then Num.desdeTexto(texto) else nil
			local claves = 0
			for _ in pairs(v) do
				claves += 1
			end
			if n == nil or claves ~= 1 then
				return nil, true
			end
			return n
		end
		local r, n = {}, 0
		for k, x in pairs(v) do
			n += 1
			if n > MAX_CLAVES or (type(k) ~= "string" and type(k) ~= "number") then
				return nil, true
			end
			local y, mal = deP(x, prof + 1)
			if mal then
				return nil, true
			end
			r[k] = y
		end
		return r
	end
	return nil, v ~= nil
end

function Guardado.aPlano(v)
	local r, mal = aP(v, 0)
	if mal then
		return nil
	end
	return r
end

function Guardado.dePlano(v)
	local r, mal = deP(v, 0)
	if mal then
		return nil
	end
	return r
end

return table.freeze(Guardado)
