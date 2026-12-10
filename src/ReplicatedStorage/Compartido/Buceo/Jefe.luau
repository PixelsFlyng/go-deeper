--!nonstrict
-- Pelea con un jefe (puro): fases, ataques avisados, vida que escala con la gente, golpes y quien peleo.
-- Ciclo: "espera" -> "aviso" -> "ataque" (el dano llega al empezar) -> "espera" (pausa) -> ... Sin fase "expuesto":
-- el arpon y los torpedos pegan en cualquier fase (C55). `def` = Jefes.porId[id]; posiciones = { x, y, z } en studs.
local Consejo = require("./Consejo")
local Azar = require("../Azar")
local Mapa = require("../Mapa")

local Jefe = {}

Jefe.ESPERA_INICIAL = 2 -- s de gracia cuando entra gente al ring
Jefe.REINICIO_SEG = 10 -- s sin nadie peleando y se reinicia
Jefe.AGUANTE_SEG = 5 -- s en el ring que cuentan como haber peleado (aunque no le pegue)
Jefe.TOLERANCIA_ARPON = 0.1 -- s de adelanto que se acepta en un arponazo (el promedio nunca supera la cadencia)
Jefe.CONSEJO_SEG = 20 -- s entre consejos del jefe a un mismo jugador (C42)
-- El nado tosco que tiene que alcanzar para esquivar: reaccion en s y velocidad base en studs/s (C56).
Jefe.SALIDA = table.freeze({ reaccion = 0.6, velocidad = 16 })
local MAX_TRANSICIONES = 4
local MAX_LLUVIA = 8
local INTENTOS_LLUVIA = 24
local SEMILLA_MAX = 2147483646

local function finito(x)
	return type(x) == "number" and x == x and x > -math.huge and x < math.huge
end

local function esPos(p)
	return type(p) == "table" and finito(p.x) and finito(p.y) and finito(p.z)
end

local function dist(a, b)
	local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function distH(a, b)
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

-- Distancia de p al segmento a -> b.
local function distSegmento(p, a, b)
	local abx, aby, abz = b.x - a.x, b.y - a.y, b.z - a.z
	local largo2 = abx * abx + aby * aby + abz * abz
	local k = 0
	if largo2 > 0 then
		k = math.clamp(((p.x - a.x) * abx + (p.y - a.y) * aby + (p.z - a.z) * abz) / largo2, 0, 1)
	end
	return dist(p, { x = a.x + abx * k, y = a.y + aby * k, z = a.z + abz * k })
end

local function copia(p)
	return { x = p.x, y = p.y, z = p.z }
end

function Jefe.vidaMax(def, n)
	n = math.max(1, math.floor(tonumber(n) or 1))
	return def.vida * (1 + (def.vidaPorJugador or 0) * (n - 1))
end

local function reiniciar(j, def, ahora)
	j.n = 1
	j.vidaMax = Jefe.vidaMax(def, 1)
	j.vida = j.vidaMax
	j.fase = "espera"
	j.faseFin = ahora + Jefe.ESPERA_INICIAL
	j.ataque = nil
	j.ultimo = nil
	j.objetivo = copia(j.centro)
	j.semilla = 1
	j.peleando = 0
	j.enPelea = false
	j.sinGenteDesde = nil
	j.proximoTesoro = nil
	j.peleo = {} -- [userId] = { tiempo = s en el ring, pego = bool }
	j.arpon = {} -- [userId] = proximo arponazo permitido
end

-- `centro` (opcional): el centro del ring, donde esta el jefe.
function Jefe.nuevo(def, centro)
	local j = { centro = if esPos(centro) then copia(centro) else { x = 0, y = 0, z = 0 } }
	reiniciar(j, def, 0)
	j.faseFin = 0
	return j
end

-- El ataque en curso (en aviso o ataque) o nil.
function Jefe.ataque(j, def)
	return if j.ataque then def.ataques[j.ataque] else nil
end

-- Circulos de una `lluvia` (determinista: la misma en el servidor y en el cliente). El primero es el objetivo;
-- los demas, a >= 3 x radio de el y lo bastante lejos para que nadar derecho durante el aviso (SALIDA) no
-- termine adentro de otro, con el centro a <= ANILLO_RADIO - radio (horizontal) del centro del ring.
function Jefe.puntosLluvia(objetivo, centro, ataque, semilla)
	if not esPos(objetivo) or type(ataque) ~= "table" or not finito(ataque.radio) then
		return {}
	end
	if not esPos(centro) then
		centro = objetivo
	end
	local r = math.max(0, ataque.radio)
	local cant = math.clamp(math.floor(if finito(ataque.cantidad) then ataque.cantidad else 1), 1, MAX_LLUVIA)
	local puntos = { copia(objetivo) }
	if cant == 1 then
		return puntos
	end
	local aviso = if finito(ataque.aviso) then ataque.aviso else 0
	local recorrido = math.max(0, aviso - Jefe.SALIDA.reaccion) * Jefe.SALIDA.velocidad
	local dMin = math.max(3 * r, recorrido + r) + 1
	local maxCentro = math.max(0, Mapa.ANILLO_RADIO - r)
	local estado = { azar = math.floor(math.abs(if finito(semilla) then semilla else 1)) % 4294967296 }
	-- Respaldo: del otro lado del centro, mirando desde el objetivo (siempre a >= maxCentro de el).
	local ux, uz = centro.x - objetivo.x, centro.z - objetivo.z
	local largo = math.sqrt(ux * ux + uz * uz)
	if largo < 1e-6 then
		ux, uz, largo = 1, 0, 1
	end
	ux, uz = ux / largo, uz / largo

	local function libre(p)
		if distH(p, centro) > maxCentro + 1e-9 or dist(p, objetivo) < dMin - 1e-9 then
			return false
		end
		for i = 2, #puntos do
			if dist(p, puntos[i]) < 2 * r then
				return false
			end
		end
		return true
	end

	for k = 2, cant do
		local elegido = nil
		for _ = 1, INTENTOS_LLUVIA do
			local ang = Azar.azar(estado) * 2 * math.pi
			local d = dMin + Azar.azar(estado) * 2 * r
			local p = { x = objetivo.x + d * math.cos(ang), y = objetivo.y, z = objetivo.z + d * math.sin(ang) }
			if libre(p) then
				elegido = p
				break
			end
		end
		if elegido == nil then
			local giro = (k - 2) * 0.7 * (if k % 2 == 0 then 1 else -1)
			local c, s = math.cos(giro), math.sin(giro)
			local dx, dz = ux * c - uz * s, ux * s + uz * c
			elegido = { x = centro.x + dx * maxCentro, y = objetivo.y, z = centro.z + dz * maxCentro }
		end
		puntos[k] = elegido
	end
	return puntos
end

local function alcanzaCon(ataque, centro, objetivo, pos, puntos)
	if ataque.tipo == "area" then
		return esPos(objetivo) and dist(pos, objetivo) <= ataque.radio
	elseif ataque.tipo == "embestida" then
		return esPos(objetivo) and esPos(centro) and distSegmento(pos, centro, objetivo) <= ataque.radio
	elseif ataque.tipo == "pulso" then
		return esPos(centro) and dist(pos, centro) <= ataque.radio
	elseif ataque.tipo == "lluvia" then
		for _, p in puntos or {} do
			if dist(pos, p) <= ataque.radio then
				return true
			end
		end
	end
	return false
end

-- area = esfera de `radio` en el objetivo; embestida = capsula del jefe al objetivo; pulso = esfera alrededor
-- del jefe; lluvia = esferas de `radio` en cada punto de `puntosLluvia` (necesita la `semilla` del aviso).
function Jefe.alcanza(ataque, centro, objetivo, pos, semilla)
	if type(ataque) ~= "table" or not finito(ataque.radio) or not esPos(pos) then
		return false
	end
	local puntos = if ataque.tipo == "lluvia" then Jefe.puntosLluvia(objetivo, centro, ataque, semilla) else nil
	return alcanzaCon(ataque, centro, objetivo, pos, puntos)
end

local function participacion(j, userId)
	local p = j.peleo[userId]
	if p == nil then
		p = { tiempo = 0, pego = false }
		j.peleo[userId] = p
	end
	return p
end

-- Dano al jefe, en cualquier fase mientras tenga vida. Devuelve lo aplicado.
function Jefe.golpear(j, _def, userId, danio, _ahora)
	if j.vida <= 0 or not finito(danio) or danio <= 0 then
		return 0
	end
	local aplicado = math.min(danio, j.vida)
	j.vida -= aplicado
	participacion(j, userId).pego = true
	return aplicado
end

-- Un arponazo: a <= alcanceArpon y respetando la cadencia (S9), en cualquier fase. Devuelve lo aplicado.
-- En cualquier ventana de T segundos entran como mucho floor((T + TOLERANCIA_ARPON) / cadencia) + 1.
function Jefe.arponazo(j, def, userId, equipo, distancia, ahora)
	if j.vida <= 0 or type(equipo) ~= "table" or not finito(ahora) then
		return 0
	end
	local cadencia = equipo.cadencia
	if not finito(cadencia) or cadencia <= 0 or not finito(equipo.alcanceArpon) then
		return 0
	end
	if not finito(distancia) or distancia < 0 or distancia > equipo.alcanceArpon then
		return 0
	end
	local proximo = j.arpon[userId]
	if proximo and ahora < proximo - Jefe.TOLERANCIA_ARPON then
		return 0
	end
	j.arpon[userId] = math.max(ahora, proximo or ahora) + cadencia
	return Jefe.golpear(j, def, userId, equipo.danio, ahora)
end

-- Consejo para quien pelea en el ring (arpon debil o aire corto): al entrar y despues cada CONSEJO_SEG.
-- `ultimo` = cuando se reviso por ultima vez a ese jugador (nil si nunca). Devuelve (texto?, nuevoUltimo).
function Jefe.consejo(ultimo, ahora, estado, pases, idJefe)
	if ultimo ~= nil and ahora - ultimo < Jefe.CONSEJO_SEG then
		return nil, ultimo
	end
	return Consejo.jefe(estado, pases, idJefe), ahora
end

-- Saca a un jugador de la pelea (se fue del servidor).
function Jefe.olvidar(j, userId)
	j.peleo[userId] = nil
	j.arpon[userId] = nil
end

local function elegir(azar, cant)
	return math.clamp(math.floor(azar() * cant) + 1, 1, cant)
end

local function iniciarAviso(j, def, ahora, participantes, posiciones, azar, eventos)
	local cant = #def.ataques
	local idx
	if cant <= 1 or j.ultimo == nil then
		idx = elegir(azar, math.max(cant, 1))
	else
		idx = elegir(azar, cant - 1) -- entre los otros: nunca el mismo dos veces seguidas
		if idx >= j.ultimo then
			idx += 1
		end
	end
	local at = def.ataques[idx]
	local objetivo = j.centro
	if at.tipo ~= "pulso" then
		local uid = participantes[elegir(azar, #participantes)]
		if esPos(posiciones[uid]) then
			objetivo = posiciones[uid]
		end
	end
	j.fase = "aviso"
	j.ataque = idx
	j.objetivo = copia(objetivo)
	j.semilla = math.clamp(math.floor(azar() * SEMILLA_MAX) + 1, 1, SEMILLA_MAX)
	j.faseFin = ahora + at.aviso
	eventos[#eventos + 1] = { tipo = "aviso", ataque = at.id, objetivo = copia(objetivo), semilla = j.semilla }
end

-- Avanza la pelea. `participantes` = lista de userIds en el ring que no lo vencieron.
-- Eventos: aviso {ataque, objetivo, semilla}, ataque {ataque}, golpe {userId, danio}, tesoro {},
-- vencido {ganadores}, reinicio {}.
function Jefe.paso(j, def, ahora, participantes, posiciones, azar)
	local eventos = {}
	local dt = if j.ultimoPaso then math.max(0, ahora - j.ultimoPaso) else 0
	j.ultimoPaso = ahora

	if j.vida <= 0 then
		local ganadores = {}
		for uid, p in pairs(j.peleo) do
			if p.pego or p.tiempo >= Jefe.AGUANTE_SEG then
				ganadores[#ganadores + 1] = uid
			end
		end
		table.sort(ganadores)
		reiniciar(j, def, ahora)
		eventos[1] = { tipo = "vencido", ganadores = ganadores }
		return eventos
	end

	local n = #participantes
	for _, uid in ipairs(participantes) do
		local p = participacion(j, uid)
		p.tiempo += dt
	end
	if n >= 1 and n ~= j.n then
		local fraccion = if j.vidaMax > 0 then j.vida / j.vidaMax else 1
		j.n = n
		j.vidaMax = Jefe.vidaMax(def, n)
		j.vida = fraccion * j.vidaMax
	end

	if n == 0 then
		j.sinGenteDesde = j.sinGenteDesde or ahora
		if j.enPelea and ahora - j.sinGenteDesde >= Jefe.REINICIO_SEG then
			reiniciar(j, def, ahora)
			eventos[1] = { tipo = "reinicio" }
			return eventos
		end
	else
		if j.peleando == 0 and j.fase == "espera" then
			j.faseFin = math.max(j.faseFin, ahora + Jefe.ESPERA_INICIAL)
		end
		j.sinGenteDesde = nil
		j.enPelea = true
		local t = def.tesoros
		if type(t) == "table" and finito(t.cada) and t.cada > 0 then
			if j.proximoTesoro == nil then
				j.proximoTesoro = ahora + t.cada
			elseif ahora >= j.proximoTesoro then
				eventos[#eventos + 1] = { tipo = "tesoro" }
				j.proximoTesoro = ahora + t.cada
			end
		end
	end
	j.peleando = n

	for _ = 1, MAX_TRANSICIONES do
		if ahora < j.faseFin then
			break
		end
		local at = Jefe.ataque(j, def)
		if j.fase == "espera" then
			if n == 0 or #def.ataques == 0 then
				break
			end
			iniciarAviso(j, def, ahora, participantes, posiciones, azar, eventos)
		elseif j.fase == "aviso" then
			j.fase = "ataque"
			j.faseFin = ahora + at.duracion
			local puntos = if at.tipo == "lluvia" then Jefe.puntosLluvia(j.objetivo, j.centro, at, j.semilla) else nil
			for _, uid in ipairs(participantes) do
				local pos = posiciones[uid]
				if esPos(pos) and alcanzaCon(at, j.centro, j.objetivo, pos, puntos) then
					eventos[#eventos + 1] = { tipo = "golpe", userId = uid, danio = at.danio }
				end
			end
			eventos[#eventos + 1] = { tipo = "ataque", ataque = at.id }
		else -- ataque -> pausa
			j.fase = "espera"
			j.faseFin = ahora + at.pausa
			j.ultimo = j.ataque
			j.ataque = nil
		end
	end
	return eventos
end

return table.freeze(Jefe)
