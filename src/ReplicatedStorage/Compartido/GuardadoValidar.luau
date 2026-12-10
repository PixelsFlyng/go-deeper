--!nonstrict
-- Validacion campo por campo de una partida en forma plana (lo que viene del DataStore o de la red).
-- Falla cerrada: tipo malo, rango malo, claves de mas o de menos, listas con huecos o largas,
-- NaN o inf => rechaza. Nunca "limpia". Los ids se validan por forma, no por existencia en los datos.
local E = require("./Estado")

local GuardadoValidar = {}

local CONTADOR = 1e15
local FALLA = table.freeze({ "falla" })

local function falla()
	error(FALLA, 0)
end

local function finito(v)
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function esTextoId(v, largoMax)
	if type(v) ~= "string" or #v < 1 or #v > largoMax then
		return false
	end
	return string.match(v, "^[A-Za-z0-9_%-]+$") ~= nil
end

local function esId(v)
	return esTextoId(v, 40)
end

local function esLista(t)
	if type(t) ~= "table" then
		return false, 0
	end
	local n = 0
	for k in pairs(t) do
		if type(k) ~= "number" or k < 1 or k % 1 ~= 0 then
			return false, 0
		end
		n += 1
	end
	for i = 1, n do
		if t[i] == nil then
			return false, 0
		end
	end
	return true, n
end

-- Cada validador recibe (valor, vivo) y devuelve una copia limpia o lanza FALLA.
local function num(min, max)
	return function(v)
		if finito(v) and v >= min and v <= max then
			return v
		end
		return falla()
	end
end

local function ent(min, max)
	return function(v)
		if finito(v) and v % 1 == 0 and v >= min and v <= max then
			return v
		end
		return falla()
	end
end

local function bool(v)
	if type(v) == "boolean" then
		return v
	end
	return falla()
end

local function uno(lista)
	return function(v)
		if table.find(lista, v) then
			return v
		end
		return falla()
	end
end

local function arr(min, max, f)
	return function(v, vivo)
		local ok, n = esLista(v)
		if not ok or n < min or n > max then
			falla()
		end
		local r = table.create(n)
		for i = 1, n do
			r[i] = f(v[i], vivo)
		end
		return r
	end
end

-- Objeto con claves fijas de texto; las de `opcionales` pueden faltar.
local function obj(campos, opcionales)
	return function(v, vivo)
		if type(v) ~= "table" then
			falla()
		end
		for k in pairs(v) do
			if type(k) ~= "string" or campos[k] == nil then
				falla()
			end
		end
		local r = {}
		for k, f in pairs(campos) do
			local x = v[k]
			if x == nil then
				if not (opcionales and opcionales[k]) then
					falla()
				end
			else
				r[k] = f(x, vivo)
			end
		end
		return r
	end
end

local function mapa(f, maxClaves)
	return function(v, vivo)
		if type(v) ~= "table" then
			falla()
		end
		local r, n = {}, 0
		for k, x in pairs(v) do
			n += 1
			if n > maxClaves or not esId(k) then
				falla()
			end
			r[k] = f(x, vivo)
		end
		return r
	end
end

local RECIBO = function(v)
	if esTextoId(v, 80) then
		return v
	end
	return falla()
end

local function ajuste(tipo)
	if tipo == "bool" then
		return bool
	end
	return ent(tipo[1], tipo[2])
end

local function ajustes()
	local campos = {}
	for nombre, tipo in pairs(E.AJUSTES) do
		campos[nombre] = ajuste(tipo)
	end
	return obj(campos)
end

local ESTADO = obj({
	version = uno({ E.VERSION_GUARDADO }),
	creadoEn = num(0, 1e10),
	guardadoEn = num(0, 1e10),
	azar = ent(1, 4294967295),
	monedas = ent(0, E.TOPE_MONEDAS),
	mochila = mapa(ent(1, 1e6), E.MAX_CLAVES_MOCHILA),
	mejoras = mapa(ent(1, 1000), 32),
	jefes = mapa(uno({ true }), 64),
	record = ent(0, 1e6),
	boosts = obj({ oxigeno = num(0, E.TOPE_BOOST_GUARDADO), suerte = num(0, E.TOPE_BOOST_GUARDADO) }),
	guia = obj({ hecha = bool }),
	ajustes = ajustes(),
	stats = obj({
		bajadas = ent(0, CONTADOR), luces = ent(0, CONTADOR), capturas = ent(0, CONTADOR),
		tesoros = ent(0, CONTADOR), vendido = ent(0, CONTADOR), sinAire = ent(0, CONTADOR),
	}),
	tienda = obj({ recibos = arr(0, E.MAX_RECIBOS, RECIBO) }),
})

-- plano: tabla con la forma de Estado. `vivo` se acepta y se ignora (no hay nada que solo viaje por la red).
-- Devuelve (true, estado) o (false, motivo); cualquier error interno tambien cierra en "invalid data".
function GuardadoValidar.validar(plano, vivo)
	local ok, r = pcall(ESTADO, plano)
	if ok then
		return true, r
	end
	return false, "invalid data"
end

return table.freeze(GuardadoValidar)
