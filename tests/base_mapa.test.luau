--!nonstrict
local Marco = require("./Marco")
local Mapa = require("../src/ReplicatedStorage/Compartido/Mapa")
local t = Marco.nuevo("base_mapa")

t:prueba("constantes del contrato", function()
	t:igual(Mapa.STUDS_POR_METRO, 2)
	t:igual(Mapa.Y_SUPERFICIE, 1300)
	t:igual(Mapa.POZO_MEDIO, 80)
	t:igual(Mapa.PARED, 16)
	t:igual(Mapa.PUEBLO_MEDIO, 168)
	t:igual(Mapa.CUBIERTA, 1301)
	t:igual(Mapa.RADIO_PUESTO, 16)
	t:igual(Mapa.SPAWN, { x = -20, y = 1304, z = -110 })
	t:igual(Mapa.CARPETAS, {
		raiz = "Mar", compuertas = "Compuertas", puestos = "Puestos", luces = "Luces",
		tesoros = "Tesoros", criaturas = "Criaturas", jefes = "Jefes", records = "Records",
	})
end)

t:prueba("puestos: posiciones y nombres", function()
	t:igual(Mapa.PUESTOS.mercado.pos, { x = 0, y = 1301, z = -120 })
	t:igual(Mapa.PUESTOS.taller.pos, { x = 120, y = 1301, z = 0 })
	t:igual(Mapa.PUESTOS.forja.pos, { x = -120, y = 1301, z = 0 })
	t:igual(Mapa.PUESTOS.hangar.pos, { x = 0, y = 1301, z = 120 })
	t:igual(Mapa.PUESTOS.records.pos, { x = 110, y = 1301, z = -110 })
	t:igual(Mapa.PUESTOS.mercado.nombre, "Market")
	t:igual(Mapa.PUESTOS.taller.nombre, "Workshop")
	t:igual(Mapa.PUESTOS.forja.nombre, "Forge")
	t:igual(Mapa.PUESTOS.hangar.nombre, "Hangar")
	t:igual(Mapa.PUESTOS.records.nombre, "Records")
end)

t:prueba("metros <-> Y, ida y vuelta", function()
	t:igual(Mapa.metrosDeY(1300), 0)
	t:igual(Mapa.metrosDeY(1000), 150)
	t:igual(Mapa.metrosDeY(100), 600)
	t:igual(Mapa.yDeMetros(0), 1300)
	t:igual(Mapa.yDeMetros(600), 100)
	t:igual(Mapa.yDeMetros(150), 1000)
	for _, m in { 0, 1, 37, 150, 600 } do
		t:igual(Mapa.metrosDeY(Mapa.yDeMetros(m)), m)
	end
	t:igual(Mapa.metrosDeY(1400), 0, "sobre el agua = 0 metros")
	t:igual(Mapa.metrosDeY(1301), 0)
	t:verdadero(Mapa.yDeMetros(600) > 0, "todo el mundo queda sobre Y = 0")
end)

t:prueba("anillo del jefe", function()
	local a = Mapa.anillo(600)
	t:igual(a, { centro = { x = 0, y = 130, z = 0 }, radio = 70, alto = 30 })
	t:igual(Mapa.anillo(150).centro.y, 1030)
end)

t:prueba("enAnillo: cilindro (horizontal <= radio, |dy| <= alto)", function()
	local a = Mapa.anillo(150)
	local y = a.centro.y
	t:verdadero(Mapa.enAnillo({ x = 0, y = y, z = 0 }, a))
	t:verdadero(Mapa.enAnillo({ x = 70, y = y, z = 0 }, a), "justo en el borde")
	t:verdadero(Mapa.enAnillo({ x = 0, y = y + 30, z = 0 }, a))
	t:verdadero(Mapa.enAnillo({ x = 0, y = y - 30, z = 0 }, a))
	t:verdadero(Mapa.enAnillo({ x = 49, y = y, z = 49 }, a), "diagonal adentro (69,3)")
	t:igual(Mapa.enAnillo({ x = 71, y = y, z = 0 }, a), false)
	t:igual(Mapa.enAnillo({ x = 50, y = y, z = 50 }, a), false, "diagonal afuera (70,7)")
	t:igual(Mapa.enAnillo({ x = 0, y = y + 31, z = 0 }, a), false)
	t:igual(Mapa.enAnillo({ x = 0, y = y - 31, z = 0 }, a), false)
	t:igual(Mapa.enAnillo(nil, a), false)
	t:igual(Mapa.enAnillo({ x = 0, y = y }, a), false)
	t:igual(Mapa.enAnillo({ x = 0, y = y, z = 0 }, nil), false)
	t:igual(Mapa.enAnillo({ x = 0 / 0, y = y, z = 0 }, a), false, "NaN no esta adentro")
end)

t:prueba("distancia en 3D", function()
	t:igual(Mapa.distancia({ x = 0, y = 0, z = 0 }, { x = 3, y = 4, z = 0 }), 5)
	t:igual(Mapa.distancia({ x = 1, y = 2, z = 3 }, { x = 1, y = 2, z = 3 }), 0)
	t:cerca(Mapa.distancia({ x = 0, y = 0, z = 0 }, { x = 1, y = 1, z = 1 }), math.sqrt(3), 1e-9)
end)

t:prueba("cercaDePuesto: a 16 studs o menos", function()
	local m = Mapa.PUESTOS.mercado.pos
	t:verdadero(Mapa.cercaDePuesto({ x = m.x, y = m.y, z = m.z }, "mercado"))
	t:verdadero(Mapa.cercaDePuesto({ x = m.x + 16, y = m.y, z = m.z }, "mercado"), "justo 16")
	t:verdadero(Mapa.cercaDePuesto({ x = m.x, y = m.y + 3, z = m.z + 5 }, "mercado"))
	t:igual(Mapa.cercaDePuesto({ x = m.x + 17, y = m.y, z = m.z }, "mercado"), false)
	t:igual(Mapa.cercaDePuesto({ x = m.x, y = m.y + 17, z = m.z }, "mercado"), false, "en vertical tambien")
	t:igual(Mapa.cercaDePuesto({ x = m.x, y = m.y, z = m.z }, "taller"), false, "otro puesto")
	t:igual(Mapa.cercaDePuesto({ x = m.x, y = m.y, z = m.z }, "noExiste"), false)
	t:igual(Mapa.cercaDePuesto({ x = m.x, y = m.y, z = m.z }, nil), false)
	t:igual(Mapa.cercaDePuesto({ x = m.x, y = m.y, z = m.z }, 5), false)
	t:igual(Mapa.cercaDePuesto(nil, "mercado"), false)
	t:igual(Mapa.cercaDePuesto({ x = m.x, y = m.y, z = 0 / 0 }, "mercado"), false)
	for id, p in Mapa.PUESTOS do
		t:verdadero(Mapa.cercaDePuesto(p.pos, id), id)
	end
end)

t:prueba("bordes de Terrain: multiplos de 4", function()
	for _, v in { Mapa.Y_SUPERFICIE, Mapa.POZO_MEDIO, Mapa.PARED, Mapa.PUEBLO_MEDIO, Mapa.CUBIERTA - 1 } do
		t:igual(v % 4, 0, tostring(v))
	end
	for _, m in { 0, 50, 150, 300, 600 } do
		t:igual(Mapa.yDeMetros(m) % 4, 0, "zona a " .. m .. " m")
	end
	t:verdadero(Mapa.PUEBLO_MEDIO > Mapa.POZO_MEDIO + Mapa.PARED, "el pueblo rodea al pozo")
end)

t:prueba("mar abierto y limites (v3)", function()
	t:igual(Mapa.MAR_MEDIO, 1024)
	t:igual(Mapa.LIMITE_MEDIO, 400)
	t:igual(Mapa.MAR_MEDIO % 4, 0)
	t:igual(Mapa.LIMITE_MEDIO % 4, 0)
	t:verdadero(Mapa.LIMITE_MEDIO < Mapa.MAR_MEDIO, "los limites quedan dentro del agua")
	t:verdadero(Mapa.LIMITE_MEDIO > Mapa.PUEBLO_MEDIO, "el pueblo cabe dentro de los limites")
end)

t:prueba("los puestos caen dentro del pueblo y fuera del pozo", function()
	for id, p in Mapa.PUESTOS do
		local fueraDelPozo = math.abs(p.pos.x) > Mapa.POZO_MEDIO or math.abs(p.pos.z) > Mapa.POZO_MEDIO
		t:verdadero(fueraDelPozo, id .. " sobre el pozo")
		t:verdadero(math.abs(p.pos.x) <= Mapa.PUEBLO_MEDIO and math.abs(p.pos.z) <= Mapa.PUEBLO_MEDIO, id .. " fuera del pueblo")
	end
	t:verdadero(Mapa.SPAWN.y > Mapa.CUBIERTA)
end)

t:fin()
