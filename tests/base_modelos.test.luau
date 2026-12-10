--!nonstrict
local Marco = require("./Marco")
local Modelos = require("../src/ReplicatedStorage/Compartido/Modelos")
local ModelosIds = require("../src/ReplicatedStorage/Compartido/ModelosIds")
local Criaturas = require("../src/ReplicatedStorage/Compartido/Buceo/Datos/Criaturas")
local Jefes = require("../src/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")
local t = Marco.nuevo("base_modelos")

local function esLote(l)
	return table.find(Modelos.LOTES, l) ~= nil
end

t:prueba("lotes y giro del contrato", function()
	t:igual(Modelos.LOTES, { "criaturas", "combate", "pueblo", "fondo", "horizonte" })
	t:igual(Modelos.GIRO_BASE, { x = 0, y = 0, z = 0 })
end)

t:prueba("cada entrada: nombre valido, lote conocido, lado > 0, grupo", function()
	local n = 0
	for nombre, e in Modelos.CATALOGO do
		n += 1
		t:verdadero(Modelos.valido(nombre), "nombre no valido: " .. nombre)
		t:verdadero(esLote(e.lote), "lote desconocido en " .. nombre)
		t:verdadero(type(e.lado) == "number" and e.lado > 0, "lado malo en " .. nombre)
		t:verdadero(string.sub(nombre, 1, #e.grupo) == e.grupo, "grupo malo en " .. nombre)
	end
	t:igual(n, 55)
end)

t:prueba("estan todas las criaturas y los jefes de los datos, con su tamano", function()
	for _, c in Criaturas.LISTA do
		local e = Modelos.CATALOGO["criatura-" .. c.id]
		t:verdadero(e ~= nil, "falta criatura-" .. c.id)
		t:igual(e.lote, "criaturas")
		t:igual(e.lado, c.tamano)
	end
	for _, j in Jefes.LISTA do
		local e = Modelos.CATALOGO["jefe-" .. j.id]
		t:verdadero(e ~= nil, "falta jefe-" .. j.id)
		t:igual(e.lote, "combate")
		t:igual(e.lado, j.tamano)
	end
end)

t:prueba("lados fijos del contrato", function()
	local fijos = {
		submarino = 4, torpedo = 1.6, arpon = 3, ["tesoro-cofre"] = 4, ["tesoro-gema"] = 3,
		["compuerta-panel"] = 40, ["compuerta-trozo"] = 6, ["casa-4"] = 16, ["tienda-hangar"] = 18,
		["bote-1"] = 14, ["bote-2"] = 18, ["bote-3"] = 24, farol = 6, ["poblador-3"] = 5, ["roca-2"] = 14,
		["alga-2"] = 10, ["coral-3"] = 6, ancla = 8, naufragio = 40, cristal = 6, ["isla-1"] = 160,
		["isla-2"] = 120, acantilado = 300, faro = 30,
	}
	for nombre, lado in fijos do
		t:igual(Modelos.CATALOGO[nombre] and Modelos.CATALOGO[nombre].lado, lado, nombre)
	end
end)

t:prueba("nombres: ordenados, por lote y sin repetir", function()
	local todos = Modelos.nombres()
	local vistos = {}
	for i, n in todos do
		t:verdadero(not vistos[n], "repetido " .. n)
		vistos[n] = true
		if i > 1 then
			t:verdadero(todos[i - 1] < n, "sin orden en " .. n)
		end
	end
	local suma = 0
	for _, lote in Modelos.LOTES do
		local lista = Modelos.nombres(lote)
		t:verdadero(#lista > 0, "lote vacio " .. lote)
		suma += #lista
		for _, n in lista do
			t:igual(Modelos.CATALOGO[n].lote, lote)
		end
	end
	t:igual(suma, #todos)
	t:igual(#Modelos.nombres("nada"), 0)
end)

t:prueba("valido: rechaza lo raro", function()
	t:verdadero(Modelos.valido("casa-1"))
	t:verdadero(not Modelos.valido(""))
	t:verdadero(not Modelos.valido("Casa"))
	t:verdadero(not Modelos.valido("casa 1"))
	t:verdadero(not Modelos.valido("../x"))
	t:verdadero(not Modelos.valido(string.rep("a", 41)))
	t:verdadero(Modelos.valido(string.rep("a", 40)))
	t:verdadero(not Modelos.valido(nil))
	t:verdadero(not Modelos.valido(12))
end)

t:prueba("escala: normal, cero, NaN, infinito y datos raros", function()
	t:cerca(Modelos.escala({ x = 2, y = 4, z = 1 }, 8), 2, 1e-9)
	t:cerca(Modelos.escala({ x = 10, y = 5, z = 20 }, 5), 0.25, 1e-9)
	t:igual(Modelos.escala({ x = 0, y = 0, z = 0 }, 8), 1)
	t:igual(Modelos.escala({ x = -3, y = -1, z = -2 }, 8), 1)
	t:igual(Modelos.escala({ x = 0 / 0, y = 1, z = 1 }, 8), 1)
	t:igual(Modelos.escala({ x = 1, y = 1, z = 1 }, 0 / 0), 1)
	t:igual(Modelos.escala({ x = math.huge, y = 1, z = 1 }, 8), 1)
	t:igual(Modelos.escala({ x = 1, y = 1, z = 1 }, math.huge), 1)
	t:igual(Modelos.escala({ x = 1, y = 1, z = 1 }, 0), 1)
	t:igual(Modelos.escala({ x = 1, y = 1, z = 1 }, -4), 1)
	t:igual(Modelos.escala(nil, 8), 1)
	t:igual(Modelos.escala({ x = "a", y = 1, z = 1 }, 8), 1)
	t:igual(Modelos.escala({ x = 1, y = 1, z = 1 }, nil), 1)
end)

t:prueba("ModelosIds: cada entrada es del catalogo con ids enteros", function()
	for nombre, ids in ModelosIds do
		t:verdadero(Modelos.CATALOGO[nombre] ~= nil, "no es del catalogo: " .. tostring(nombre))
		t:verdadero(type(ids.malla) == "number" and ids.malla > 0 and ids.malla % 1 == 0, "malla mala en " .. nombre)
		t:verdadero(type(ids.textura) == "number" and ids.textura >= 0 and ids.textura % 1 == 0,
			"textura mala en " .. nombre)
	end
	t:verdadero(table.isfrozen(ModelosIds))
end)

t:prueba("todo congelado", function()
	t:verdadero(table.isfrozen(Modelos))
	t:verdadero(table.isfrozen(Modelos.CATALOGO))
	t:verdadero(table.isfrozen(Modelos.CATALOGO["farol"]))
	t:falla(function()
		(Modelos.CATALOGO :: any).nuevo = {}
	end)
end)

t:fin()
