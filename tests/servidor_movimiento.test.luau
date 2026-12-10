--!nonstrict
local Marco = require("./Marco")
local Movimiento = require("../src/ReplicatedStorage/Compartido/Buceo/Movimiento")
local Mapa = require("../src/ReplicatedStorage/Compartido/Mapa")
local Muelle = require("../src/ServerScriptService/Servidor/Mar/Muelle")
local t = Marco.nuevo("servidor_movimiento")

local ZONAS = {
	{ id = "shallows", desde = 0, hasta = 100, jefe = "cangrejo" },
	{ id = "twilight", desde = 100, hasta = 300, jefe = "anguila" },
	{ id = "midnight", desde = 300, hasta = 600, jefe = "pulpo" },
}

local function lim(extra)
	local l = { velocidad = 16, subida = 16, margen = 6, tolerancia = 1.35, caidaAire = 60, limite = 100 }
	for k, v in extra or {} do
		l[k] = v
	end
	return l
end

local function enM(x, metros, z)
	return { x = x, y = Mapa.yDeMetros(metros), z = z }
end

t:prueba("limite: el hasta de la primera zona sin jefe vencido", function()
	t:igual(Movimiento.limite({}, ZONAS), 100)
	t:igual(Movimiento.limite({ cangrejo = true }, ZONAS), 300)
	t:igual(Movimiento.limite({ cangrejo = true, anguila = true }, ZONAS), 600)
	t:igual(Movimiento.limite({ cangrejo = true, anguila = true, pulpo = true }, ZONAS), math.huge)
	t:igual(Movimiento.limite(nil, ZONAS), 100)
end)

t:prueba("nadar a la velocidad permitida pasa", function()
	local a = enM(0, 20, 0)
	t:igual(Movimiento.revisar(a, 10, { x = a.x + 3.2, y = a.y, z = a.z }, 10.2, lim()), "ok")
	t:igual(Movimiento.revisar(a, 10, { x = a.x + 16, y = a.y, z = a.z + 4 }, 11, lim()), "ok")
	t:igual(Movimiento.revisar(a, 10, { x = a.x, y = a.y - 16, z = a.z }, 11, lim()), "ok")
	t:igual(Movimiento.revisar(a, 10, { x = a.x, y = a.y + 22, z = a.z }, 11, lim({ subida = 22 })), "ok")
end)

t:prueba("teletransporte de 200 studs no pasa", function()
	local a = enM(0, 20, 0)
	t:igual(Movimiento.revisar(a, 10, { x = a.x + 200, y = a.y, z = a.z }, 10.2, lim()), "lejos")
	t:igual(Movimiento.revisar(a, 10, { x = a.x, y = a.y + 200, z = a.z }, 10.2, lim()), "lejos")
end)

t:prueba("bajar mas rapido que las aletas no pasa", function()
	local a = enM(0, 20, 0)
	-- 1 s con velocidad 16: hasta 16 * 1.35 + 6 = 27.6 studs
	t:igual(Movimiento.revisar(a, 10, { x = a.x, y = a.y - 40, z = a.z }, 11, lim()), "lejos")
	t:igual(Movimiento.revisar(a, 10, { x = a.x, y = a.y - 40, z = a.z }, 11, lim({ velocidad = 32 })), "ok")
end)

t:prueba("caer del muelle al agua usa la caida en el aire", function()
	local muelle = { x = -20, y = Mapa.Y_SUPERFICIE + 4, z = -110 }
	local agua = { x = -20, y = Mapa.Y_SUPERFICIE - 10, z = -110 }
	t:igual(Movimiento.revisar(muelle, 10, agua, 10.2, lim()), "ok")
	-- la misma bajada de 14 studs en 0,2 s, toda bajo el agua, no
	local a, b = enM(0, 20, 0), enM(0, 27, 0)
	t:igual(Movimiento.revisar(a, 10, b, 10.2, lim()), "lejos")
end)

t:prueba("tiron de 2 s y despues la posicion esperada pasa", function()
	local a = enM(0, 20, 0)
	-- el cliente no reporto nada durante 2 s y aparece donde llego nadando a 16 studs/s
	t:igual(Movimiento.revisar(a, 10, { x = a.x + 30, y = a.y, z = a.z }, 12, lim()), "ok")
	-- pero no mas lejos de lo que permite ese tiempo
	t:igual(Movimiento.revisar(a, 10, { x = a.x + 60, y = a.y, z = a.z }, 12, lim()), "lejos")
end)

t:prueba("pasar la compuerta sin el jefe no; con el jefe si", function()
	local a = enM(0, 99, 0)
	local b = enM(0, 105, 0)
	local sin = Movimiento.limite({}, ZONAS)
	local con = Movimiento.limite({ cangrejo = true }, ZONAS)
	t:igual(Movimiento.revisar(a, 10, b, 11, lim({ limite = sin })), "compuerta")
	t:igual(Movimiento.revisar(a, 10, b, 11, lim({ limite = con })), "ok")
	-- el margen de 2 m cubre el borde de la placa
	t:igual(Movimiento.revisar(a, 10, enM(0, 101.5, 0), 11, lim({ limite = sin })), "ok")
	-- teletransporte directo al fondo: no
	t:igual(Movimiento.revisar(a, 10, enM(0, 500, 0), 10.2, lim({ limite = con })), "compuerta")
end)

t:prueba("NaN, infinitos y fuera del mundo: invalida", function()
	local a = enM(0, 20, 0)
	local nan = 0 / 0
	t:igual(Movimiento.revisar(a, 10, { x = nan, y = a.y, z = 0 }, 11, lim()), "invalida")
	t:igual(Movimiento.revisar(a, 10, { x = 0, y = math.huge, z = 0 }, 11, lim()), "invalida")
	t:igual(Movimiento.revisar(a, 10, { x = 0, y = -10, z = 0 }, 11, lim()), "invalida")
	t:igual(Movimiento.revisar(a, 10, { x = 5000, y = a.y, z = 0 }, 11, lim()), "invalida")
	t:igual(Movimiento.revisar(a, 10, nil, 11, lim()), "invalida")
	t:igual(Movimiento.revisar(a, nan, a, 11, lim()), "invalida")
	t:igual(Movimiento.revisar(a, 10, "x", 11, lim()), "invalida")
end)

t:prueba("quedarse quieto y tiempo hacia atras no rompen", function()
	local a = enM(0, 20, 0)
	t:igual(Movimiento.revisar(a, 10, a, 10, lim()), "ok")
	t:igual(Movimiento.revisar(a, 10, { x = a.x + 3, y = a.y, z = a.z }, 9, lim()), "ok")
	t:igual(Movimiento.revisar(a, 10, { x = a.x + 30, y = a.y, z = a.z }, 9, lim()), "lejos")
end)

-- Nada `seg` segundos en horizontal, en ticks de 0,2 s, a `factor` veces la velocidad (16 studs/s).
-- Devuelve el primer tiempo en que vigilar no dio "ok", o nil.
local function nadar(factor, seg)
	local v = { pos = enM(0, 20, 0), t = 0 }
	local paso, n = 0.2, math.floor(seg / 0.2 + 0.5)
	for i = 1, n do
		local ahora = i * paso
		local pos = { x = 16 * factor * ahora, y = v.pos.y, z = 0 }
		if Movimiento.vigilar(v, pos, ahora, lim(), 2) ~= "ok" then
			return ahora
		end
	end
	return nil
end

t:prueba("vigilar (R1): speed hack sostenido x2 se corrige; x1,2 y la velocidad normal no", function()
	t:verdadero(nadar(2, 10) ~= nil)
	t:igual(nadar(1.2, 10), nil)
	t:igual(nadar(1, 10), nil)
	-- antes del ancla, x3,2 entraba tick a tick
	t:verdadero(nadar(3.2, 10) ~= nil)
end)

t:prueba("vigilar: un tiron de red de 2 s sigue entrando y lo rechazado no avanza", function()
	local v = { pos = enM(0, 20, 0), t = 0 }
	t:igual(Movimiento.vigilar(v, { x = 30, y = v.pos.y, z = 0 }, 2, lim(), 2), "ok")
	local antes = v.pos
	t:igual(Movimiento.vigilar(v, { x = 230, y = antes.y, z = 0 }, 2.2, lim(), 2), "lejos")
	t:igual(v.pos, antes)
	t:igual(v.t, 2)
end)

t:prueba("muelle (P2): el aviso suelta una vez, y el tope de una aparicion vieja no suelta la nueva", function()
	local tabla = {}
	t:igual(Muelle.sacar(tabla, "ana", nil), nil) -- aviso sin nada sujeto (abuso): nada
	local a = Muelle.poner(tabla, "ana", { n = 1 })
	t:igual(Muelle.sacar(tabla, "ana", nil), a) -- aviso del cliente
	t:igual(Muelle.sacar(tabla, "ana", nil), nil) -- aviso repetido
	t:igual(Muelle.sacar(tabla, "ana", a), nil) -- el tope despues del aviso
	local b = Muelle.poner(tabla, "ana", { n = 2 })
	local c = Muelle.poner(tabla, "ana", { n = 3 }) -- reaparecio antes del tope de b
	t:igual(Muelle.sacar(tabla, "ana", b), nil)
	t:igual(tabla.ana, c)
	t:igual(Muelle.sacar(tabla, "ana", c), c) -- su propio tope
	t:verdadero(Muelle.TOPE_SEG > 0 and Muelle.TOPE_SEG <= 15)
end)

-- P2: la secuencia que se vio en Studio. En CharacterAdded el personaje esta en Y = 0 (el fondo) y Buzo lo fija;
-- despues el servidor lo ubica en el muelle, anclado, y lo suelta al llegar el aviso del cliente.
local function aparicion(delServidorAnclado)
	local L = lim({ limite = math.huge })
	local muelle = { x = Mapa.SPAWN.x, y = Mapa.SPAWN.y + 1, z = Mapa.SPAWN.z }
	local v = Movimiento.fijado({ x = 0, y = 0, z = 0 }, 0, 1) -- Buzo.alTeletransportar al aparecer
	local resultados = {}
	for i = 1, 15 do
		local ahora = i * 0.2
		local anclado = ahora <= 1.4
		local pos = if anclado then muelle else { x = muelle.x + (ahora - 1.4) * 4, y = muelle.y, z = muelle.z }
		local fase = Movimiento.fase(v, ahora, delServidorAnclado and anclado)
		if fase == "fijar" then
			v = Movimiento.fijado(pos, ahora, 1)
		elseif fase == "vigilar" then
			local r = Movimiento.vigilar(v, pos, ahora, L, 2)
			table.insert(resultados, r)
			if r ~= "ok" then
				return r, v
			end
		end
	end
	return "ok", v, resultados
end

t:prueba("aparecer (P2): sin fijar lo anclado, el muelle parece un teletransporte y vuelve al fondo", function()
	local r, v = aparicion(false)
	t:igual(r, "lejos")
	t:igual(v.pos.y, 0) -- Bucle.devolver lo mandaria aca: el fondo del mar
end)

t:prueba("aparecer (P2): anclado o recien aparecido se fija, y al soltarlo sigue en el muelle", function()
	local r, v, resultados = aparicion(true)
	t:igual(r, "ok")
	t:verdadero(#resultados >= 5) -- vigilo despues de la pausa
	t:verdadero(math.abs(v.pos.y - (Mapa.SPAWN.y + 1)) < 0.01)
	t:igual(Movimiento.fase(nil, 5, false), "fijar")
	t:igual(Movimiento.fase(Movimiento.fijado({ x = 0, y = 0, z = 0 }, 5, 1), 5.5, false), "pausa")
	t:igual(Movimiento.fase(Movimiento.fijado({ x = 0, y = 0, z = 0 }, 5, 1), 6.2, false), "vigilar")
	t:igual(Movimiento.fase(Movimiento.fijado({ x = 0, y = 0, z = 0 }, 5, 1), 6.2, true), "fijar")
end)

-- C61, S14: en tierra (por encima de la cubierta) el tope horizontal es velocidadTierra; en el agua no.
local TIERRA = 25.6 -- 1,6 x 16
local function enMuelle(x, z)
	return { x = x, y = Mapa.CUBIERTA + 3, z = z }
end

t:prueba("tierra (C61): caminar a velocidadTierra pasa; al doble no", function()
	local a = enMuelle(0, 0)
	local L = lim({ velocidadTierra = TIERRA, limite = math.huge })
	t:igual(Movimiento.revisar(a, 10, enMuelle(TIERRA, 0), 11, L), "ok")
	t:igual(Movimiento.revisar(a, 10, enMuelle(TIERRA * 3, 0), 13, L), "ok")
	t:igual(Movimiento.revisar(a, 10, enMuelle(TIERRA * 2, 0), 11, L), "lejos")
	t:igual(Movimiento.revisar(a, 10, enMuelle(TIERRA * 6, 0), 13, L), "lejos")
end)

t:prueba("tierra (S14): sin velocidadTierra queda la velocidad normal; en el agua velocidadTierra no abre nada", function()
	local a = enMuelle(0, 0)
	-- 3 s a velocidadTierra: con el tope de la v2 (16) no pasa
	t:igual(Movimiento.revisar(a, 10, enMuelle(TIERRA * 3, 0), 13, lim({ limite = math.huge })), "lejos")
	-- en el agua, 3 s a velocidadTierra tampoco
	local b = enM(0, 20, 0)
	local L = lim({ velocidadTierra = TIERRA })
	t:igual(Movimiento.revisar(b, 10, { x = TIERRA * 3, y = b.y, z = 0 }, 13, L), "lejos")
	t:igual(Movimiento.revisar(b, 10, { x = 16 * 3, y = b.y, z = 0 }, 13, L), "ok")
	-- con las dos puntas bajo el agua, vigilar tampoco deja pasar velocidadTierra
	local v = { pos = enM(0, 20, 0), t = 0 }
	local malo = false
	for i = 1, 15 do
		local ahora = i * 0.2
		if Movimiento.vigilar(v, { x = TIERRA * ahora, y = v.pos.y, z = 0 }, ahora, L, 2) ~= "ok" then
			malo = true
			break
		end
	end
	t:verdadero(malo)
end)

t:prueba("tierra (R2): 1,7 s a velocidadTierra por la cubierta y caer al agua da ok (basta una punta en tierra)", function()
	local L = lim({ velocidadTierra = TIERRA })
	local v = { pos = enMuelle(0, 0), t = 0 }
	for i = 1, 8 do
		local ahora = i * 0.2
		t:igual(Movimiento.vigilar(v, enMuelle(TIERRA * ahora, 0), ahora, L, 2), "ok")
	end
	local ahora = 1.7
	t:igual(Movimiento.vigilar(v, { x = TIERRA * ahora, y = Mapa.Y_SUPERFICIE - 5, z = 0 }, ahora, L, 2), "ok")
end)

t:prueba("bajar con Down (S14): no pasa de velocidad, ni con velocidadTierra", function()
	local a = enM(0, 20, 0)
	local L = lim({ velocidadTierra = TIERRA })
	t:igual(Movimiento.revisar(a, 10, { x = a.x, y = a.y - 16 * 3, z = a.z }, 13, L), "ok")
	t:igual(Movimiento.revisar(a, 10, { x = a.x, y = a.y - TIERRA * 3, z = a.z }, 13, L), "lejos")
end)

t:prueba("el mundo cubre los limites invisibles", function()
	t:verdadero(Movimiento.MUNDO.xz >= (Mapa.LIMITE_MEDIO or 400) + 60)
end)

t:fin()
