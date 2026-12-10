--!nonstrict
-- Texto de numeros, tiempos y distancias para la interfaz (en ingles).
local Num = require("./Num")

local Formato = {}

local SUFIJOS = { [0] = "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
Formato.SUFIJOS = SUFIJOS

local function aNum(x)
	if Num.es(x) then
		return x
	end
	if type(x) == "number" and x == x and x >= 0 and x ~= math.huge then
		return Num.de(x)
	end
	return Num.CERO
end

-- 3 cifras significativas, sin ceros de sobra: 1.5, 12.3, 123.
local function tresCifras(v)
	return string.format("%.3g", v)
end

local function cientifica(m, e)
	local t = string.format("%.2f", m)
	if t == "10.00" then
		t = "1.00"
		e += 1
	end
	return t .. "e" .. string.format("%.0f", e)
end

function Formato.formatear(x, notacion)
	local d = aNum(x)
	if d:esCero() then
		return "0"
	end
	local m, e = d.m, d.e
	if e < 3 then
		local v = m * 10 ^ e
		if v < 0.01 then
			return "0"
		end
		local s = tresCifras(v)
		if tonumber(s) < 1000 then
			return s
		end
		m = 1
		e = 3
	end
	if notacion == "cientifica" and e >= 6 then
		return cientifica(m, e)
	end
	local idx = e // 3
	local s = tresCifras(m * 10 ^ (e - 3 * idx))
	if tonumber(s) >= 1000 then
		idx += 1
		s = "1"
	end
	if idx > 11 then
		return cientifica(m, e)
	end
	return s .. SUFIJOS[idx]
end

function Formato.formatearEntero(n)
	local v = n
	if Num.es(n) then
		v = n:aNumero()
	end
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
		return "0"
	end
	local t = string.format("%.0f", if v < 0 then math.ceil(v) else math.floor(v))
	local signo = ""
	if string.sub(t, 1, 1) == "-" then
		signo = "-"
		t = string.sub(t, 2)
	end
	local out = string.reverse((string.gsub(string.reverse(t), "(%d%d%d)", "%1,")))
	if string.sub(out, 1, 1) == "," then
		out = string.sub(out, 2)
	end
	return signo .. out
end

-- Clase de largo de un numero ya formateado: "" | "largo" | "xl". Los largos se achican, nunca se parten.
function Formato.claseNumero(texto)
	local n = if type(texto) == "string" then #texto else 0
	if n >= 16 then
		return "xl"
	end
	return if n >= 11 then "largo" else ""
end

function Formato.formatearTiempo(seg)
	if type(seg) ~= "number" or seg ~= seg or seg <= 0 or seg == math.huge then
		return "0s"
	end
	local t = math.floor(seg)
	if t < 60 then
		return t .. "s"
	elseif t < 3600 then
		return (t // 60) .. "m " .. (t % 60) .. "s"
	elseif t < 86400 then
		return (t // 3600) .. "h " .. ((t % 3600) // 60) .. "m"
	elseif t < 365 * 86400 then
		return (t // 86400) .. "d " .. ((t % 86400) // 3600) .. "h"
	end
	return "more than 1 year"
end

function Formato.formatearMetros(m, notacion)
	local d = aNum(m)
	if d:menor(1e6) then
		return Formato.formatearEntero(math.floor(d:aNumero())) .. " m"
	end
	return Formato.formatear(d, notacion) .. " m"
end

function Formato.formatearMult(x, notacion)
	return "x" .. Formato.formatear(x, notacion)
end

return table.freeze(Formato)
