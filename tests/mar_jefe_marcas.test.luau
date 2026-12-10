--!nonstrict
-- Las marcas de los ataques del jefe: alcance, circulos de la lluvia y que se esquivan nadando derecho (C56).
local Marco = require("./Marco")
local Jefe = require("../src/ReplicatedStorage/Compartido/Buceo/Jefe")
local DatosJefes = require("../src/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")
local Mapa = require("../src/ReplicatedStorage/Compartido/Mapa")
local JC = require("./JefesContrato")
local t = Marco.nuevo("mar_jefe_marcas")

local CONTRATO, jefe = JC.CONTRATO, JC.jefe
local CANGREJO = CONTRATO.cangrejo
local CENTRO = { x = 0, y = 1130, z = 0 }
local LEJOS = { x = 60, y = 1130, z = 0 }
local function azarFijo(v)
	return function()
		return v
	end
end
local function mas(p, dx, dy, dz)
	return { x = p.x + dx, y = p.y + dy, z = p.z + dz }
end
local function dist(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end
local function distH(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

t:prueba("quieto lo alcanza, a radio + 1 no", function()
	local obj = { x = 30, y = 1130, z = 10 }
	local area = CANGREJO.ataques[1]
	t:verdadero(Jefe.alcanza(area, CENTRO, obj, obj))
	t:verdadero(not Jefe.alcanza(area, CENTRO, obj, mas(obj, 0, 0, area.radio + 1)))
	local emb = CANGREJO.ataques[2]
	t:verdadero(Jefe.alcanza(emb, CENTRO, obj, obj))
	t:verdadero(not Jefe.alcanza(emb, CENTRO, obj, mas(obj, 0, emb.radio + 1, 0)))
	local pulso = CONTRATO.anguila.ataques[2]
	t:verdadero(Jefe.alcanza(pulso, CENTRO, CENTRO, mas(CENTRO, pulso.radio - 1, 0, 0)))
	t:verdadero(not Jefe.alcanza(pulso, CENTRO, CENTRO, mas(CENTRO, pulso.radio + 1, 0, 0)))
	local lluvia = CANGREJO.ataques[3]
	for semilla = 1, 30 do
		t:verdadero(Jefe.alcanza(lluvia, CENTRO, obj, obj, semilla))
		t:verdadero(not Jefe.alcanza(lluvia, CENTRO, obj, mas(obj, 0, lluvia.radio + 1, 0), semilla))
	end
end)

t:prueba("puntosLluvia: determinista, cantidad, separados y dentro del ring", function()
	local objetivos = {
		CENTRO, LEJOS, { x = 0, y = 1120, z = -68 }, { x = 49, y = 1140, z = 49 }, { x = -25, y = 1130, z = 12 },
	}
	for _, def in CONTRATO do
		for _, at in ipairs(def.ataques) do
			if at.tipo == "lluvia" then
				for _, obj in objetivos do
					for semilla = 1, 200 do
						local p = Jefe.puntosLluvia(obj, CENTRO, at, semilla * 7919)
						t:igual(p, Jefe.puntosLluvia(obj, CENTRO, at, semilla * 7919), "determinista")
						t:igual(#p, at.cantidad)
						t:igual(p[1], obj, "el primero es el objetivo")
						for i = 2, #p do
							t:verdadero(dist(p[i], p[1]) >= 3 * at.radio, "a >= 3 x radio del objetivo")
							t:verdadero(distH(p[i], CENTRO) <= Mapa.ANILLO_RADIO - at.radio + 1e-6, "dentro del ring")
						end
					end
				end
			end
		end
	end
	local at = CANGREJO.ataques[3]
	local a = Jefe.puntosLluvia(LEJOS, CENTRO, at, 1)
	local b = Jefe.puntosLluvia(LEJOS, CENTRO, at, 2)
	t:verdadero(a[2].x ~= b[2].x or a[2].z ~= b[2].z, "otra semilla, otros circulos")
	t:igual(Jefe.puntosLluvia(nil, CENTRO, at, 1), {})
	t:igual(#Jefe.puntosLluvia(LEJOS, CENTRO, { tipo = "lluvia", radio = 10, cantidad = 1000, aviso = 2 }, 1), 8, "con tope")
	t:igual(#Jefe.puntosLluvia(LEJOS, CENTRO, at, 0 / 0), 3, "semilla rara: igual responde")
end)

t:prueba("lluvia: golpea en cualquiera de sus circulos", function()
	local def = jefe("ll", 100, 14, { CANGREJO.ataques[3] })
	local j = Jefe.nuevo(def, CENTRO)
	local pos = { [1] = LEJOS, [2] = CENTRO, [3] = mas(LEJOS, 0, 25, 0) }
	Jefe.paso(j, def, 0, { 1 }, pos, azarFijo(0))
	Jefe.paso(j, def, 2, { 1 }, pos, azarFijo(0))
	t:igual(j.fase, "aviso")
	local puntos = Jefe.puntosLluvia(j.objetivo, CENTRO, def.ataques[1], j.semilla)
	pos[2] = puntos[2]
	local ev = Jefe.paso(j, def, j.faseFin, { 1, 2, 3 }, pos, azarFijo(0))
	local golpeados = {}
	for _, e in ipairs(ev) do
		if e.tipo == "golpe" then
			golpeados[e.userId] = true
		end
	end
	t:verdadero(golpeados[1], "el del objetivo")
	t:verdadero(golpeados[2], "el del segundo circulo")
	t:verdadero(not golpeados[3], "el de arriba, fuera de los circulos")
end)

-- C56: con el nado tosco (SALIDA) y saliendo derecho, cada ataque se esquiva desde su peor lugar.
local function direccionesH()
	local d = {}
	for k = 0, 7 do
		local a = k * math.pi / 4
		d[#d + 1] = { x = math.cos(a), y = 0, z = math.sin(a) }
	end
	return d
end
local function escapan(at, objetivo, semilla, inicio, dirs, recorrido)
	local n = 0
	for _, d in dirs do
		local fin = mas(inicio, d.x * recorrido, d.y * recorrido, d.z * recorrido)
		if not Jefe.alcanza(at, CENTRO, objetivo, fin, semilla) then
			n += 1
		end
	end
	return n
end
local function revisarEsquive(def, nombre)
	local medio = (def.tamano or 10) / 2
	for _, at in ipairs(def.ataques) do
		local rec = (at.aviso - Jefe.SALIDA.reaccion) * Jefe.SALIDA.velocidad
		local que = nombre .. "/" .. at.id
		t:verdadero(rec > 0, que .. ": aviso mas largo que la reaccion")
		if at.tipo == "area" then
			for _, obj in { LEJOS, mas(CENTRO, 0, 0, -30), mas(CENTRO, 20, 10, 20) } do
				t:verdadero(Jefe.alcanza(at, CENTRO, obj, obj), que .. ": quieto le pega")
				local n = escapan(at, obj, 1, obj, direccionesH(), rec)
				t:verdadero(n >= 6, que .. ": escapa en " .. n .. " de 8")
			end
		elseif at.tipo == "embestida" then
			local obj = mas(CENTRO, 50, 0, 0)
			-- de costado: las 8 direcciones del plano perpendicular al eje (x)
			local dirs = {}
			for k = 0, 7 do
				local a = k * math.pi / 4
				dirs[#dirs + 1] = { x = 0, y = math.cos(a), z = math.sin(a) }
			end
			for _, inicio in { obj, mas(CENTRO, 25, 0, 0), mas(CENTRO, medio + 1, 0, 0) } do
				t:verdadero(Jefe.alcanza(at, CENTRO, obj, inicio), que .. ": en el eje le pega")
				local n = escapan(at, obj, 1, inicio, dirs, rec)
				t:verdadero(n >= 6, que .. ": escapa en " .. n .. " de 8")
			end
		elseif at.tipo == "pulso" then
			-- al lado del jefe, alejandose de el
			local n = 0
			for _, d in direccionesH() do
				local inicio = mas(CENTRO, d.x * (medio + 0.5), 0, d.z * (medio + 0.5))
				t:verdadero(Jefe.alcanza(at, CENTRO, CENTRO, inicio), que .. ": al lado del jefe le pega")
				local fin = mas(inicio, d.x * rec, 0, d.z * rec)
				if not Jefe.alcanza(at, CENTRO, CENTRO, fin) then
					n += 1
				end
			end
			t:verdadero(n >= 6, que .. ": escapa en " .. n .. " de 8")
		elseif at.tipo == "lluvia" then
			for _, obj in { LEJOS, CENTRO, mas(CENTRO, -40, 0, 40), { x = 0, y = 1130, z = 69 } } do
				for semilla = 1, 100 do
					local s = semilla * 104729
					local n = escapan(at, obj, s, obj, direccionesH(), rec)
					t:verdadero(n >= 6, que .. ": escapa en " .. n .. " de 8 (semilla " .. s .. ")")
				end
			end
		else
			t:verdadero(false, que .. ": tipo desconocido " .. tostring(at.tipo))
		end
	end
end

t:prueba("esquivar en linea recta: timings del contrato", function()
	for nombre, def in CONTRATO do
		revisarEsquive(def, nombre)
	end
end)

t:prueba("esquivar en linea recta: Datos/Jefes reales", function()
	for _, def in DatosJefes.LISTA do
		revisarEsquive(def, def.id)
	end
end)

t:prueba("Datos/Jefes respeta los timings del contrato", function()
	for _, def in DatosJefes.LISTA do
		local c = CONTRATO[def.id]
		t:verdadero(c ~= nil, "jefe " .. def.id)
		if c then
			t:igual(#def.ataques, #c.ataques, def.id .. ": cantidad de ataques")
			for i, at in ipairs(c.ataques) do
				local d = def.ataques[i] or {}
				for _, campo in { "id", "tipo", "aviso", "duracion", "pausa", "radio", "cantidad" } do
					t:igual(d[campo], at[campo], def.id .. "/" .. at.id .. "." .. campo)
				end
				t:igual(d.expuesto, nil, def.id .. "/" .. at.id .. ": sin expuesto")
			end
		end
	end
end)

t:fin()
