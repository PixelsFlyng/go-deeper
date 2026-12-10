--!nonstrict
local Marco = require("./Marco")
local A = require("../src/ReplicatedStorage/Compartido/Azar")
local t = Marco.nuevo("base_azar")

t:prueba("mismos valores que Hondo (mulberry32)", function()
	local e = { azar = 12345 }
	local esperados = { 0.979728267760947, 0.306752264499664, 0.484205421525985, 0.817934412509203, 0.509428369347006 }
	for _, v in esperados do
		t:cerca(A.azar(e), v, 1e-14)
	end
	t:igual(e.azar, 567906818)
	local f = { azar = 4294967295 }
	t:cerca(A.azar(f), 0.896422614110634, 1e-14)
	t:igual(f.azar, 1831565812)
	local g = { azar = 1 }
	for _ = 1, 1000 do
		A.azar(g)
	end
	t:cerca(A.azar(g), 0.228466449305415, 1e-14)
	t:igual(g.azar, 3741310718)
end)

t:prueba("estado que da cero no se traba y queda uint32", function()
	local e = { azar = 4294967296 - 0x6D2B79F5 }
	A.azar(e)
	t:igual(e.azar, 1)
	for _ = 1, 100 do
		A.azar(e)
		t:verdadero(e.azar >= 1 and e.azar <= 4294967295 and e.azar % 1 == 0)
	end
end)

t:prueba("rangos", function()
	local e = { azar = 99 }
	for _ = 1, 500 do
		local x = A.azar(e)
		t:verdadero(x >= 0 and x < 1)
		local y = A.azarEntre(e, 5, 7)
		t:verdadero(y >= 5 and y < 7)
		local z = A.azarEntero(e, 1, 3)
		t:verdadero(z >= 1 and z <= 3 and z % 1 == 0)
	end
	local vistos = {}
	for _ = 1, 200 do
		vistos[A.azarEntero(e, 1, 3)] = true
	end
	t:verdadero(vistos[1] and vistos[2] and vistos[3], "salen los tres extremos")
end)

t:prueba("elegir y ponderado (1-based)", function()
	local e = { azar = 5 }
	local lista = { "a", "b", "c" }
	for _ = 1, 100 do
		t:verdadero(table.find(lista, A.azarElegir(e, lista)) ~= nil)
	end
	local cuenta = { 0, 0, 0 }
	for _ = 1, 2000 do
		local i = A.azarPonderado(e, { 1, 0, 3 })
		cuenta[i] += 1
	end
	t:igual(cuenta[2], 0, "peso 0 nunca sale")
	t:verdadero(cuenta[3] > cuenta[1] * 2, "el de peso 3 sale mas")
	t:igual(A.azarPonderado(e, { 0, 0 }), 1)
end)

t:prueba("determinista", function()
	local a, b = { azar = 777 }, { azar = 777 }
	for _ = 1, 50 do
		t:igual(A.azar(a), A.azar(b))
	end
end)

t:fin()
