--!nonstrict
local Marco = require("./Marco")
local Limite = require("../src/ServerScriptService/Servidor/Puro/Limite")
local Config = require("../src/ReplicatedStorage/Compartido/Config")
local t = Marco.nuevo("servidor_limite")

local TOPE, RAFAGA = Config.LIMITE_ACCIONES.tasa, Config.LIMITE_ACCIONES.rafaga

t:prueba("100 acciones en 1 s: como mucho TOPE_SEG + RAFAGA", function()
	local l = Limite.nuevo(TOPE, RAFAGA)
	local dados = 0
	for i = 0, 99 do
		dados += l:tomar(100 + i / 100, 1)
	end
	t:verdadero(dados <= TOPE + RAFAGA, "dio " .. dados)
	t:verdadero(dados >= RAFAGA, "al menos la rafaga")
end)

t:prueba("sostenido: 100 por segundo durante 60 s rinde lo mismo que el tope", function()
	local l = Limite.nuevo(TOPE, RAFAGA)
	local dados = 0
	for i = 0, 5999 do
		dados += l:tomar(i / 100, 1)
	end
	t:verdadero(dados <= TOPE * 60 + RAFAGA, "dio " .. dados)
	t:verdadero(dados >= TOPE * 59, "dio " .. dados)
end)

t:prueba("mensajes de 15 acciones: el balde corta lo que sobra", function()
	local l = Limite.nuevo(TOPE, RAFAGA)
	t:igual(l:tomar(0, 15), 15)
	t:igual(l:tomar(0, 15), RAFAGA - 15)
	t:igual(l:tomar(0, 15), 0)
	t:igual(l:tomar(1, 15), TOPE)
end)

t:prueba("n malos: cero, negativo, NaN, texto -> 0 sin gastar", function()
	local l = Limite.nuevo(TOPE, RAFAGA)
	t:igual(l:tomar(0, 0), 0)
	t:igual(l:tomar(0, -5), 0)
	t:igual(l:tomar(0, 0 / 0), 0)
	t:igual(l:tomar(0, "9"), 0)
	t:igual(l:tomar(0, RAFAGA), RAFAGA, "el balde sigue lleno")
end)

t:prueba("el reloj que vuelve atras no regala fichas", function()
	local l = Limite.nuevo(TOPE, RAFAGA)
	t:igual(l:tomar(10, RAFAGA), RAFAGA)
	t:igual(l:tomar(5, 1), 0)
	t:igual(l:tomar(10, 1), 0)
	t:igual(l:tomar(11, 100), TOPE)
end)

t:prueba("pedidos: el limite de Config corta una rafaga de 100", function()
	local c = Config.LIMITE_PEDIDOS
	local l = Limite.nuevo(c.tasa, c.rafaga)
	local dados = 0
	for i = 0, 99 do
		dados += l:tomar(i / 100)
	end
	t:verdadero(dados <= c.tasa + c.rafaga, "dio " .. dados)
end)

t:fin()
