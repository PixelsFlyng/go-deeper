--!nonstrict
local Marco = require("./Marco")
local Torpedo = require("../src/ReplicatedStorage/Compartido/Buceo/Torpedo")
local t = Marco.nuevo("mar_torpedo")

local function equipo(drones, danio, cadencia, alcance)
	return { drones = drones, danioTorpedo = danio, cadenciaTorpedo = cadencia, alcanceTorpedo = alcance }
end
local UNO = equipo(1, 5, 1.0, 40)
local DOS = equipo(2, 5, 1.0, 40)

-- Dispara cada `paso` s durante `seg` s. Devuelve { [ahora] = disparos } y el total de dano disparado.
local function rafaga(tt, u, eq, distancia, desde, seg, paso)
	local total, tiempos = 0, {}
	local k = 0
	while k * paso <= seg + 1e-9 do
		local ahora = desde + k * paso
		for _, s in Torpedo.disparos(tt, u, eq, distancia, ahora) do
			total += s.danio
			tiempos[#tiempos + 1] = { ahora = ahora, danio = s.danio }
		end
		k += 1
	end
	return total, tiempos
end

t:prueba("sin submarino no dispara", function()
	local tt = Torpedo.nuevo()
	t:igual(#Torpedo.disparos(tt, 1, equipo(0, 0, 1, 40), 10, 0), 0)
	t:igual(#Torpedo.disparos(tt, 1, equipo(0, 5, 1, 40), 10, 0), 0)
	t:igual(#Torpedo.disparos(tt, 1, nil, 10, 0), 0)
	t:igual(#Torpedo.disparos(tt, 1, equipo(1, 0 / 0, 1, 40), 10, 0), 0, "dano NaN")
	t:igual(#Torpedo.disparos(tt, 1, equipo(1, -5, 1, 40), 10, 0), 0, "dano negativo")
	t:igual(#Torpedo.disparos(tt, 1, equipo(1, 5, 0, 40), 10, 0), 0, "cadencia 0")
	t:igual(#Torpedo.disparos(tt, 1, equipo(1, 5, -1, 40), 10, 0), 0, "cadencia negativa")
	t:igual(#Torpedo.disparos(tt, 1, equipo(1 / 0, 5, 1, 40), 10, 0), 0, "drones infinitos")
	t:igual(#tt.vuelo, 0)
end)

t:prueba("cadencia por submarino", function()
	local tt = Torpedo.nuevo()
	t:igual(#Torpedo.disparos(tt, 1, UNO, 10, 0), 1)
	t:igual(#Torpedo.disparos(tt, 1, UNO, 10, 0.5), 0, "antes de la cadencia")
	t:igual(#Torpedo.disparos(tt, 1, UNO, 10, 0.99), 0)
	t:igual(#Torpedo.disparos(tt, 1, UNO, 10, 1.0), 1)
	t:igual(#Torpedo.disparos(tt, 2, UNO, 10, 1.0), 1, "la cadencia es por jugador")
	local d = Torpedo.disparos(Torpedo.nuevo(), 1, DOS, 10, 0)
	t:igual(#d, 2, "dos submarinos, dos torpedos")
	t:igual(d[1].sub, 1)
	t:igual(d[2].sub, 2)
	t:igual(d[1].danio, 5)
end)

t:prueba("fuera de alcance no dispara", function()
	local tt = Torpedo.nuevo()
	t:igual(#Torpedo.disparos(tt, 1, UNO, 40.01, 0), 0)
	t:igual(#Torpedo.disparos(tt, 1, UNO, 0 / 0, 0), 0, "distancia NaN")
	t:igual(#Torpedo.disparos(tt, 1, UNO, -1, 0), 0, "distancia negativa")
	t:igual(#Torpedo.disparos(tt, 1, UNO, 40, 0), 1, "justo en el alcance")
end)

t:prueba("impacto a distancia / 45 y vencidos", function()
	local tt = Torpedo.nuevo()
	local d = Torpedo.disparos(tt, 7, UNO, 30, 100)
	t:cerca(d[1].impacto, 100 + 30 / 45, 1e-9)
	t:igual(Torpedo.VELOCIDAD, 45)
	t:igual(#Torpedo.vencidos(tt, 100.5), 0, "todavia en el aire")
	local llegan = Torpedo.vencidos(tt, 100.7)
	t:igual(#llegan, 1)
	t:igual(llegan[1].userId, 7)
	t:igual(llegan[1].danio, 5)
	t:igual(#Torpedo.vencidos(tt, 200), 0, "cada uno llega una sola vez")
end)

t:prueba("limpiar saca los del aire y conserva la cadencia", function()
	local tt = Torpedo.nuevo()
	Torpedo.disparos(tt, 1, UNO, 30, 0)
	Torpedo.limpiar(tt)
	t:igual(#Torpedo.vencidos(tt, 10), 0)
	t:igual(#Torpedo.disparos(tt, 1, UNO, 30, 0.5), 0, "la cadencia sigue")
end)

t:prueba("olvidar saca al jugador", function()
	local tt = Torpedo.nuevo()
	Torpedo.disparos(tt, 1, UNO, 30, 0)
	Torpedo.disparos(tt, 2, UNO, 30, 0)
	Torpedo.olvidar(tt, 1)
	local llegan = Torpedo.vencidos(tt, 10)
	t:igual(#llegan, 1)
	t:igual(llegan[1].userId, 2)
	t:igual(tt.proximo[1], nil)
end)

-- S12: en cualquier ventana de T s, dano <= drones x danioTorpedo x (floor(T / cadencia) + 1).
t:prueba("ventana de 10 s con 2 submarinos: no pasa del tope S12", function()
	for _, paso in { 0.001, 0.01, 0.07, 0.2, 0.33 } do
		local tt = Torpedo.nuevo()
		local _, tiempos = rafaga(tt, 1, DOS, 20, 50, 30, paso)
		local T = 10
		local tope = DOS.drones * DOS.danioTorpedo * (math.floor(T / DOS.cadenciaTorpedo) + 1)
		for i, a in tiempos do
			local suma = 0
			for k = i, #tiempos do
				if tiempos[k].ahora - a.ahora > T then
					break
				end
				suma += tiempos[k].danio
			end
			t:verdadero(suma <= tope + 1e-9, "paso " .. paso .. ": " .. suma .. " > " .. tope)
		end
	end
	-- y el ritmo es el esperado (no se queda corto con un paso fino)
	local total = rafaga(Torpedo.nuevo(), 1, DOS, 20, 0, 9.999, 0.001)
	t:igual(total, 2 * 5 * 10)
end)

t:prueba("ventanas cortas: una rafaga en 1 s no pasa del tope", function()
	local tt = Torpedo.nuevo()
	local total = rafaga(tt, 1, equipo(2, 5, 0.4, 40), 20, 0, 1, 0.001)
	t:verdadero(total <= 2 * 5 * (math.floor(1 / 0.4) + 1), "dano " .. total)
end)

t:fin()
