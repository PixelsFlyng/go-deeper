--!nonstrict
local Marco = require("./Marco")
local B = "../src/ReplicatedStorage/Compartido/Buceo/"
local Equipo = require(B .. "Equipo")
local Oxigeno = require(B .. "Oxigeno")
local Ritmo = require(B .. "Ritmo")
local Mejoras = require(B .. "Datos/Mejoras")
local Tienda = require("../src/ReplicatedStorage/Compartido/Tienda")
local t = Marco.nuevo("buceo_equipo")

local function sinPases()
	return { mochila2 = false, venta2 = false, autoventa = false, dronExtra = false }
end

t:prueba("la base sin mejoras cumple el contrato", function()
	local eq = Equipo.calcular({}, sinPases(), { oxigeno = 0, suerte = 0 })
	t:igual(eq.velocidad, 16)
	t:verdadero(eq.velocidadSubida >= 16)
	t:verdadero(eq.capacidad >= 10 and eq.capacidad <= 14, "capacidad base")
	t:igual(eq.nivelRed, 1)
	t:igual(eq.tiempoRed, 1)
	t:igual(eq.drones, 0)
	t:igual(eq.danioDron, 0)
	t:igual(eq.venta, 1)
	t:igual(eq.autoventa, false)
	t:igual(eq.suerteTesoros, 1)
	for _, m in Mejoras.LISTA do
		t:igual(eq.tiers[m.id], 0, m.id)
	end
	for _, campo in { "oxigenoMax", "radioRecoger", "alcanceLuz", "danio", "cadencia", "alcanceArpon", "alcanceRed" } do
		t:verdadero(type(eq[campo]) == "number" and eq[campo] > 0, campo)
	end
end)

t:prueba("sin argumentos o con basura no rompe", function()
	local base = Equipo.calcular({}, nil, nil)
	t:igual(Equipo.calcular(nil, nil, nil).oxigenoMax, base.oxigenoMax)
	local raro = Equipo.calcular({ tanque = 0 / 0, aletas = -3, mochila = "x", nada = 5 }, { mochila2 = "si" }, { oxigeno = 0 / 0 })
	t:igual(raro.oxigenoMax, base.oxigenoMax)
	t:igual(raro.velocidad, base.velocidad)
	t:igual(raro.capacidad, base.capacidad)
end)

-- C35: cada mejora mueve su numero
t:prueba("cada nivel de cada mejora mueve su numero", function()
	local campo = {
		tanque = "oxigenoMax", aletas = "velocidad", mochila = "capacidad", linterna = "alcanceLuz",
		arpon = "danio", dron = "danioDron",
	}
	for _, m in Mejoras.LISTA do
		local antes = Equipo.calcular({}, sinPases(), {})
		for nivel = 1, m.max do
			local eq = Equipo.calcular({ [m.id] = nivel }, sinPases(), {})
			if m.id == "red" then
				t:verdadero(eq.tiempoRed < antes.tiempoRed, "red " .. nivel)
			elseif m.id == "dron" and nivel == 1 then
				t:igual(eq.drones, 1)
			else
				t:verdadero(eq[campo[m.id]] > antes[campo[m.id]], m.id .. " " .. nivel)
			end
			antes = eq
		end
	end
end)

t:prueba("la red atrapa mas raras con el nivel y la velocidad de subida sigue a las aletas", function()
	t:verdadero(Equipo.calcular({ red = 8 }, nil, nil).nivelRed > 1)
	local eq = Equipo.calcular({ aletas = 10 }, nil, nil)
	t:igual(eq.velocidadSubida, eq.velocidad)
	t:verdadero(Equipo.calcular({ arpon = 5 }, nil, nil).alcanceArpon > Equipo.calcular({}, nil, nil).alcanceArpon)
end)

t:prueba("los niveles de mas se recortan al maximo y los decimales al entero", function()
	local m = Mejoras.porId.tanque
	t:igual(Equipo.calcular({ tanque = m.max + 50 }, nil, nil).oxigenoMax, Equipo.calcular({ tanque = m.max }, nil, nil).oxigenoMax)
	t:igual(Equipo.calcular({ tanque = 2.7 }, nil, nil).oxigenoMax, Equipo.calcular({ tanque = 2 }, nil, nil).oxigenoMax)
end)

t:prueba("tiers cada 3 niveles, hasta la cantidad de colores", function()
	t:igual(Equipo.tier("tanque", 0), 0)
	t:igual(Equipo.tier("tanque", 1), 1)
	t:igual(Equipo.tier("tanque", 3), 1)
	t:igual(Equipo.tier("tanque", 4), 2)
	t:igual(Equipo.tier("tanque", 7), 3)
	t:igual(Equipo.tier("tanque", 10), 4)
	t:igual(Equipo.tier("tanque", 40), 4)
	t:igual(Equipo.calcular({ aletas = 5 }, nil, nil).tiers.aletas, 2)
end)

-- C46: cada pase y boost hace lo que dice
t:prueba("pases", function()
	local base = Equipo.calcular({}, sinPases(), {})
	t:igual(Equipo.calcular({}, { mochila2 = true }, {}).capacidad, base.capacidad * Tienda.EFECTOS.mochila2)
	t:igual(Equipo.calcular({}, { venta2 = true }, {}).venta, Tienda.EFECTOS.venta2)
	t:igual(Equipo.calcular({}, { autoventa = true }, {}).autoventa, true)
	local dron = Equipo.calcular({}, { dronExtra = true }, {})
	t:igual(dron.drones, 1)
	t:verdadero(dron.danioDron > 0 and dron.radioDron > 0, "el dron del pase usa el nivel 1")
	local dos = Equipo.calcular({ dron = 4 }, { dronExtra = true }, {})
	t:igual(dos.drones, 2)
	t:igual(dos.danioDron, Equipo.calcular({ dron = 4 }, nil, nil).danioDron)
end)

-- C59, C61: tierra y torpedos
t:prueba("velocidadTierra es ~1,6 x la velocidad", function()
	for _, aletas in { 0, 5, 30 } do
		local eq = Equipo.calcular({ aletas = aletas }, nil, nil)
		t:cerca(eq.velocidadTierra, eq.velocidad * 1.6, 1e-9)
	end
end)

t:prueba("torpedos: 0 sin submarino, cadencia baja con el nivel hasta un piso, danioDron = dano / cadencia", function()
	local sin = Equipo.calcular({}, nil, nil)
	t:igual(sin.danioTorpedo, 0)
	t:igual(sin.drones, 0)
	t:igual(sin.danioDron, 0)
	local pase = Equipo.calcular({}, { dronExtra = true }, nil) -- el pase usa el nivel del Hangar, minimo 1
	t:igual(pase.drones, 1)
	t:verdadero(pase.danioTorpedo > 0 and pase.cadenciaTorpedo == Ritmo.TORPEDO.cadencia, "nivel minimo 1")
	local antes = Equipo.calcular({ dron = 1 }, nil, nil)
	for nivel = 2, Mejoras.porId.dron.max do
		local eq = Equipo.calcular({ dron = nivel }, nil, nil)
		t:verdadero(eq.danioTorpedo > antes.danioTorpedo, "dano " .. nivel)
		t:verdadero(eq.cadenciaTorpedo <= antes.cadenciaTorpedo, "cadencia " .. nivel)
		t:verdadero(eq.cadenciaTorpedo >= Ritmo.TORPEDO.cadenciaMin, "piso " .. nivel)
		t:cerca(eq.danioDron, eq.danioTorpedo / eq.cadenciaTorpedo, 1e-9)
		t:igual(eq.alcanceTorpedo, Ritmo.TORPEDO.alcance)
		antes = eq
	end
	t:igual(Equipo.calcular({ dron = 1e9 }, nil, nil).cadenciaTorpedo >= Ritmo.TORPEDO.cadenciaMin, true)
end)

t:prueba("un estado de la v2 con dron = 5 y el pase da 2 submarinos de nivel 5 (C59)", function()
	local uno = Equipo.calcular({ dron = 5 }, nil, nil)
	local dos = Equipo.calcular({ dron = 5 }, { dronExtra = true }, nil)
	t:igual(uno.drones, 1)
	t:igual(dos.drones, 2)
	t:igual(dos.danioTorpedo, uno.danioTorpedo)
	t:igual(dos.cadenciaTorpedo, uno.cadenciaTorpedo)
	t:igual(Mejoras.porId.dron.nombre, "Mini Sub")
end)

t:prueba("boosts: aire x1,5 y suerte de tesoros, solo con tiempo restante", function()
	local base = Equipo.calcular({ tanque = 3 }, nil, {})
	t:cerca(Equipo.calcular({ tanque = 3 }, nil, { oxigeno = 10 }).oxigenoMax, base.oxigenoMax * 1.5, 1e-9)
	t:igual(Equipo.calcular({}, nil, { suerte = 1 }).suerteTesoros, 1.5)
	t:igual(Equipo.calcular({}, nil, { oxigeno = 0, suerte = 0 }).suerteTesoros, 1)
end)

t:prueba("el resultado esta congelado", function()
	local eq = Equipo.calcular({}, nil, nil)
	t:falla(function()
		eq.velocidad = 99
	end)
end)

-- C29: el aire
t:prueba("el aire se gasta mas rapido cuanto mas hondo y se recarga en la superficie", function()
	t:igual(Oxigeno.consumo(0), 1)
	t:verdadero(Oxigeno.consumo(300) > Oxigeno.consumo(100) and Oxigeno.consumo(100) > Oxigeno.consumo(10))
	t:cerca(Oxigeno.paso(50, 100, 1, 60), 50 - Oxigeno.consumo(100), 1e-9)
	t:igual(Oxigeno.paso(1, 200, 10, 60), 0)
	t:igual(Oxigeno.paso(10, 0, 100, 60), 60)
	t:verdadero(Oxigeno.paso(10, 1, 0.5, 60) > 10, "recarga cerca de la superficie")
	t:igual(Oxigeno.paso(10, 50, 0 / 0, 60), 10)
	t:igual(Oxigeno.paso(0 / 0, 50, 1, 60), 0)
	t:igual(Oxigeno.paso(10, 50, 1, 0), 0)
	t:igual(Oxigeno.fraccion(15, 60), 0.25)
	t:igual(Oxigeno.fraccion(15, 0), 0)
	t:igual(Oxigeno.BAJO, 0.25)
	t:verdadero(Oxigeno.viaje(200, 6) > Oxigeno.viaje(100, 6) * 2, "bajar mas hondo cuesta mas que proporcional")
end)

t:fin()
