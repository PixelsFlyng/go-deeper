--!nonstrict
local Marco = require("./Marco")
local P = "../src/ServerScriptService/Servidor/Puro/"
local Sesion = require(P .. "Sesion")
local t = Marco.nuevo("servidor_sesion")

local TTL = 600

t:prueba("tomar: sin registro, sin sesion o ya nuestra", function()
	t:igual(Sesion.alCargar(nil, "A", 1000, TTL), "tomar")
	t:igual(Sesion.alCargar({ formato = 1 }, "A", 1000, TTL), "tomar")
	t:igual(Sesion.alCargar({ formato = 1, sesion = { job = "A", t = 999 } }, "A", 1000, TTL), "tomar")
end)

t:prueba("esperar: de otro servidor y fresca", function()
	t:igual(Sesion.alCargar({ sesion = { job = "B", t = 1000 } }, "A", 1000, TTL), "esperar")
	t:igual(Sesion.alCargar({ sesion = { job = "B", t = 500 } }, "A", 1000, TTL), "esperar")
end)

t:prueba("robar: de otro y vencida, o con una marca del futuro lejano", function()
	t:igual(Sesion.alCargar({ sesion = { job = "B", t = 400 } }, "A", 1000, TTL), "robar")
	t:igual(Sesion.alCargar({ sesion = { job = "B", t = 1e9 } }, "A", 1000, TTL), "robar")
end)

t:prueba("una sesion mal formada cuenta como libre", function()
	t:igual(Sesion.alCargar({ sesion = { job = 5, t = 1000 } }, "A", 1000, TTL), "tomar")
	t:igual(Sesion.alCargar({ sesion = { job = "B", t = 0 / 0 } }, "A", 1000, TTL), "tomar")
	t:igual(Sesion.alCargar({ sesion = "B" }, "A", 1000, TTL), "tomar")
end)

t:prueba("alGuardar: solo si la sesion sigue siendo nuestra", function()
	t:verdadero(Sesion.alGuardar({ sesion = { job = "A", t = 1 } }, "A"))
	t:verdadero(not Sesion.alGuardar({ sesion = { job = "B", t = 1 } }, "A"), "perdida")
	t:verdadero(not Sesion.alGuardar({ formato = 1 }, "A"), "liberada")
	t:verdadero(not Sesion.alGuardar(nil, "A"), "borrada")
end)

t:fin()
