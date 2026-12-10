--!nonstrict
local Marco = require("./Marco")
local Num = require("../src/ReplicatedStorage/Compartido/Num")
local t = Marco.nuevo("base_num")

local function limpio(n)
	t:verdadero(Num.es(n), "no es Num")
	t:verdadero(n.m == 0 or (n.m >= 1 and n.m < 10), "mantisa fuera de rango: " .. tostring(n.m))
	t:verdadero(n.m == n.m and n.e == n.e and math.abs(n.e) <= 1e15 and n.m ~= math.huge, "NaN o inf")
	t:verdadero(#n:aTexto() <= 40, "texto largo")
end

t:prueba("de y aTexto", function()
	t:igual(Num.de(0):aTexto(), "0")
	t:igual(Num.de(1):aTexto(), "1e0")
	t:igual(Num.de(1500):aTexto(), "1.5e3")
	t:igual(Num.de(0.25):aTexto(), "2.5e-1")
	t:igual(tostring(Num.de(1500)), "1.5e3")
	t:falla(function() Num.de(-1) end)
	t:falla(function() Num.de(0 / 0) end)
	t:falla(function() Num.de(math.huge) end)
	t:falla(function() Num.de("basura") end)
	t:falla(function() Num.de({}) end)
end)

t:prueba("texto canonico ida y vuelta", function()
	for _, s in { "0", "1e0", "9.99e15", "1.2345678901234567e-300", "5e999999999999999", "1e-1" } do
		local n = Num.desdeTexto(s)
		t:verdadero(n ~= nil, s)
		if n then
			t:igual(n:aTexto(), s)
		end
	end
	for _, s in { "", "00", "1", "1.0e5", "10e5", "1e05", "1e+5", "-1e5", "1.e5", "e5", "1e-0", "NaN", "inf", "1e1000000000000001", "1.12345678901234567890e5", "1e" } do
		t:igual(Num.desdeTexto(s), nil, "debia rechazar '" .. s .. "'")
	end
	t:igual(Num.desdeTexto(5), nil)
	t:igual(Num.desdeTexto(string.rep("1", 41)), nil)
end)

t:prueba("inmutable", function()
	local n = Num.de(5)
	t:falla(function() n.m = 2 end)
	t:verdadero(table.isfrozen(n))
end)

t:prueba("comparar", function()
	t:verdadero(Num.de(5):menor(6))
	t:verdadero(Num.de(5):igual(5))
	t:verdadero(Num.de("1e500"):mayor("9e499"))
	t:verdadero(Num.CERO:menor(Num.UNO))
	t:verdadero(Num.de(0):igual(Num.CERO))
	t:igual(Num.max(3, 9):aNumero(), 9)
	t:igual(Num.min(3, 9):aNumero(), 3)
end)

t:prueba("aritmetica", function()
	t:igual(Num.de(2):sumar(3):aNumero(), 5)
	t:igual(Num.de(2):sumar(Num.CERO):aNumero(), 2)
	t:igual(Num.CERO:sumar(7):aNumero(), 7)
	t:igual(Num.de(10):restar(4):aNumero(), 6)
	t:igual(Num.de(4):restar(10), Num.CERO)
	t:igual(Num.de(4):restar(4), Num.CERO)
	t:cerca(Num.de(6):mult(7):aNumero(), 42, 1e-9)
	t:cerca(Num.de(42):div(7):aNumero(), 6, 1e-9)
	t:falla(function() Num.de(1):div(0) end)
	t:cerca(Num.de(2):pot(10):aNumero(), 1024, 1e-6)
	t:igual(Num.de(7):pot(0), Num.UNO)
	t:cerca(Num.de(16):raiz():aNumero(), 4, 1e-9)
	t:cerca(Num.de(1000):raiz():aNumero(), math.sqrt(1000), 1e-6)
	t:cerca(Num.de(1000):log10(), 3, 1e-9)
	t:igual(Num.de(7.9):piso():aNumero(), 7)
	t:igual(Num.de(0.9):piso(), Num.CERO)
	t:igual(Num.de(1e20):piso():aNumero(), 1e20)
	t:igual(Num.de("1e30"):sumar(1):aTexto(), "1e30")
	t:falla(function() Num.de(2):pot(-1) end)
	t:falla(function() Num.de(2):pot(0 / 0) end)
end)

t:prueba("de 0 a 1e(1e15) sin NaN ni inf", function()
	local valores = { Num.CERO, Num.UNO, Num.TOPE, Num.de(1e300), Num.de("1e1000"), Num.desdeLog10(1e14), Num.desdeLog10(-5.5), Num.de("1e-1000000") }
	for _, a in valores do
		limpio(a)
		limpio(a:mult(a))
		limpio(a:pot(3))
		limpio(a:pot(1e6))
		limpio(a:pot(0.5))
		limpio(a:sumar(a))
		limpio(a:raiz())
		limpio(a:piso())
		for _, b in valores do
			limpio(a:sumar(b))
			limpio(a:restar(b))
			limpio(a:mult(b))
			if not b:esCero() then
				limpio(a:div(b))
			end
			t:verdadero(a:cmp(b) == -b:cmp(a))
		end
	end
	local x = Num.de("1e999999999999999")
	t:igual(x:mult(x), Num.TOPE, "se pasa y queda en el tope")
	t:igual(Num.de("1e-999999999999999"):mult(Num.de("1e-999999999999999")), Num.CERO)
	t:igual(Num.desdeLog10(1e16), Num.TOPE)
	t:igual(Num.desdeLog10(-1e16), Num.CERO)
	t:falla(function() Num.desdeLog10(0 / 0) end)
end)

t:prueba("aNumero con tope", function()
	t:igual(Num.CERO:aNumero(), 0)
	t:igual(Num.de("1e500"):aNumero(), 1e300)
	t:igual(Num.TOPE:aNumero(), 1e300)
	t:cerca(Num.de(123.5):aNumero(), 123.5, 1e-9)
	t:cerca(Num.de("1e-5"):aNumero(), 1e-5, 1e-15)
end)

t:prueba("muchos valores al azar ida y vuelta", function()
	local semilla = 7
	for _ = 1, 300 do
		semilla = (semilla * 1103515245 + 12345) % 2147483648
		local n = Num.desdeLog10((semilla / 2147483648) * 2000 - 500)
		local r = Num.desdeTexto(n:aTexto())
		t:verdadero(r ~= nil and r:igual(n), "ida y vuelta " .. n:aTexto())
	end
end)

t:fin()
