--!nonstrict
-- Jefes del lado del servidor: un Part de golpe invisible por zona (los clientes dibujan el modelo con sus
-- atributos), quien pelea (en el ring y sin haberlo vencido, C41), arpon (S9), torpedos (S12), tesoros y victoria.
-- La logica de la pelea esta en Compartido/Buceo/Jefe (pura y con tests). Los efectos salen por `fx` (Efectos).
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Jefe = require("@game/ReplicatedStorage/Compartido/Buceo/Jefe")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local DatosJefes = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Jefes")
local Torpedo = require("@game/ReplicatedStorage/Compartido/Buceo/Torpedo")
local Recolectables = require("./Recolectables")
local Torpedos = require("./Torpedos")

local Jefes = {}

local rng = Random.new()
local function azar()
	return rng:NextNumber()
end

local lista = {} -- [indiceZona] = { zona, def, anillo, parte, j, clave, atributos = {} }
local carpetaTesoros = nil
local consejos = {} -- [userId] = cuando se le reviso el consejo del jefe por ultima vez
local posSub = nil -- (reg, i) -> {x,y,z}?: donde esta el submarino i (Buzo.posDron)
local fx = function(_msg) end

local function carpetaDe(mundo, clave)
	local nombre = Mapa.CARPETAS[clave]
	local c = mundo and mundo.carpetas and (mundo.carpetas[nombre] or mundo.carpetas[clave])
	if c then
		return c
	end
	local raiz = (mundo and mundo.raiz) or workspace:FindFirstChild(Mapa.CARPETAS.raiz)
	c = raiz and raiz:FindFirstChild(nombre)
	if c == nil and clave == "jefes" then
		c = Instance.new("Folder")
		c.Name = nombre
		c.Parent = raiz or workspace
	end
	return c
end

local function fijar(e, nombre, valor)
	if e.atributos[nombre] ~= valor then
		e.atributos[nombre] = valor
		e.parte:SetAttribute(nombre, valor)
	end
end

-- Los atributos que lee el cliente. FaseFin va en tiempo de servidor (GetServerTimeNow).
local function reflejar(e)
	local j = e.j
	local at = Jefe.ataque(j, e.def)
	fijar(e, "Fase", j.fase)
	fijar(e, "Ataque", if at then at.id else "")
	fijar(e, "FaseFin", j.faseFin)
	fijar(e, "OX", j.objetivo.x)
	fijar(e, "OY", j.objetivo.y)
	fijar(e, "OZ", j.objetivo.z)
	fijar(e, "Semilla", j.semilla)
	fijar(e, "Vida", math.ceil(j.vida))
	fijar(e, "VidaMax", math.ceil(j.vidaMax))
	fijar(e, "Peleando", j.peleando)
end

-- opciones = { posSub = fn(reg, i) -> {x,y,z}?, fx = fn(msg) } (las pasa Arranque.server).
function Jefes.iniciar(mundo, opciones)
	opciones = opciones or {}
	posSub = opciones.posSub
	if type(opciones.fx) == "function" then
		fx = opciones.fx
	end
	local carpeta = carpetaDe(mundo, "jefes")
	carpetaTesoros = carpetaDe(mundo, "tesoros")
	for i, zona in Zonas.LISTA do
		local def = zona.jefe and DatosJefes.porId[zona.jefe]
		if def then
			local anillo = Mapa.anillo(zona.hasta)
			local c = anillo.centro
			local tam = if type(def.tamano) == "number" and def.tamano > 0 then def.tamano else 10
			local p = Instance.new("Part")
			p.Name = "Jefe" .. i
			p.Size = Vector3.new(tam, tam, tam)
			p.Transparency = 1
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Position = Vector3.new(c.x, c.y, c.z)
			p:SetAttribute("Zona", i)
			p:SetAttribute("JefeId", def.id)
			local e = {
				zona = i, def = def, anillo = anillo, parte = p, j = Jefe.nuevo(def, c), medio = tam / 2,
				clave = "tesoro-" .. def.id, atributos = {}, torpedos = Torpedo.nuevo(),
			}
			reflejar(e)
			p.Parent = carpeta
			lista[i] = e
		end
	end
end

local function vencido(reg, e)
	local jefes = reg.partida:estado().jefes
	return jefes ~= nil and jefes[e.def.id] == true
end

-- Pelea con ese jefe: listo, con personaje, en el ring y sin haberlo vencido.
local function pelea(reg, e)
	return reg.fase == "listo" and reg.pos ~= nil and reg.partida ~= nil
		and Mapa.enAnillo(reg.pos, e.anillo) and not vencido(reg, e)
end

-- Arponazo al jefe de la zona `indiceZona` (S9: ring, alcance y cadencia, en cualquier fase; los de mas se
-- ignoran). El alcance se mide desde el borde del jefe (centro menos medio tamano). Si pega, sale el efecto.
function Jefes.arpon(reg, indiceZona, ahora)
	local e = lista[indiceZona]
	if e == nil or not pelea(reg, e) then
		return false
	end
	local distancia = math.max(0, Mapa.distancia(reg.pos, e.anillo.centro) - e.medio)
	local aplicado = Jefe.arponazo(e.j, e.def, reg.jugador.UserId, reg.partida:equipo(), distancia, ahora)
	if aplicado > 0 then
		fijar(e, "Vida", math.ceil(e.j.vida))
		fx({ k = "arpon", u = reg.jugador.UserId, zona = e.zona, de = reg.pos, danio = aplicado, t = ahora })
		return true
	end
	return false
end

local function contarTesoros(clave)
	local n = 0
	if carpetaTesoros then
		for _, hijo in carpetaTesoros:GetChildren() do
			if hijo:GetAttribute("Clave") == clave then
				n += 1
			end
		end
	end
	return n
end

-- Un tesoro en el borde del ring, a una altura al azar dentro de el.
local function soltarTesoro(e)
	local t = e.def.tesoros
	if type(t) ~= "table" or contarTesoros(e.clave) >= (t.max or 0) then
		return
	end
	local a = e.anillo
	local ang = rng:NextNumber(0, 2 * math.pi)
	local r = rng:NextNumber(a.radio - 20, a.radio - 8)
	local pos = {
		x = a.centro.x + r * math.cos(ang),
		y = a.centro.y + rng:NextNumber(-a.alto + 6, a.alto - 6),
		z = a.centro.z + r * math.sin(ang),
	}
	Recolectables.soltar(pos, e.clave, t.vida)
end

local function pasoJefe(e, regs, ahora, cb)
	local participantes, posiciones, porId = {}, {}, {}
	for _, reg in regs do
		if pelea(reg, e) then
			local u = reg.jugador.UserId
			participantes[#participantes + 1] = u
			posiciones[u] = reg.pos
			porId[u] = reg
			reg.vivo.anillo = e.zona
			local texto, cuando = Jefe.consejo(consejos[u], ahora, reg.partida:estado(), reg.pases, e.def.id)
			consejos[u] = cuando
			if texto then
				reg.partida:emitir({ tipo = "consejo", texto = texto })
			end
		end
	end
	if not pcall(Torpedos.paso, e, participantes, porId, ahora, posSub, fx) then
		warn("[GoDeeper] torpedos-error")
	end
	local regPorId = {} -- los ganadores pueden haber salido del ring
	for _, reg in regs do
		regPorId[reg.jugador.UserId] = reg
	end
	for _, ev in Jefe.paso(e.j, e.def, ahora, participantes, posiciones, azar) do
		if ev.tipo == "golpe" then
			local reg = porId[ev.userId]
			if reg and not pcall(cb.golpear, reg, ev.danio) then
				warn("[GoDeeper] jefes-error")
			end
		elseif ev.tipo == "tesoro" then
			soltarTesoro(e)
		elseif ev.tipo == "vencido" then
			Torpedos.limpiar(e)
			for _, u in ev.ganadores do
				local reg = regPorId[u]
				if reg and reg.partida and not vencido(reg, e) then
					if not pcall(cb.vencer, reg, e.def.id, e.def.botin) then
						warn("[GoDeeper] jefes-error")
					end
					if reg.vivo and reg.vivo.anillo == e.zona then
						reg.vivo.anillo = 0
					end
				end
			end
		elseif ev.tipo == "reinicio" then
			Torpedos.limpiar(e)
			Recolectables.quitarTesoros(e.clave)
		end
	end
	reflejar(e)
end

-- Un paso de todos los jefes. cb = { golpear = fn(reg, fraccion), vencer = fn(reg, idJefe, botin) }.
function Jefes.paso(regs, _dt, ahora, cb)
	for _, reg in regs do
		if reg.vivo then
			reg.vivo.anillo = 0
		end
	end
	for _, e in lista do
		if not pcall(pasoJefe, e, regs, ahora, cb) then
			warn("[GoDeeper] jefes-error")
		end
	end
end

-- El jugador se fue: sale de toda pelea.
function Jefes.quitar(jugador)
	consejos[jugador.UserId] = nil
	for _, e in lista do
		Jefe.olvidar(e.j, jugador.UserId)
		Torpedos.quitar(e, jugador.UserId)
	end
end

return Jefes
