--!nonstrict
-- Antitrampas de movimiento (puro, S8): hasta donde puede bajar cada jugador y si un salto de posicion es posible.
-- Se compara contra la ultima posicion valida y el tiempo desde entonces: un tiron de red no parece un teletransporte.
local Mapa = require("../Mapa")

local Movimiento = {}

-- Fuera de esto no hay mundo (el agua empieza en Y = 0; nadie sale de +-LIMITE_MEDIO, y hay 60 studs de colchon).
Movimiento.MUNDO = table.freeze({
	xz = math.max(Mapa.PUEBLO_MEDIO + 400, (Mapa.LIMITE_MEDIO or 400) + 60),
	yMin = 0,
	yMax = Mapa.Y_SUPERFICIE + 300,
})
Movimiento.MARGEN_COMPUERTA = 2 -- m

local function finito(v)
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function esPos(p)
	return type(p) == "table" and finito(p.x) and finito(p.y) and finito(p.z)
end

-- Lo mas hondo (en metros) que puede estar: el `hasta` de la primera zona cuyo jefe no vencio.
function Movimiento.limite(jefesVencidos, listaZonas)
	local vencidos = if type(jefesVencidos) == "table" then jefesVencidos else {}
	for _, zona in listaZonas or {} do
		if zona.jefe ~= nil and vencidos[zona.jefe] ~= true then
			return zona.hasta
		end
	end
	return math.huge
end

-- lim = { velocidad, velocidadTierra?, subida, margen, tolerancia, caidaAire, limite }: studs/s, studs, factor, studs/s y metros.
-- En tierra (la ultima valida o la actual por encima de la cubierta) el tope horizontal es velocidadTierra (S14);
-- en el agua y en la bajada, `velocidad`.
-- Devuelve "ok" | "lejos" | "compuerta" | "invalida".
function Movimiento.revisar(ultimaValida, tValida, pos, ahora, lim)
	local M = Movimiento.MUNDO
	if not esPos(pos) or not esPos(ultimaValida) or not finito(tValida) or not finito(ahora) then
		return "invalida"
	end
	if math.abs(pos.x) > M.xz or math.abs(pos.z) > M.xz or pos.y < M.yMin or pos.y > M.yMax then
		return "invalida"
	end
	if Mapa.metrosDeY(pos.y) > (lim.limite or math.huge) + Movimiento.MARGEN_COMPUERTA then
		return "compuerta"
	end
	local dt = math.max(0, ahora - tValida)
	local tol, margen = lim.tolerancia or 1.35, lim.margen or 6
	local dx, dy, dz = pos.x - ultimaValida.x, pos.y - ultimaValida.y, pos.z - ultimaValida.z
	local enTierra = ultimaValida.y > Mapa.CUBIERTA + 1 or pos.y > Mapa.CUBIERTA + 1
	local vHoriz = if enTierra then math.max(lim.velocidadTierra or 0, lim.velocidad) else lim.velocidad
	if math.sqrt(dx * dx + dz * dz) > vHoriz * tol * dt + margen then
		return "lejos"
	end
	if dy > 0 then
		local subida = math.max(lim.subida or lim.velocidad, lim.velocidad)
		if dy > subida * tol * dt + margen then
			return "lejos"
		end
	elseif dy < 0 then
		-- Con un extremo fuera del agua (sobre el muelle o saltando) se cae con la gravedad.
		local enAire = ultimaValida.y > Mapa.Y_SUPERFICIE or pos.y > Mapa.Y_SUPERFICIE
		local bajada = if enAire then math.max(lim.caidaAire or 60, lim.velocidad) else lim.velocidad
		if -dy > bajada * tol * dt + margen then
			return "lejos"
		end
	end
	return "ok"
end

local function copia(p)
	return { x = p.x, y = p.y, z = p.z }
end

-- Una posicion puesta por el servidor: valida por definicion, con `pausa` s de gracia para que el cliente se entere.
function Movimiento.fijado(pos, ahora, pausa)
	return { pos = copia(pos), t = ahora, pausaHasta = ahora + pausa }
end

-- Que hace Vigia este tick: "fijar" (no hay ultima valida, o la posicion la tiene el servidor: personaje anclado
-- o recien aparecido), "pausa" (sigue la gracia de la ultima fijada) o "vigilar".
-- P2: en CharacterAdded el personaje todavia no esta en el muelle (Y = 0, el fondo); si esa quedaba como valida,
-- al terminar la pausa el muelle parecia un teletransporte y lo devolvia al fondo.
function Movimiento.fase(v, ahora, delServidor)
	if v == nil or delServidor then
		return "fijar"
	end
	if ahora < v.pausaHasta then
		return "pausa"
	end
	return "vigilar"
end

-- v = { pos, t, ancla = { pos, t }? }: la ultima posicion valida y un ancla que se renueva cada `ventana` s.
-- Cada tick se compara contra las dos: el margen se suma una vez por ventana y no en cada tick, asi que un
-- speed hack sostenido no entra de a poco (R1). Si da "ok", avanza v; si no, v queda igual.
function Movimiento.vigilar(v, pos, ahora, lim, ventana)
	local r = Movimiento.revisar(v.pos, v.t, pos, ahora, lim)
	local a = v.ancla
	if r == "ok" and a ~= nil then
		r = Movimiento.revisar(a.pos, a.t, pos, ahora, lim)
	end
	if r ~= "ok" then
		return r
	end
	if a == nil then
		v.ancla = { pos = copia(v.pos), t = v.t }
	end
	v.pos = copia(pos)
	v.t = ahora
	if ahora - v.ancla.t >= ventana then
		v.ancla = { pos = copia(pos), t = ahora }
	end
	return "ok"
end

return table.freeze(Movimiento)
