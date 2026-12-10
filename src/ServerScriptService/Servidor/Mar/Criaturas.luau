--!nonstrict
-- Criaturas del lado del servidor: anclas invisibles con atributos (cada cliente anima su modelo con Trayecto),
-- la red (validada aca: distancia, captor, nivel, linterna, mochila; S7) y el avance de cada captura.
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Trayecto = require("@game/ReplicatedStorage/Compartido/Buceo/Trayecto")
local Captura = require("@game/ReplicatedStorage/Compartido/Buceo/Captura")
local Consejo = require("@game/ReplicatedStorage/Compartido/Buceo/Consejo")
local Movimiento = require("@game/ReplicatedStorage/Compartido/Buceo/Movimiento")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local DatosCriaturas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Criaturas")

local Criaturas = {}

local REAPARECE_SEG = 15
local SOLTAR_FACTOR = 1.5 -- se suelta si el captor se aleja a mas de 1,5 x alcanceRed
local CONSEJO_SEG = 4 -- un consejo por jugador cada tanto, aunque haga clic sin parar
local MARGEN_XZ = 20 -- studs desde la pared del pozo (12 de la trayectoria + cuerpo)
local MARGEN_ARRIBA = 8 -- studs bajo la compuerta (o la superficie) de arriba
local MAX_ID = 1000000 -- Protocolo.validarAccion("red") acepta 1..1e6

local rng = Random.new()
local carpeta = nil
local vivas = {} -- [id] = { id, tipo, def, zona, ancla, semilla, t0, parte, captor?, inicio?, progreso }
local capturas = {} -- [userId] = id de la criatura que esta atrapando
local consejos = {} -- [userId] = tiempo del ultimo consejo
local pendientes = {} -- { { zona, cuando } }
local ultimoId = 0

local function carpetaDe(mundo)
	local nombre = Mapa.CARPETAS.criaturas
	local c = mundo and mundo.carpetas and (mundo.carpetas[nombre] or mundo.carpetas.criaturas)
	if c then
		return c
	end
	local raiz = (mundo and mundo.raiz) or workspace:FindFirstChild(Mapa.CARPETAS.raiz)
	c = raiz and raiz:FindFirstChild(nombre)
	if c == nil then
		c = Instance.new("Folder")
		c.Name = nombre
		c.Parent = raiz or workspace
	end
	return c
end

local function nuevoId()
	for _ = 1, MAX_ID do
		ultimoId = ultimoId % MAX_ID + 1
		if vivas[ultimoId] == nil then
			return ultimoId
		end
	end
	return nil
end

-- Una criatura de la zona, elegida por peso (las que no existen en los datos no cuentan).
local function elegirTipo(zona)
	local total, opciones = 0, {}
	for _, id in zona.criaturas or {} do
		local def = DatosCriaturas.porId[id]
		if def and type(def.peso) == "number" and def.peso > 0 then
			total += def.peso
			opciones[#opciones + 1] = def
		end
	end
	if total <= 0 then
		return nil
	end
	local r = rng:NextNumber() * total
	for _, def in opciones do
		r -= def.peso
		if r < 0 then
			return def
		end
	end
	return opciones[#opciones]
end

-- Dentro del pozo, lejos de las paredes, debajo de la compuerta de arriba y encima del ring de la zona.
local function lugarEnZona(zona)
	local lado = Mapa.POZO_MEDIO - MARGEN_XZ
	local arriba = Mapa.yDeMetros(zona.desde) - MARGEN_ARRIBA
	local anillo = Mapa.anillo(zona.hasta)
	local abajo = anillo.centro.y + anillo.alto + 6
	if abajo > arriba then
		abajo = arriba
	end
	return { x = rng:NextNumber(-lado, lado), y = rng:NextNumber(abajo, arriba), z = rng:NextNumber(-lado, lado) }
end

local function crear(indiceZona)
	local zona = Zonas.LISTA[indiceZona]
	local def = zona and elegirTipo(zona)
	local id = def and nuevoId()
	if id == nil then
		return
	end
	local ancla = lugarEnZona(zona)
	local c = {
		id = id, tipo = def.id, def = def, zona = indiceZona, ancla = ancla,
		semilla = rng:NextInteger(1, 999999), t0 = workspace:GetServerTimeNow(), progreso = 0,
	}
	local p = Instance.new("Part")
	p.Name = "Criatura" .. id
	p.Size = Vector3.new(1, 1, 1)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Position = Vector3.new(ancla.x, ancla.y, ancla.z)
	p:SetAttribute("Id", id)
	p:SetAttribute("Tipo", def.id)
	p:SetAttribute("Semilla", c.semilla)
	p:SetAttribute("AX", ancla.x)
	p:SetAttribute("AY", ancla.y)
	p:SetAttribute("AZ", ancla.z)
	p:SetAttribute("T0", c.t0)
	p:SetAttribute("Captor", 0)
	p:SetAttribute("Progreso", 0)
	p.Parent = carpeta
	c.parte = p
	vivas[id] = c
end

-- Donde esta ahora (la misma cuenta que hace el cliente para dibujarla).
local function posicion(c)
	return Trayecto.posicion(c.ancla, c.semilla, c.def.velocidad or 0, workspace:GetServerTimeNow() - c.t0)
end

local function uid(reg)
	return reg.jugador.UserId
end

local function soltar(c, reg, avisar)
	c.captor, c.inicio, c.progreso = nil, nil, 0
	c.parte:SetAttribute("Captor", 0)
	c.parte:SetAttribute("Progreso", 0)
	if reg then
		capturas[uid(reg)] = nil
		if avisar then
			reg.partida:emitir({ tipo = "captura", criatura = c.tipo, id = c.id, estado = "fallo" })
		end
	end
end

local function consejo(reg, texto, ahora)
	local u = uid(reg)
	if type(texto) ~= "string" or (consejos[u] and ahora - consejos[u] < CONSEJO_SEG) then
		return
	end
	consejos[u] = ahora
	reg.partida:emitir({ tipo = "consejo", texto = texto })
end

function Criaturas.iniciar(mundo)
	carpeta = carpetaDe(mundo)
	for i, zona in Zonas.LISTA do
		for _ = 1, zona.cantidadCriaturas or 0 do
			crear(i)
		end
	end
end

-- La red sobre la criatura `id` (S7: todo se valida aca; el cliente solo dice a cual).
function Criaturas.lanzar(reg, id, ahora)
	if reg.fase ~= "listo" or reg.pos == nil or reg.partida == nil then
		return { ok = false, motivo = "estado" }
	end
	local c = vivas[id]
	-- una criatura de una zona cerrada (debajo de una compuerta) no existe para este jugador (R7)
	if c == nil or Zonas.LISTA[c.zona].desde >= Movimiento.limite(reg.partida:estado().jefes, Zonas.LISTA) then
		return { ok = false, motivo = "no existe" }
	end
	if c.captor ~= nil then
		return { ok = false, motivo = "ocupada" }
	end
	local u = uid(reg)
	if capturas[u] ~= nil then
		return { ok = false, motivo = "ya captura" }
	end
	local equipo = reg.partida:equipo()
	local zona = Zonas.LISTA[c.zona]
	local oscura = (zona.oscuridad or 0) >= Captura.UMBRAL_OSCURO
	local ok, motivo = Captura.puede(equipo, c.def, Mapa.distancia(reg.pos, posicion(c)), oscura)
	if not ok then
		if motivo == "red" then
			consejo(reg, Consejo.criatura(equipo, c.tipo), ahora)
		elseif motivo == "oscuro" then
			consejo(reg, Consejo.oscuridad(equipo, c.zona), ahora)
		end
		return { ok = false, motivo = motivo }
	end
	if reg.partida:llena() then
		return { ok = false, motivo = "llena" }
	end
	c.captor, c.inicio, c.progreso = reg, ahora, 0
	capturas[u] = id
	c.parte:SetAttribute("Captor", u)
	reg.partida:emitir({ tipo = "captura", criatura = c.tipo, id = id, estado = "inicio" })
	return { ok = true }
end

local function completar(c, reg, ahora)
	local r = reg.partida:agregar(c.tipo, 1)
	if type(r) ~= "table" or not r.ok or (r.agregados or 0) < 1 then
		soltar(c, reg, true) -- se lleno la mochila mientras tanto
		return
	end
	capturas[uid(reg)] = nil
	vivas[c.id] = nil
	c.parte:Destroy()
	reg.partida:emitir({ tipo = "captura", criatura = c.tipo, id = c.id, estado = "ok" })
	pendientes[#pendientes + 1] = { zona = c.zona, cuando = ahora + REAPARECE_SEG }
end

local function avanzar(c, presentes, ahora)
	local reg = c.captor
	if presentes[reg] == nil or reg.fase ~= "listo" or reg.pos == nil then
		soltar(c, reg, true)
		return
	end
	local equipo = reg.partida:equipo()
	if Mapa.distancia(reg.pos, posicion(c)) > SOLTAR_FACTOR * (equipo.alcanceRed or 0) then
		soltar(c, reg, true)
		return
	end
	local progreso = math.clamp((ahora - c.inicio) / Captura.duracion(equipo, c.def), 0, 1)
	if progreso >= 1 then
		completar(c, reg, ahora)
		return
	end
	progreso = math.floor(progreso * 100) / 100
	if progreso ~= c.progreso then
		c.progreso = progreso
		c.parte:SetAttribute("Progreso", progreso)
	end
	reg.vivo.captura = { id = c.id, progreso = progreso }
end

function Criaturas.paso(regs, ahora)
	local presentes = {}
	for _, reg in regs do
		presentes[reg] = true
		if reg.vivo then
			reg.vivo.captura = nil
		end
	end
	for _, id in capturas do
		local c = vivas[id]
		if c and c.captor then
			local ok = pcall(avanzar, c, presentes, ahora)
			if not ok then
				warn("[GoDeeper] criaturas-error")
				soltar(c, c.captor, false)
			end
		end
	end
	for i = #pendientes, 1, -1 do
		if ahora >= pendientes[i].cuando then
			local zona = table.remove(pendientes, i).zona
			crear(zona)
		end
	end
end

-- El jugador se fue: suelta lo que estuviera atrapando.
function Criaturas.quitar(jugador)
	local u = jugador.UserId
	local id = capturas[u]
	local c = id and vivas[id]
	if c then
		soltar(c, nil, false)
	end
	capturas[u] = nil
	consejos[u] = nil
end

return Criaturas
