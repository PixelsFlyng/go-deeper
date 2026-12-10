--!nonstrict
local Marco = require("./Marco")
local Trayecto = require("../src/ReplicatedStorage/Compartido/Buceo/Trayecto")
local t = Marco.nuevo("mar_trayecto")

local ANCLA = { x = 10, y = 900, z = -20 }

t:prueba("la formula del contrato", function()
	-- semilla 3: R = 9, f = 3 grados; velocidad 9 -> w = 1
	local p = Trayecto.posicion(ANCLA, 3, 9, 2)
	local f = 3 * math.pi / 180
	t:cerca(p.x, 10 + 9 * math.cos(2 + f), 1e-9)
	t:cerca(p.z, -20 + 0.8 * 9 * math.sin(2 + f), 1e-9)
	t:cerca(p.y, 900 + 2 * math.sin(1 + f), 1e-9)
end)

t:prueba("determinista: mismos datos, misma posicion", function()
	for semilla = 1, 50 do
		local a = Trayecto.posicion(ANCLA, semilla * 37, 4, semilla * 1.7)
		local b = Trayecto.posicion(ANCLA, semilla * 37, 4, semilla * 1.7)
		t:igual(a, b)
	end
end)

t:prueba("siempre a R + 2 o menos del ancla", function()
	for semilla = 0, 400, 7 do
		local r = 6 + (semilla % 7)
		for paso = 0, 60 do
			local p = Trayecto.posicion(ANCLA, semilla, 3 + semilla % 5, paso * 0.37)
			local dx, dy, dz = p.x - ANCLA.x, p.y - ANCLA.y, p.z - ANCLA.z
			local d = math.sqrt(dx * dx + dy * dy + dz * dz)
			if d > r + 2 + 1e-9 then
				t:verdadero(false, string.format("semilla %d t %.2f: %.3f > %d", semilla, paso * 0.37, d, r + 2))
				return
			end
		end
	end
end)

t:prueba("direccion es la derivada", function()
	local h = 1e-5
	for _, tt in ipairs({ 0, 1.3, 7.9 }) do
		local a = Trayecto.posicion(ANCLA, 123, 5, tt - h)
		local b = Trayecto.posicion(ANCLA, 123, 5, tt + h)
		local d = Trayecto.direccion(ANCLA, 123, 5, tt)
		t:cerca(d.x, (b.x - a.x) / (2 * h), 1e-4)
		t:cerca(d.y, (b.y - a.y) / (2 * h), 1e-4)
		t:cerca(d.z, (b.z - a.z) / (2 * h), 1e-4)
	end
end)

t:prueba("velocidad 0: quieta y direccion valida", function()
	local a = Trayecto.posicion(ANCLA, 5, 0, 0)
	local b = Trayecto.posicion(ANCLA, 5, 0, 100)
	t:igual(a, b)
	t:igual(Trayecto.direccion(ANCLA, 5, 0, 3), { x = 0, y = 0, z = 1 })
end)

t:fin()
