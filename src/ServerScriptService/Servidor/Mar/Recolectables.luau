--!nonstrict
-- Luces y tesoros: se agarran solos por cercania, calculada en el servidor con la posicion que valido Vigia (S7).
-- Sin remoto: el cliente no puede pedir agarrar nada. Un item lo agarra uno solo (el primero en el tick).
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Movimiento = require("@game/ReplicatedStorage/Compartido/Buceo/Movimiento")

local Recolectables = {}

local COLOR_LUZ = Color3.fromRGB(255, 224, 138) -- token Luz de DISENO (si la zona no trae color)
local COLOR_TESORO = Color3.fromRGB(255, 211, 110) -- token Moneda de DISENO
local TAM_LUZ = 1
local TAM_TESORO = 2.4
local BORDE_POZO = 10 -- studs lejos de las paredes
local ALTO_RING = 64 -- studs sobre la compuerta que quedan libres para el ring del jefe
local MAX_TESOROS = 120
local LLENA_CADA = 3 -- s entre dos avisos de mochila llena
local VIDA_MAX = 600

local azar = Random.new()
local items = {} -- [id] = { id, clave, tipo = "luz"|"tesoro", zona?, pos, parte, activo, reaparece?, vence? }
local carpetas = { luces = nil, tesoros = nil }
local proximoId = 0
local tesoros = 0

local function ahoraServidor()
	return workspace:GetServerTimeNow()
end

local function carpeta(mundo, clave)
	local nombre = Mapa.CARPETAS[clave]
	local c = mundo and mundo.carpetas and (mundo.carpetas[nombre] or mundo.carpetas[clave])
	if c then
		return c
	end
	local raiz = workspace:FindFirstChild(Mapa.CARPETAS.raiz)
	if raiz == nil then
		raiz = Instance.new("Folder")
		raiz.Name = Mapa.CARPETAS.raiz
		raiz.Parent = workspace
	end
	c = raiz:FindFirstChild(nombre)
	if c == nil then
		c = Instance.new("Folder")
		c.Name = nombre
		c.Parent = raiz
	end
	return c
end

local function nuevaParte(id, clave, color, tam, forma)
	local p = Instance.new("Part")
	p.Name = clave
	p.Shape = forma
	p.Size = Vector3.new(tam, tam, tam)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p:SetAttribute("Id", id)
	p:SetAttribute("Clave", clave)
	return p
end

local function colorDe(c)
	if type(c) == "table" and type(c[1]) == "number" then
		return Color3.fromRGB(c[1], c[2], c[3])
	elseif type(c) == "table" and type(c.r) == "number" then
		return Color3.fromRGB(c.r, c.g, c.b)
	end
	return COLOR_LUZ
end

-- Un lugar al azar dentro del pozo y del rango de la zona, por encima del ring.
local function lugarEnZona(zona)
	local medio = Mapa.POZO_MEDIO - BORDE_POZO
	local arriba = Mapa.yDeMetros(zona.desde) - 4
	local abajo = math.min(Mapa.yDeMetros(zona.hasta) + ALTO_RING, arriba)
	return {
		x = azar:NextNumber(-medio, medio),
		y = azar:NextNumber(abajo, arriba),
		z = azar:NextNumber(-medio, medio),
	}
end

local function ubicar(item, pos)
	item.pos = pos
	item.parte.Position = Vector3.new(pos.x, pos.y, pos.z)
end

function Recolectables.iniciar(mundo)
	carpetas.luces = carpeta(mundo, "luces")
	carpetas.tesoros = carpeta(mundo, "tesoros")
	for i, zona in Zonas.LISTA do
		local luces = zona.luces or {}
		local clave = "luz-" .. zona.id
		for _ = 1, math.clamp(math.floor(luces.cantidad or 0), 0, 400) do
			proximoId += 1
			local item = {
				id = proximoId, clave = clave, tipo = "luz", zona = i, activo = true,
				parte = nuevaParte(proximoId, clave, colorDe(luces.color), TAM_LUZ, Enum.PartType.Ball),
			}
			ubicar(item, lugarEnZona(zona))
			item.parte.Parent = carpetas.luces
			items[item.id] = item
		end
	end
end

-- Distancia al cuadrado del punto p al segmento a -> b.
local function dist2Segmento(p, a, b)
	local abx, aby, abz = b.x - a.x, b.y - a.y, b.z - a.z
	local largo2 = abx * abx + aby * aby + abz * abz
	local u = 0
	if largo2 > 1e-9 then
		u = math.clamp(((p.x - a.x) * abx + (p.y - a.y) * aby + (p.z - a.z) * abz) / largo2, 0, 1)
	end
	local dx, dy, dz = p.x - (a.x + abx * u), p.y - (a.y + aby * u), p.z - (a.z + abz * u)
	return dx * dx + dy * dy + dz * dz
end

local function sacar(item, ahora)
	item.activo = false
	item.parte.Parent = nil
	if item.tipo == "luz" then
		local z = Zonas.LISTA[item.zona]
		item.reaparece = ahora + math.max(1, (z and z.luces and z.luces.reaparece) or 20)
	else
		items[item.id] = nil
		tesoros -= 1
		item.parte:Destroy()
	end
end

local function avisarLlena(reg, ahora)
	if ahora - (reg.ultimoLlena or -math.huge) >= LLENA_CADA then
		reg.ultimoLlena = ahora
		reg.partida:emitir({ tipo = "mochilaLlena" })
	end
end

-- Junta lo que queda a `radio` o menos del segmento desde -> hasta. soloLuces: los drones.
local function juntar(reg, desde, hasta, radio, soloLuces)
	if hasta == nil or type(radio) ~= "number" or radio ~= radio or radio <= 0 then
		return 0
	end
	desde = desde or hasta
	local ahora = ahoraServidor()
	local r2 = radio * radio
	local n = 0
	-- Las luces de una zona con la compuerta cerrada no se juntan desde la franja de margen de Vigia (R7).
	local limite = Movimiento.limite(reg.partida:estado().jefes, Zonas.LISTA)
	for _, item in items do
		local cerrada = item.zona ~= nil and Zonas.LISTA[item.zona] ~= nil and Zonas.LISTA[item.zona].desde >= limite
		if item.activo and not cerrada and (not soloLuces or item.tipo == "luz") and dist2Segmento(item.pos, desde, hasta) <= r2 then
			if reg.partida:llena() then
				avisarLlena(reg, ahora)
				break
			end
			local res = reg.partida:agregar(item.clave, 1)
			if type(res) == "table" and res.ok and (res.agregados == nil or res.agregados > 0) then
				sacar(item, ahora)
				n += 1
			else
				break
			end
		end
	end
	return n
end

function Recolectables.revisar(reg, desde, hasta, radio)
	return juntar(reg, desde, hasta, radio, false)
end

function Recolectables.revisarDron(reg, pos, radio)
	return juntar(reg, pos, pos, radio, true)
end

-- Suelta un tesoro (lo usan los jefes). Devuelve su id, o nil si hay demasiados o los datos no sirven.
function Recolectables.soltar(pos, clave, vidaSeg)
	if type(pos) ~= "table" or type(clave) ~= "string" or tesoros >= MAX_TESOROS then
		return nil
	end
	for _, v in { pos.x, pos.y, pos.z } do
		if type(v) ~= "number" or v ~= v or math.abs(v) > 1e5 then
			return nil
		end
	end
	local vida = if type(vidaSeg) == "number" and vidaSeg == vidaSeg then math.clamp(vidaSeg, 1, VIDA_MAX) else 30
	carpetas.tesoros = carpetas.tesoros or carpeta(nil, "tesoros")
	proximoId += 1
	local item = {
		id = proximoId, clave = clave, tipo = "tesoro", activo = true, vence = ahoraServidor() + vida,
		parte = nuevaParte(proximoId, clave, COLOR_TESORO, TAM_TESORO, Enum.PartType.Block),
	}
	ubicar(item, { x = pos.x, y = pos.y, z = pos.z })
	item.parte.Parent = carpetas.tesoros
	items[item.id] = item
	tesoros += 1
	return item.id
end

function Recolectables.quitarTesoros(clave)
	local ahora = ahoraServidor()
	for _, item in items do
		if item.tipo == "tesoro" and (clave == nil or item.clave == clave) then
			sacar(item, ahora)
		end
	end
end

-- Las luces reaparecen en otro lugar de su zona; los tesoros vencidos se van.
function Recolectables.paso(ahora)
	for _, item in items do
		if item.tipo == "luz" then
			if not item.activo and ahora >= item.reaparece then
				ubicar(item, lugarEnZona(Zonas.LISTA[item.zona]))
				item.activo = true
				item.parte.Parent = carpetas.luces
			end
		elseif ahora >= item.vence then
			sacar(item, ahora)
		end
	end
end

return Recolectables
