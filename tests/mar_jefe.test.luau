--!nonstrict
local Marco = require("./Marco")
local Jefe = require("../src/ReplicatedStorage/Compartido/Buceo/Jefe")
local Consejo = require("../src/ReplicatedStorage/Compartido/Buceo/Consejo")
local Estado = require("../src/ReplicatedStorage/Compartido/Estado")
local t = Marco.nuevo("mar_jefe")
-- El ciclo del jefe, golpes, arpon (S9), victoria y reinicio. Las marcas de los ataques: mar_jefe_marcas.

local JC = require("./JefesContrato")
local CONTRATO, jefe = JC.CONTRATO, JC.jefe
local CANGREJO, PULPO = CONTRATO.cangrejo, CONTRATO.pulpo
local CENTRO = { x = 0, y = 1130, z = 0 }
local LEJOS = { x = 60, y = 1130, z = 0 }
local function azarFijo(v)
	return function()
		return v
	end
end
local function azarSecuencia(lista)
	local i = 0
	return function()
		i = i % #lista + 1
		return lista[i]
	end
end
local function cuenta(eventos, tipo)
	local n = 0
	for _, e in ipairs(eventos) do
		if e.tipo == tipo then
			n += 1
		end
	end
	return n
end
local function buscar(eventos, tipo)
	for _, e in ipairs(eventos) do
		if e.tipo == tipo then
			return e
		end
	end
	return nil
end
local EQUIPO = { danio = 10, cadencia = 0.5, alcanceArpon = 30 }

-- Avanza hasta la fase `fase` con un jugador en `pos`. Devuelve el tiempo actual.
local function hasta(j, def, fase, pos, azar)
	local posiciones = { [1] = pos }
	local ahora = 0
	for _ = 1, 400 do
		Jefe.paso(j, def, ahora, { 1 }, posiciones, azar or azarFijo(0))
		if j.fase == fase then
			return ahora
		end
		ahora += 0.05
	end
	error("nunca llego a " .. fase)
end

t:prueba("vida escalada", function()
	t:igual(Jefe.vidaMax(CANGREJO, 1), 100)
	t:igual(Jefe.vidaMax(CANGREJO, 2), 150)
	t:igual(Jefe.vidaMax(CANGREJO, 3), 200)
	t:igual(Jefe.vidaMax(CANGREJO, 0), 100)
end)

t:prueba("ciclo sin expuesto con reloj inyectado", function()
	local j = Jefe.nuevo(CANGREJO, CENTRO)
	local pos = { [1] = LEJOS }
	t:igual(j.fase, "espera")
	Jefe.paso(j, CANGREJO, 0, { 1 }, pos, azarFijo(0))
	t:igual(j.fase, "espera", "gracia al entrar")
	t:cerca(j.faseFin, Jefe.ESPERA_INICIAL, 1e-9)
	local ev = Jefe.paso(j, CANGREJO, 2, { 1 }, pos, azarFijo(0))
	t:igual(j.fase, "aviso")
	local aviso = buscar(ev, "aviso")
	t:igual(aviso.ataque, "golpe")
	t:igual(aviso.objetivo, LEJOS, "el area apunta a donde estaba el jugador")
	t:cerca(j.faseFin, 2 + 2.2, 1e-9)
	Jefe.paso(j, CANGREJO, 3, { 1 }, pos, azarFijo(0))
	t:igual(j.fase, "aviso", "el dano no llega antes de terminar el aviso")
	local fin = j.faseFin
	ev = Jefe.paso(j, CANGREJO, fin, { 1 }, pos, azarFijo(0))
	t:igual(j.fase, "ataque")
	t:igual(cuenta(ev, "golpe"), 1, "se quedo quieto: lo alcanza")
	t:igual(buscar(ev, "golpe").danio, 0.15)
	t:cerca(j.faseFin, fin + 0.5, 1e-9)
	ev = Jefe.paso(j, CANGREJO, j.faseFin, { 1 }, pos, azarFijo(0))
	t:igual(j.fase, "espera", "despues del ataque, la pausa (sin expuesto)")
	t:igual(#ev, 0)
	ev = Jefe.paso(j, CANGREJO, j.faseFin, { 1 }, pos, azarFijo(0))
	t:igual(j.fase, "aviso")
	t:igual(buscar(ev, "aviso").ataque, "embestida", "no repite el mismo ataque")
end)

t:prueba("nunca hay fase ni evento expuesto", function()
	local j = Jefe.nuevo(PULPO, CENTRO)
	local azar = azarSecuencia({ 0.1, 0.7, 0.4, 0.9 })
	for k = 0, 2000 do
		local ev = Jefe.paso(j, PULPO, k * 0.05, { 1 }, { [1] = LEJOS }, azar)
		t:verdadero(j.fase == "espera" or j.fase == "aviso" or j.fase == "ataque", "fase " .. tostring(j.fase))
		t:igual(cuenta(ev, "expuesto"), 0)
	end
end)

t:prueba("un ataque cada aviso + duracion + pausa", function()
	for _, at in ipairs(CANGREJO.ataques) do
		local def = jefe("uno", 100, 14, { at })
		local j = Jefe.nuevo(def, CENTRO)
		local tiempos = {}
		for k = 0, 1200 do
			local ahora = k * 0.01
			if buscar(Jefe.paso(j, def, ahora, { 1 }, { [1] = LEJOS }, azarFijo(0)), "aviso") then
				tiempos[#tiempos + 1] = ahora
			end
		end
		t:verdadero(#tiempos >= 2, "al menos dos avisos")
		local periodo = at.aviso + at.duracion + at.pausa
		for i = 2, #tiempos do
			t:cerca(tiempos[i] - tiempos[i - 1], periodo, 0.03)
		end
	end
end)

t:prueba("objetivo = posicion del jugador al empezar el aviso, y semilla nueva", function()
	local j = Jefe.nuevo(CANGREJO, CENTRO)
	local p = { [1] = { x = 20, y = 1135, z = -10 } }
	Jefe.paso(j, CANGREJO, 0, { 1 }, p, azarFijo(0.3))
	local ev = Jefe.paso(j, CANGREJO, 2, { 1 }, p, azarFijo(0.3))
	local aviso = buscar(ev, "aviso")
	t:igual(aviso.objetivo, { x = 20, y = 1135, z = -10 })
	t:verdadero(aviso.semilla >= 1 and aviso.semilla % 1 == 0, "semilla entera >= 1")
	t:igual(aviso.semilla, j.semilla)
	p[1] = { x = -40, y = 1130, z = 0 } -- se mueve: el objetivo no lo sigue
	Jefe.paso(j, CANGREJO, 3, { 1 }, p, azarFijo(0.3))
	t:igual(j.objetivo, { x = 20, y = 1135, z = -10 })
	-- semillas de avisos seguidos con otro azar
	local j2 = Jefe.nuevo(CANGREJO, CENTRO)
	local semillas = {}
	local azar = azarSecuencia({ 0.2, 0.5, 0.11, 0.83, 0.37 })
	for k = 0, 600 do
		local a = buscar(Jefe.paso(j2, CANGREJO, k * 0.05, { 1 }, { [1] = LEJOS }, azar), "aviso")
		if a then
			semillas[#semillas + 1] = a.semilla
		end
	end
	local distintas = 0
	for i = 2, #semillas do
		if semillas[i] ~= semillas[i - 1] then
			distintas += 1
		end
	end
	t:verdadero(distintas >= 1, "la semilla cambia entre avisos")
	-- el pulso apunta al centro del jefe
	local def = jefe("p", 100, 20, { CONTRATO.anguila.ataques[2] })
	local j3 = Jefe.nuevo(def, CENTRO)
	Jefe.paso(j3, def, 0, { 1 }, { [1] = LEJOS }, azarFijo(0))
	Jefe.paso(j3, def, 2, { 1 }, { [1] = LEJOS }, azarFijo(0))
	t:igual(j3.objetivo, CENTRO)
end)

t:prueba("nunca el mismo ataque dos veces seguidas (4 ataques)", function()
	for _, v in ipairs({ 0, 0.5, 0.99 }) do
		local j = Jefe.nuevo(PULPO, CENTRO)
		local anterior = nil
		for k = 0, 600 do
			local a = buscar(Jefe.paso(j, PULPO, k * 0.2, { 1 }, { [1] = LEJOS }, azarFijo(v)), "aviso")
			if a then
				t:verdadero(a.ataque ~= anterior, "repitio " .. a.ataque)
				anterior = a.ataque
			end
		end
	end
end)

t:prueba("golpear en cualquier fase", function()
	local j = Jefe.nuevo(CANGREJO, CENTRO)
	Jefe.paso(j, CANGREJO, 0, { 1 }, { [1] = LEJOS }, azarFijo(0))
	t:igual(Jefe.golpear(j, CANGREJO, 1, 10, 0), 10, "en espera")
	local ahora = hasta(j, CANGREJO, "aviso", LEJOS)
	t:igual(Jefe.golpear(j, CANGREJO, 1, 10, ahora), 10, "en aviso")
	ahora = hasta(j, CANGREJO, "ataque", LEJOS)
	t:igual(Jefe.golpear(j, CANGREJO, 1, 10, ahora), 10, "en ataque")
	t:igual(j.vida, 70)
	t:igual(Jefe.golpear(j, CANGREJO, 1, 0 / 0, 5), 0, "NaN")
	t:igual(Jefe.golpear(j, CANGREJO, 1, -5, 5), 0, "negativo")
	t:igual(Jefe.golpear(j, CANGREJO, 1, math.huge, 5), 0, "infinito")
	t:igual(Jefe.golpear(j, CANGREJO, 1, 1000, 5), 70, "no baja de 0")
	t:igual(Jefe.golpear(j, CANGREJO, 1, 10, 5), 0, "muerto")
end)

t:prueba("arponazo en cualquier fase, con cadencia y alcance", function()
	local j = Jefe.nuevo(PULPO, CENTRO)
	local ahora = 0
	local vistas = {}
	for k = 0, 400 do
		ahora = k * 0.05
		Jefe.paso(j, PULPO, ahora, { 1 }, { [1] = LEJOS }, azarFijo(0))
		if Jefe.arponazo(j, PULPO, 1, EQUIPO, 20, ahora) > 0 then
			vistas[j.fase] = true
		end
	end
	t:verdadero(vistas.espera and vistas.aviso and vistas.ataque, "pego en espera, aviso y ataque")
	local j2 = Jefe.nuevo(CANGREJO, CENTRO)
	t:igual(Jefe.arponazo(j2, CANGREJO, 1, EQUIPO, 31, 0), 0, "fuera de alcance")
	t:igual(Jefe.arponazo(j2, CANGREJO, 1, EQUIPO, 0 / 0, 0), 0, "distancia NaN")
	t:igual(Jefe.arponazo(j2, CANGREJO, 1, EQUIPO, -1, 0), 0, "distancia negativa")
	t:igual(Jefe.arponazo(j2, CANGREJO, 1, EQUIPO, 20, 0), 10)
	t:igual(Jefe.arponazo(j2, CANGREJO, 1, EQUIPO, 20, 0.2), 0, "antes de la cadencia")
	t:igual(Jefe.arponazo(j2, CANGREJO, 1, EQUIPO, 20, 0.5), 10)
	t:igual(Jefe.arponazo(j2, CANGREJO, 2, EQUIPO, 20, 0.5), 10, "la cadencia es por jugador")
	t:igual(Jefe.arponazo(j2, CANGREJO, 3, { danio = 10, cadencia = 0, alcanceArpon = 30 }, 1, 1), 0, "cadencia 0")
	t:igual(Jefe.arponazo(j2, CANGREJO, 3, nil, 1, 1), 0, "sin equipo")
end)

t:prueba("rafaga de 100 arponazos en 1 s: no pasa de lo permitido", function()
	local j = Jefe.nuevo(PULPO, CENTRO)
	local total = 0
	for i = 0, 99 do
		total += Jefe.arponazo(j, PULPO, 1, EQUIPO, 10, 5 + i * 0.01)
	end
	local permitidos = math.floor((1 + Jefe.TOLERANCIA_ARPON) / EQUIPO.cadencia) + 1
	t:verdadero(total <= EQUIPO.danio * permitidos, "dano " .. total .. " > " .. EQUIPO.danio * permitidos)
	t:verdadero(total >= EQUIPO.danio, "al menos el primero")
end)

t:prueba("arponazos sostenidos: el promedio no supera danio / cadencia", function()
	local j = Jefe.nuevo(PULPO, CENTRO)
	local total = 0
	for i = 0, 999 do
		total += Jefe.arponazo(j, PULPO, 1, EQUIPO, 10, i * 0.02) -- 50 por segundo, 20 s
	end
	t:verdadero(total <= EQUIPO.danio * (20 / EQUIPO.cadencia + 1), "dano " .. total)
end)

t:prueba("vencidos no participan: el que no esta en la lista no recibe golpes", function()
	local j = Jefe.nuevo(CANGREJO, CENTRO)
	local pos = { [1] = LEJOS, [2] = LEJOS }
	Jefe.paso(j, CANGREJO, 0, { 1 }, pos, azarFijo(0))
	Jefe.paso(j, CANGREJO, 2, { 1 }, pos, azarFijo(0))
	local ev = Jefe.paso(j, CANGREJO, j.faseFin, { 1 }, pos, azarFijo(0))
	t:igual(cuenta(ev, "golpe"), 1)
	t:igual(buscar(ev, "golpe").userId, 1)
end)

t:prueba("mas gente: mas vida, conservando la fraccion", function()
	local j = Jefe.nuevo(CANGREJO, CENTRO)
	Jefe.paso(j, CANGREJO, 0, { 1 }, { [1] = LEJOS }, azarFijo(0))
	Jefe.golpear(j, CANGREJO, 1, 50, 0)
	Jefe.paso(j, CANGREJO, 0.1, { 1, 2 }, { [1] = LEJOS, [2] = LEJOS }, azarFijo(0))
	t:igual(j.vidaMax, 150)
	t:cerca(j.vida, 75, 1e-9)
	Jefe.paso(j, CANGREJO, 0.2, { 1 }, { [1] = LEJOS }, azarFijo(0))
	t:igual(j.vidaMax, 100)
	t:cerca(j.vida, 50, 1e-9)
end)

t:prueba("victoria: ganan los que pegaron o aguantaron 5 s", function()
	local j = Jefe.nuevo(CANGREJO, CENTRO)
	local pos = { [1] = LEJOS, [2] = LEJOS, [3] = LEJOS }
	local ahora = 0
	while ahora < 6 do -- 2 aguanta todo; 3 entra recien al final
		Jefe.paso(j, CANGREJO, ahora, { 1, 2 }, pos, azarFijo(0))
		ahora += 0.1
	end
	Jefe.paso(j, CANGREJO, ahora, { 1, 2, 3 }, pos, azarFijo(0))
	t:verdadero(Jefe.golpear(j, CANGREJO, 1, 1000, ahora) > 0)
	local ev = Jefe.paso(j, CANGREJO, ahora + 0.1, { 1, 2, 3 }, pos, azarFijo(0))
	local v = buscar(ev, "vencido")
	t:verdadero(v ~= nil, "evento vencido")
	t:igual(v.ganadores, { 1, 2 })
	t:igual(j.vida, j.vidaMax, "vuelve a vida llena")
	t:igual(j.vidaMax, 100)
	t:igual(j.fase, "espera")
end)

t:prueba("reinicio sin gente durante 10 s", function()
	local j = Jefe.nuevo(CANGREJO, CENTRO)
	local ahora = hasta(j, CANGREJO, "aviso", LEJOS)
	Jefe.golpear(j, CANGREJO, 1, 40, ahora)
	local reinicios = 0
	for k = 1, 60 do
		local ev = Jefe.paso(j, CANGREJO, ahora + k * 0.2, {}, {}, azarFijo(0))
		reinicios += cuenta(ev, "reinicio")
		if k * 0.2 < 9.9 then
			t:igual(j.vida, 60, "todavia no")
		end
	end
	t:igual(reinicios, 1, "un solo evento")
	t:igual(j.vida, 100)
	t:igual(j.fase, "espera")
end)

t:prueba("sin gente no ataca", function()
	local j = Jefe.nuevo(CANGREJO, CENTRO)
	for k = 0, 100 do
		t:igual(#Jefe.paso(j, CANGREJO, k * 0.2, {}, {}, azarFijo(0)), 0)
	end
	t:igual(j.fase, "espera")
end)

t:prueba("tesoros cada `cada` s mientras hay pelea", function()
	local j = Jefe.nuevo(CANGREJO, CENTRO)
	local tesoros = 0
	for k = 0, 300 do -- 30 s
		tesoros += cuenta(Jefe.paso(j, CANGREJO, k * 0.1, { 1 }, { [1] = { x = 60, y = 1130, z = 60 } }, azarFijo(0)), "tesoro")
	end
	t:igual(tesoros, 2) -- a los 12 y a los 24 s
end)

t:prueba("formas: area", function()
	local at = CANGREJO.ataques[1] -- radio 14
	local obj = { x = 20, y = 1130, z = 0 }
	t:verdadero(Jefe.alcanza(at, CENTRO, obj, { x = 30, y = 1130, z = 5 }))
	t:verdadero(not Jefe.alcanza(at, CENTRO, obj, { x = 40, y = 1130, z = 0 }))
	t:verdadero(not Jefe.alcanza(at, CENTRO, obj, CENTRO), "el area no es alrededor del jefe")
end)

t:prueba("formas: embestida (capsula del jefe al objetivo)", function()
	local at = CANGREJO.ataques[2] -- radio 8
	local obj = { x = 50, y = 1130, z = 0 }
	t:verdadero(Jefe.alcanza(at, CENTRO, obj, { x = 25, y = 1130, z = 7 }), "en el medio")
	t:verdadero(Jefe.alcanza(at, CENTRO, obj, { x = 55, y = 1130, z = 0 }), "en la punta")
	t:verdadero(not Jefe.alcanza(at, CENTRO, obj, { x = 25, y = 1130, z = 9 }), "al costado")
	t:verdadero(not Jefe.alcanza(at, CENTRO, obj, { x = 60, y = 1130, z = 0 }), "pasado")
	t:verdadero(not Jefe.alcanza(at, CENTRO, obj, { x = -10, y = 1130, z = 0 }), "detras del jefe")
end)

t:prueba("formas: pulso (alrededor del jefe)", function()
	local at = PULPO.ataques[3] -- radio 24
	t:verdadero(Jefe.alcanza(at, CENTRO, LEJOS, { x = 0, y = 1150, z = 10 }))
	t:verdadero(not Jefe.alcanza(at, CENTRO, LEJOS, LEJOS))
end)

t:prueba("formas: datos raros", function()
	local at = CANGREJO.ataques[1]
	t:verdadero(not Jefe.alcanza(at, CENTRO, CENTRO, nil))
	t:verdadero(not Jefe.alcanza(at, CENTRO, CENTRO, { x = 0 / 0, y = 0, z = 0 }))
	t:verdadero(not Jefe.alcanza({ tipo = "otro", radio = 100 }, CENTRO, CENTRO, CENTRO))
	t:verdadero(not Jefe.alcanza(nil, CENTRO, CENTRO, CENTRO))
	t:verdadero(not Jefe.alcanza(CANGREJO.ataques[3], CENTRO, nil, CENTRO, 1), "lluvia sin objetivo")
end)

t:prueba("olvidar saca al jugador de la pelea", function()
	local j = Jefe.nuevo(CANGREJO, CENTRO)
	Jefe.paso(j, CANGREJO, 0, { 1 }, { [1] = LEJOS }, azarFijo(0))
	Jefe.arponazo(j, CANGREJO, 1, EQUIPO, 10, 0)
	Jefe.olvidar(j, 1)
	t:igual(j.peleo[1], nil)
	t:igual(j.arpon[1], nil)
end)

-- C42 / R2: consejo del jefe en el ring
t:prueba("consejo del jefe: al entrar y cada 20 s, y nada si ya lo vencio", function()
	local e = Estado.nuevo(0)
	local texto, ultimo = Jefe.consejo(nil, 100, e, nil, "anguila")
	t:verdadero(texto == nil or type(texto) == "string")
	t:igual(texto, Consejo.jefe(e, nil, "anguila"))
	t:igual(ultimo, 100)
	texto, ultimo = Jefe.consejo(ultimo, 119, e, nil, "anguila")
	t:igual(texto, nil, "no se repite antes de 20 s")
	t:igual(ultimo, 100)
	texto, ultimo = Jefe.consejo(ultimo, 120, e, nil, "anguila")
	t:igual(texto, Consejo.jefe(e, nil, "anguila"))
	t:igual(ultimo, 120)
	e.jefes.anguila = true
	t:igual((Jefe.consejo(nil, 200, e, nil, "anguila")), nil, "jefe vencido, sin consejo")
end)

t:fin()
