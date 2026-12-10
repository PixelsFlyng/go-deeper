--!nonstrict
-- Numeros no negativos enormes: mantisa en [1, 10) y exponente entero (|e| <= 1e15).
-- Inmutables. Ninguna operacion devuelve NaN ni inf: lo que se pasa del tope queda en el tope.

local MAX_E = 1e15

local Num = {}
Num.__index = Num

local function esFinito(x)
	return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end

local function crear(m, e)
	return table.freeze(setmetatable({ m = m, e = e }, Num))
end

local CERO = crear(0, 0)
local UNO = crear(1, 0)
local TOPE = crear(9.99, MAX_E)
Num.CERO = CERO
Num.UNO = UNO
Num.TOPE = TOPE
Num.MAX_E = MAX_E

local function normalizar(m, e)
	if not esFinito(m) or not (m > 0) or not esFinito(e) then
		return CERO
	end
	if m < 1e-300 then
		m *= 1e300
		e -= 300
	elseif m >= 1e300 then
		m /= 1e300
		e += 300
	end
	local s = math.floor(math.log10(m))
	if s >= 0 then
		m /= 10 ^ s
	else
		m *= 10 ^ -s -- multiplicar es exacto donde dividir por 0.1 no lo es
	end
	e += s
	if m >= 10 then
		m /= 10
		e += 1
	elseif m < 1 then
		m *= 10
		e -= 1
	end
	if e > MAX_E then
		return TOPE
	end
	if e < -MAX_E then
		return CERO
	end
	return crear(m, e)
end

function Num.es(v)
	return type(v) == "table" and getmetatable(v) == Num
end

function Num.desdeTexto(s)
	if type(s) ~= "string" or #s > 40 then
		return nil
	end
	if s == "0" then
		return CERO
	end
	local i = string.find(s, "e", 1, true)
	if not i then
		return nil
	end
	local mant, exp = string.sub(s, 1, i - 1), string.sub(s, i + 1)
	local okM = string.match(mant, "^[1-9]$") ~= nil
	if not okM then
		local dec = string.match(mant, "^[1-9]%.(%d*[1-9])$") -- sin ceros de sobra al final
		okM = dec ~= nil and #dec <= 17
	end
	if not okM then
		return nil
	end
	local okE = exp == "0" or (string.match(exp, "^%-?[1-9]%d*$") ~= nil and #exp <= 17)
	if not okE then
		return nil
	end
	local e = tonumber(exp)
	local m = tonumber(mant)
	if not e or not m or math.abs(e) > MAX_E then
		return nil
	end
	return normalizar(m, e)
end

function Num.de(x)
	if getmetatable(x) == Num then
		return x
	end
	local t = type(x)
	if t == "number" then
		if not esFinito(x) or x < 0 then
			error("Numero no valido", 2)
		end
		return normalizar(x, 0)
	elseif t == "string" then
		local d = Num.desdeTexto(x)
		if d == nil then
			error("Texto no valido", 2)
		end
		return d
	end
	error("Valor no valido", 2)
end

function Num.desdeLog10(x)
	if not esFinito(x) then
		error("Logaritmo no valido", 2)
	end
	if x > MAX_E then
		return TOPE
	end
	if x < -MAX_E then
		return CERO
	end
	local e = math.floor(x)
	return normalizar(10 ^ (x - e), e)
end

function Num.max(a, b)
	local da, db = Num.de(a), Num.de(b)
	return if da:cmp(db) >= 0 then da else db
end

function Num.min(a, b)
	local da, db = Num.de(a), Num.de(b)
	return if da:cmp(db) <= 0 then da else db
end

function Num:esCero()
	return self.m == 0
end

function Num:cmp(x)
	local o = Num.de(x)
	if self.m == 0 then
		return if o.m == 0 then 0 else -1
	end
	if o.m == 0 then
		return 1
	end
	if self.e ~= o.e then
		return if self.e > o.e then 1 else -1
	end
	if self.m == o.m then
		return 0
	end
	return if self.m > o.m then 1 else -1
end

function Num:mayor(x)
	return self:cmp(x) > 0
end
function Num:mayorIg(x)
	return self:cmp(x) >= 0
end
function Num:menor(x)
	return self:cmp(x) < 0
end
function Num:menorIg(x)
	return self:cmp(x) <= 0
end
function Num:igual(x)
	return self:cmp(x) == 0
end

function Num:sumar(x)
	local o = Num.de(x)
	if o.m == 0 then
		return self
	end
	if self.m == 0 then
		return o
	end
	local g, c = self, o
	if o.e > self.e then
		g, c = o, self
	end
	local dif = g.e - c.e
	if dif > 17 then
		return g
	end
	return normalizar(g.m + c.m / 10 ^ dif, g.e)
end

function Num:restar(x)
	local o = Num.de(x)
	if o.m == 0 then
		return self
	end
	if self:cmp(o) <= 0 then
		return CERO
	end
	local dif = self.e - o.e
	if dif > 17 then
		return self
	end
	return normalizar(self.m - o.m / 10 ^ dif, self.e)
end

function Num:mult(x)
	local o = Num.de(x)
	if self.m == 0 or o.m == 0 then
		return CERO
	end
	return normalizar(self.m * o.m, self.e + o.e)
end

function Num:div(x)
	local o = Num.de(x)
	if o.m == 0 then
		error("Division por cero", 2)
	end
	if self.m == 0 then
		return CERO
	end
	return normalizar(self.m / o.m, self.e - o.e)
end

function Num:pot(n)
	if not esFinito(n) or n < 0 then
		error("Exponente no valido", 2)
	end
	if n == 0 then
		return UNO
	end
	if self.m == 0 then
		return CERO
	end
	local le = self.e * n
	if le > MAX_E + 1 then
		return TOPE
	end
	if le < -MAX_E - 1 then
		return CERO
	end
	if math.log10(self.m) * n < 300 then
		local ie = math.floor(le)
		return normalizar((self.m ^ n) * 10 ^ (le - ie), ie)
	end
	return Num.desdeLog10(le + math.log10(self.m) * n)
end

function Num:raiz()
	if self.m == 0 then
		return CERO
	end
	local impar = math.abs(self.e % 2) == 1
	return normalizar(math.sqrt(if impar then self.m * 10 else self.m), (if impar then self.e - 1 else self.e) / 2)
end

function Num:log10()
	if self.m == 0 then
		return -math.huge
	end
	return self.e + math.log10(self.m)
end

function Num:piso()
	if self.m == 0 or self.e >= 17 then
		return self
	end
	if self.e < 0 then
		return CERO
	end
	return normalizar(math.floor(self.m * 10 ^ self.e), 0)
end

function Num:aNumero()
	if self.m == 0 then
		return 0
	end
	if self.e >= 300 then
		return 1e300
	end
	return math.min(self.m * 10 ^ self.e, 1e300)
end

-- Texto canonico: la mantisa mas corta que vuelve al mismo numero, "e" y el exponente.
function Num:aTexto()
	if self.m == 0 then
		return "0"
	end
	local mant
	for digitos = 15, 17 do
		mant = string.format("%." .. digitos .. "g", self.m)
		if tonumber(mant) == self.m then
			break
		end
	end
	return mant .. "e" .. string.format("%.0f", self.e)
end

Num.__tostring = Num.aTexto

return table.freeze(Num)
