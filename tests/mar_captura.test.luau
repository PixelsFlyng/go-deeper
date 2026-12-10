--!nonstrict
local Marco = require("./Marco")
local Captura = require("../src/ReplicatedStorage/Compartido/Buceo/Captura")
local t = Marco.nuevo("mar_captura")

local function equipo(nivelRed, tiempoRed, alcanceRed, alcanceLuz)
	return { nivelRed = nivelRed, tiempoRed = tiempoRed, alcanceRed = alcanceRed, alcanceLuz = alcanceLuz }
end
local COMUN = { nivelRed = 1, dificultad = 2 }
local RARA = { nivelRed = 3, dificultad = 6 }

t:prueba("cerca, con red y con luz: puede", function()
	local ok, motivo = Captura.puede(equipo(1, 1, 12, 20), COMUN, 10, false)
	t:igual(ok, true)
	t:igual(motivo, nil)
end)

t:prueba("lejos: rechaza (con 3 studs de margen)", function()
	local e = equipo(1, 1, 12, 20)
	t:igual(Captura.puede(e, COMUN, 15, false), true)
	local ok, motivo = Captura.puede(e, COMUN, 15.01, false)
	t:igual(ok, false)
	t:igual(motivo, "lejos")
end)

t:prueba("red debil: motivo red", function()
	local ok, motivo = Captura.puede(equipo(2, 1, 12, 20), RARA, 5, false)
	t:igual(ok, false)
	t:igual(motivo, "red")
	t:igual(Captura.puede(equipo(3, 1, 12, 20), RARA, 5, false), true)
end)

t:prueba("oscuro sin linterna: motivo oscuro; con luz, no", function()
	local ok, motivo = Captura.puede(equipo(1, 1, 12, 6), COMUN, 10, true)
	t:igual(ok, false)
	t:igual(motivo, "oscuro")
	t:igual(Captura.puede(equipo(1, 1, 12, 6), COMUN, 10, false), true)
	t:igual(Captura.puede(equipo(1, 1, 12, 14), COMUN, 10, true), true)
end)

t:prueba("orden: lejos antes que red, red antes que oscuro", function()
	local _, m1 = Captura.puede(equipo(1, 1, 12, 0), RARA, 40, true)
	t:igual(m1, "lejos")
	local _, m2 = Captura.puede(equipo(1, 1, 12, 0), RARA, 5, true)
	t:igual(m2, "red")
end)

t:prueba("datos raros: NaN, negativos, nil", function()
	local e = equipo(1, 1, 12, 20)
	t:igual(Captura.puede(e, COMUN, 0 / 0, false), false)
	t:igual(Captura.puede(e, COMUN, -1, false), false)
	t:igual(Captura.puede(e, COMUN, math.huge, false), false)
	t:igual(Captura.puede(nil, COMUN, 1, false), false)
	t:igual(Captura.puede(e, nil, 1, false), false)
	t:igual(Captura.puede(equipo(0 / 0, 1, 12, 20), COMUN, 1, false), false)
end)

t:prueba("duracion = dificultad x tiempoRed: baja con mejor red", function()
	t:cerca(Captura.duracion(equipo(1, 1, 12, 20), COMUN), 2, 1e-9)
	t:cerca(Captura.duracion(equipo(3, 0.5, 12, 20), COMUN), 1, 1e-9)
	t:cerca(Captura.duracion(equipo(3, 0.5, 12, 20), RARA), 3, 1e-9)
	t:verdadero(Captura.duracion(equipo(5, 0.4, 12, 20), RARA) < Captura.duracion(equipo(3, 0.7, 12, 20), RARA))
end)

t:prueba("duracion con datos rotos: nunca instantanea", function()
	t:cerca(Captura.duracion(equipo(1, 0, 12, 20), COMUN), Captura.DURACION_MIN, 1e-9)
	t:cerca(Captura.duracion(equipo(1, 0 / 0, 12, 20), COMUN), 2, 1e-9)
	t:cerca(Captura.duracion(nil, nil), 1, 1e-9)
end)

t:fin()
