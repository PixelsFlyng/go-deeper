--!nonstrict
-- Marco de pruebas minimo. Uso:
--   local Marco = require("./Marco")
--   local t = Marco.nuevo("archivo")
--   t:prueba("descripcion", function() t:igual(a, b) end)
--   t:fin()   -- imprime solo las fallas y "RESUMEN <pasaron> <fallaron>"; con fallas, error
local Num = require("../src/ReplicatedStorage/Compartido/Num")

local Marco = {}
Marco.__index = Marco

function Marco.nuevo(archivo)
	return setmetatable({ archivo = archivo, pasaron = 0, fallaron = 0, fallas = {}, actual = "" }, Marco)
end

local function mostrar(v)
	if Num.es(v) then
		return "Num(" .. v:aTexto() .. ")"
	end
	if type(v) == "table" then
		local partes = {}
		for k, x in pairs(v) do
			partes[#partes + 1] = tostring(k) .. "=" .. mostrar(x)
		end
		table.sort(partes)
		return "{" .. table.concat(partes, ", ") .. "}"
	end
	return tostring(v)
end

local function iguales(a, b)
	if a == b then
		return true
	end
	if Num.es(a) and Num.es(b) then
		return a:cmp(b) == 0
	end
	if type(a) ~= "table" or type(b) ~= "table" or Num.es(a) or Num.es(b) then
		return false
	end
	for k, x in pairs(a) do
		if not iguales(x, b[k]) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil then
			return false
		end
	end
	return true
end

function Marco:falla_(msg)
	self.erroresPrueba += 1
	self.fallas[#self.fallas + 1] = string.format("[%s] %s: %s", self.archivo, self.actual, msg)
end

function Marco:prueba(desc, fn)
	self.actual = desc
	self.erroresPrueba = 0
	local ok, err = pcall(fn)
	if not ok then
		self:falla_("error: " .. tostring(err))
	end
	if self.erroresPrueba == 0 then
		self.pasaron += 1
	else
		self.fallaron += 1
	end
end

function Marco:igual(a, b, msg)
	if not iguales(a, b) then
		self:falla_((msg or "no son iguales") .. ": " .. mostrar(a) .. " ~= " .. mostrar(b))
	end
end

function Marco:verdadero(x, msg)
	if not x then
		self:falla_(msg or "se esperaba verdadero")
	end
end

function Marco:cerca(a, b, eps)
	if type(a) ~= "number" or type(b) ~= "number" or not (math.abs(a - b) <= eps) then
		self:falla_("no estan cerca: " .. tostring(a) .. " vs " .. tostring(b) .. " (eps " .. tostring(eps) .. ")")
	end
end

function Marco:falla(fn)
	if pcall(fn) then
		self:falla_("se esperaba un error")
	end
end

function Marco:fin()
	for _, f in ipairs(self.fallas) do
		print(f)
	end
	print(string.format("RESUMEN %d %d", self.pasaron, self.fallaron))
	if self.fallaron > 0 then
		error(self.archivo .. ": " .. self.fallaron .. " fallas", 0)
	end
end

return Marco
