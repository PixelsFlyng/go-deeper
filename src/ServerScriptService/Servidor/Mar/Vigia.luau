--!nonstrict
-- Vigia (S8): valida cada tick la posicion del personaje contra la ultima valida y la compuerta.
-- reg.vigia = { pos, t, ancla, pausaHasta } (ver Movimiento.vigilar). Deja reg.pos y reg.posPrev listas para el resto del tick.
local Movimiento = require("@game/ReplicatedStorage/Compartido/Buceo/Movimiento")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")

local Vigia = {}

Vigia.PAUSA_SEG = 1 -- tras aparecer, volver al pueblo o corregir: el cliente tarda en enterarse
Vigia.MARGEN = 6
Vigia.TOLERANCIA = 1.35
Vigia.CAIDA_AIRE = 60
Vigia.VENTANA_SEG = 2 -- cada cuanto se renueva el ancla (R1: el margen no se suma en cada tick)

local function copia(p)
	return { x = p.x, y = p.y, z = p.z }
end

-- Una posicion puesta por el servidor (aparecer, volver al pueblo, corregir) es valida por definicion.
function Vigia.fijar(reg, pos, ahora)
	reg.vigia = Movimiento.fijado(pos, ahora, Vigia.PAUSA_SEG)
	reg.pos = copia(pos)
	reg.posPrev = copia(pos)
end

-- Devuelve true si hay que devolverlo a reg.vigia.pos (y en ese tick no junta nada).
-- delServidor: la posicion la tiene el servidor (personaje anclado en el muelle o recien aparecido): se fija.
function Vigia.revisar(reg, pos, ahora, delServidor)
	local v = reg.vigia
	local fase = Movimiento.fase(v, ahora, delServidor)
	if fase == "fijar" then
		Vigia.fijar(reg, pos, ahora)
		return false
	end
	if fase == "pausa" then
		-- Durante la pausa cuenta la posicion fijada; el tiempo sigue corriendo desde que se fijo.
		reg.posPrev = copia(v.pos)
		reg.pos = copia(v.pos)
		return false
	end
	local eq = reg.partida:equipo()
	local lim = {
		velocidad = eq.velocidad,
		velocidadTierra = eq.velocidadTierra,
		subida = eq.velocidadSubida,
		margen = Vigia.MARGEN,
		tolerancia = Vigia.TOLERANCIA,
		caidaAire = Vigia.CAIDA_AIRE,
		limite = Movimiento.limite(reg.partida:estado().jefes, Zonas.LISTA),
	}
	local antes = copia(v.pos)
	reg.posPrev = antes
	if Movimiento.vigilar(v, pos, ahora, lim, Vigia.VENTANA_SEG) ~= "ok" then
		reg.pos = copia(antes)
		return true
	end
	reg.pos = copia(pos)
	return false
end

return Vigia
