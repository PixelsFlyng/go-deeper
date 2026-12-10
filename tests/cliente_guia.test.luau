--!nonstrict
local Marco = require("./Marco")
local Guia = require("../src/ReplicatedStorage/Compartido/Buceo/Guia")
local Estado = require("../src/ReplicatedStorage/Compartido/Estado")
local t = Marco.nuevo("cliente_guia")

local function estado(cambios)
	local e = Estado.nuevo(1000, 1)
	for k, v in cambios or {} do
		e[k] = v
	end
	return e
end

t:prueba("estado nuevo: paso 1, la luz", function()
	local p = Guia.paso(estado(), nil)
	t:igual(p.paso, 1)
	t:igual(p.texto, "Grab that light.")
	t:igual(p.objetivo, "luz")
end)

t:prueba("con una luz: paso 2, la superficie", function()
	local p = Guia.paso(estado({ stats = { luces = 1, bajadas = 0, vendido = 0 } }), nil)
	t:igual(p.paso, 2)
	t:igual(p.texto, "Swim up before your air runs out.")
	t:igual(p.objetivo, "superficie")
end)

t:prueba("tras bajar: paso 3, el Mercado", function()
	local p = Guia.paso(estado({ stats = { luces = 3, bajadas = 1, vendido = 0 } }), nil)
	t:igual(p.paso, 3)
	t:igual(p.texto, "Sell at the Market.")
	t:igual(p.objetivo, "mercado")
end)

t:prueba("tras vender: paso 4, el Taller", function()
	local p = Guia.paso(estado({ stats = { luces = 3, bajadas = 1, vendido = 20 } }), nil)
	t:igual(p.paso, 4)
	t:igual(p.texto, "Buy a tank in the Workshop.")
	t:igual(p.objetivo, "taller")
end)

t:prueba("con una mejora: terminada", function()
	local e = estado({ stats = { luces = 3, bajadas = 1, vendido = 20 }, mejoras = { tanque = 1 } })
	t:igual(Guia.paso(e, nil), nil)
end)

t:prueba("saltear: guia.hecha corta en cualquier paso", function()
	t:igual(Guia.paso(estado({ guia = { hecha = true } }), nil), nil)
	t:igual(Guia.paso(estado({ guia = { hecha = true }, stats = { luces = 1, bajadas = 0, vendido = 0 } }), nil), nil)
end)

t:prueba("datos raros no rompen", function()
	t:igual(Guia.paso(nil, nil), nil)
	t:igual(Guia.paso({}, nil).paso, 1)
	t:igual(Guia.paso({ stats = { luces = 0 / 0 } }, {}).paso, 1)
end)

t:prueba("los pasos solo avanzan: nunca vuelve atras si se cumple uno posterior", function()
	local e = estado({ stats = { luces = 1, bajadas = 1, vendido = 0 } })
	t:igual(Guia.paso(e, nil).paso, 3)
end)

t:fin()
