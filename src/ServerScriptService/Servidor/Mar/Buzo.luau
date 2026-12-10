--!nonstrict
-- El personaje del buzo: aparece en el muelle con su skin, velocidad por equipo, equipo visible por escalon, linterna y
-- los submarinos que lo siguen.
local Players = game:GetService("Players")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Mejoras = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Mejoras")
local Malla = require("@game/ReplicatedStorage/Vista/Malla")
local Piezas = require("./Piezas")

local Buzo = {}

local REAPARECER_SEG = 2
local MAX_LUZ = 60 -- tope del rango de PointLight y SpotLight
local ORDEN_TIERS = { "tanque", "aletas", "mochila", "linterna", "arpon", "red", "dron" }
-- Posicion de cada submarino en el espacio del HumanoidRootPart (ver `posDron`): al costado, arriba y un poco atras.
local DESPLAZAMIENTO = { Vector3.new(3, 3.5, 3), Vector3.new(-3, 3.5, 3) }
local LADO_SUB = 4 -- studs de largo del submarino
local CUERPO = { "UpperTorso", "LowerTorso", "Torso", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm",
	"LeftHand", "RightHand", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot",
	"Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local CIL, BOLA = Enum.PartType.Cylinder, Enum.PartType.Ball
local NEON = Enum.Material.Neon

local cb = { alMorir = function() end, alTeletransportar = function() end }
local datos = {} -- [jugador] = { reg, pj, firma, conexiones }

local function visual(id, tier)
	local v = Mejoras.porId[id] and Mejoras.porId[id].visual
	local colores = v and v.colores
	local escalas = v and v.escala
	local c = colores and colores[math.min(tier, #colores)]
	return c and Piezas.color(c) or Color3.fromRGB(163, 188, 203), (escalas and escalas[math.min(tier, #escalas)]) or (1 + 0.12 * (tier - 1))
end

local function soldar(raiz, pieza)
	local w = Instance.new("WeldConstraint")
	w.Part0 = raiz
	w.Part1 = pieza
	w.Parent = pieza
end

-- Arma el equipo visible (piezas sueltas y soldadas, sin masa ni colision: tope 40 piezas por jugador).
local function equiparVisible(d, eq, llenado)
	local pj = d.pj
	local viejo = pj:FindFirstChild("EquipoBuzo")
	if viejo then
		viejo:Destroy()
	end
	local torso = pj:FindFirstChild("UpperTorso") or pj:FindFirstChild("Torso")
	if not torso then
		return
	end
	local m = Instance.new("Model")
	m.Name = "EquipoBuzo"
	local function pieza(raiz, tam, desp, color, o)
		o = o or {}
		local p = Piezas.nueva(m, { nombre = o.nombre or "Pieza", tam = tam, cf = raiz.CFrame * desp, color = color, anclada = false,
			forma = o.forma, material = o.material })
		soldar(raiz, p)
		return p
	end
	local t = eq.tiers
	-- tanque a la espalda: dos tubos desde el escalon 3, brillo en el 4
	local c, e = visual("tanque", math.max(1, t.tanque or 0))
	local vertical = CFrame.Angles(0, 0, math.pi / 2)
	local tubos = if (t.tanque or 0) >= 3 then { -0.4, 0.4 } else { 0 }
	for _, x in tubos do
		pieza(torso, Vector3.new(2.2 * e, 0.8 * e, 0.8 * e), CFrame.new(x, 0.3, 0.85) * vertical, c, { forma = CIL, material = Enum.Material.Metal })
	end
	if (t.tanque or 0) >= 4 then
		pieza(torso, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 1.5, 0.85), Color3.fromRGB(123, 244, 244), { forma = BOLA, material = NEON })
	end
	-- mochila (debajo del tanque) y orbes segun lo que lleva
	c, e = visual("mochila", math.max(1, t.mochila or 0))
	pieza(torso, Vector3.new(1.6 * e, 1.0 * e, 0.7 * e), CFrame.new(0, -0.5, 0.8), c)
	for i = 1, llenado do
		pieza(torso, Vector3.new(0.3, 0.3, 0.3), CFrame.new(-0.55 + (i - 1) * 0.37, -0.5, 1.2 + 0.1 * e), Color3.fromRGB(255, 224, 138), { forma = BOLA, material = NEON })
	end
	-- aletas en los pies
	c, e = visual("aletas", math.max(1, t.aletas or 0))
	for _, nombre in { "LeftFoot", "RightFoot", "Left Leg", "Right Leg" } do
		local pie = pj:FindFirstChild(nombre)
		if pie then
			local bajo = if string.find(nombre, "Leg") then -1 else -0.2
			local aleta = pieza(pie, Vector3.new(1.0, 0.15, 1.4 * e), CFrame.new(0, bajo, -0.7 * e), c, { nombre = "Aleta" })
			if (t.aletas or 0) >= 3 then
				aleta.Material = NEON
			end
		end
	end
	-- arpon (costado derecho) y red (cadera izquierda)
	c, e = visual("arpon", math.max(1, t.arpon or 0))
	pieza(torso, Vector3.new(0.2, 0.2, 2.2 * e), CFrame.new(1.3, -0.2, -0.4), c, { material = Enum.Material.Metal })
	pieza(torso, Vector3.new(0.35, 0.35, 0.5), CFrame.new(1.3, -0.2, -1.6 * e), Color3.fromRGB(232, 245, 251), { material = if (t.arpon or 0) >= 3 then NEON else Enum.Material.Metal })
	c, e = visual("red", math.max(1, t.red or 0))
	pieza(torso, Vector3.new(0.2, 1.4 * e, 1.4 * e), CFrame.new(-1.3, -0.6, 0.2), c, { forma = CIL, material = if (t.red or 0) >= 3 then NEON else nil })
	m.Parent = pj
end

local function luz(pj, eq)
	local cabeza = pj:FindFirstChild("Head")
	if not cabeza then
		return
	end
	local rango = math.clamp(eq.alcanceLuz or 22, 8, MAX_LUZ)
	local foco = cabeza:FindFirstChild("Linterna") or Instance.new("SpotLight")
	foco.Name = "Linterna"
	foco.Face = Enum.NormalId.Front
	foco.Angle = 80
	foco.Brightness = 3
	foco.Color = Color3.fromRGB(255, 240, 200)
	foco.Shadows = false
	foco.Range = rango
	foco.Parent = cabeza
	local halo = cabeza:FindFirstChild("Halo") or Instance.new("PointLight")
	halo.Name = "Halo"
	halo.Brightness = 0.8
	halo.Range = math.min(rango, 14)
	halo.Color = Color3.fromRGB(255, 224, 138)
	halo.Shadows = false
	halo.Parent = cabeza
end

local function quitarSubs(d)
	local carpeta = d.pj and d.pj:FindFirstChild("DronesBuzo")
	if carpeta then
		carpeta:Destroy()
	end
end

-- El submarino hecho de piezas (el respaldo si el modelo todavia no esta importado): casco amarillo, cupula cian,
-- helice y faro. `Eje` es la pieza base, invisible y sin giro, a la que se alinea todo; el frente es -Z.
local function submarinoDePiezas(lado, nombre)
	local k = lado / LADO_SUB
	local amarillo = Color3.fromRGB(255, 200, 87)
	local m = Instance.new("Model")
	m.Name = nombre
	local eje = Piezas.nueva(m, { nombre = "Eje", tam = Vector3.new(0.4, 0.4, 0.4), cf = CFrame.new(), color = amarillo,
		anclada = false, transp = 1 })
	m.PrimaryPart = eje
	local function parte(o, desp)
		o.anclada = false
		o.cf = eje.CFrame * desp
		local p = Piezas.nueva(m, o)
		p.CanQuery = false
		soldar(eje, p)
		return p
	end
	local largo = CFrame.Angles(0, math.pi / 2, 0) -- el cilindro nace con su eje en X: lo giramos a Z
	parte({ nombre = "Casco", forma = CIL, tam = Vector3.new(3.4 * k, 1.9 * k, 1.9 * k), color = amarillo }, largo)
	parte({ nombre = "Cupula", forma = BOLA, tam = Vector3.new(1.2, 1.2, 1.2) * k, color = Color3.fromRGB(110, 231, 255),
		material = Enum.Material.Glass, transp = 0.35 }, CFrame.new(0, 0.7 * k, -0.6 * k))
	parte({ nombre = "Helice", forma = CIL, tam = Vector3.new(0.12, 1.5 * k, 1.5 * k), color = Color3.fromRGB(232, 245, 251) },
		CFrame.new(0, 0, 1.8 * k) * largo)
	parte({ nombre = "Faro", forma = BOLA, tam = Vector3.new(0.5, 0.5, 0.5) * k, color = Color3.fromRGB(255, 240, 200),
		material = NEON }, CFrame.new(0, -0.1 * k, -1.7 * k))
	return m
end

-- Los submarinos: el modelo importado (o el de piezas), sueltos y alineados a un Attachment del HumanoidRootPart, con
-- el frente hacia donde nada el jugador; los simula el cliente de su dueno.
local function submarinos(d, eq)
	quitarSubs(d)
	local pj = d.pj
	local raiz = pj:FindFirstChild("HumanoidRootPart")
	local cantidad = math.min(eq.drones or 0, #DESPLAZAMIENTO)
	if not raiz or cantidad == 0 then
		return
	end
	local carpeta = Instance.new("Model")
	carpeta.Name = "DronesBuzo"
	local tier = math.max(1, (eq.tiers and eq.tiers.dron) or 0)
	local luzColor = visual("dron", tier)
	local bases = {}
	for i = 1, cantidad do
		local sub = Malla.crear("submarino", {
			cframe = raiz.CFrame * CFrame.new(DESPLAZAMIENTO[i]), lado = LADO_SUB, anclada = false, colision = false,
			respaldo = function(lado)
				return submarinoDePiezas(lado, "Sub" .. i)
			end,
		})
		local base = sub and (if sub:IsA("Model") then sub.PrimaryPart else sub)
		if base then
			sub.Name = "Sub" .. i
			sub.Parent = carpeta
			table.insert(bases, base)
			if tier >= 3 then
				local l = Instance.new("PointLight")
				l.Range = 14
				l.Brightness = 1.5
				l.Color = luzColor
				l.Parent = base
			end
			local a0 = Instance.new("Attachment")
			a0.Parent = base
			local a1 = Instance.new("Attachment")
			a1.Name = "AnclaSub" .. i
			a1.Position = DESPLAZAMIENTO[i]
			a1.Parent = raiz
			local pos = Instance.new("AlignPosition")
			pos.Attachment0, pos.Attachment1 = a0, a1
			pos.MaxForce = 1e6
			pos.Responsiveness = 25
			pos.RigidityEnabled = false
			pos.Parent = base
			local ori = Instance.new("AlignOrientation")
			ori.Attachment0, ori.Attachment1 = a0, a1
			ori.MaxTorque = 1e6
			ori.Responsiveness = 25
			ori.Parent = base
		end
	end
	carpeta.Parent = pj
	for _, base in bases do
		pcall(function()
			base:SetNetworkOwner(d.reg.jugador)
		end)
	end
end

-- El cuerpo con su skin: ninguna pieza del cuerpo queda transparente (lo esconderia a la vista de todos).
local function mostrarCuerpo(pj)
	for _, nombre in CUERPO do
		local p = pj:FindFirstChild(nombre)
		if p and p:IsA("BasePart") and p.Transparency > 0.01 then
			p.Transparency = 0
		end
	end
end

local function posicion(raiz)
	local p = raiz.Position
	return { x = p.X, y = p.Y, z = p.Z }
end

local function alAparecer(d, pj)
	local reg = d.reg
	local hum = pj:WaitForChild("Humanoid", 10)
	local raiz = pj:WaitForChild("HumanoidRootPart", 10)
	if not hum or not raiz or d.salio then
		return
	end
	d.pj = pj
	d.firma = nil
	pcall(mostrarCuerpo, pj)
	hum.Died:Connect(function()
		if d.pj ~= pj or d.salio then
			return
		end
		if raiz.Position.Y < Mapa.Y_SUPERFICIE then
			local ok = pcall(cb.alMorir, reg)
			if not ok then
				warn("[GoDeeper] morir-error")
			end
		end
		task.delay(REAPARECER_SEG, function()
			if not d.salio and d.pj == pj and reg.jugador.Parent == Players then
				Buzo.aparecer(reg)
			end
		end)
	end)
	Buzo.reflejar(reg)
	pcall(cb.alTeletransportar, reg, posicion(raiz))
end

local function datosDe(reg)
	local d = datos[reg.jugador]
	if not d then
		d = { reg = reg }
		datos[reg.jugador] = d
		d.conexion = reg.jugador.CharacterAdded:Connect(function(pj)
			task.spawn(alAparecer, d, pj)
		end)
	end
	return d
end

function Buzo.iniciar(callbacks)
	cb = callbacks
end

-- Carga el personaje en el muelle (con CharacterAutoLoads = false lo hace siempre el servidor).
function Buzo.aparecer(reg)
	datosDe(reg)
	if reg.jugador.Parent ~= Players then
		return
	end
	local ok = pcall(function()
		reg.jugador:LoadCharacter()
	end)
	if not ok then
		warn("[GoDeeper] aparecer-error")
	end
end

function Buzo.llevarAlPueblo(reg)
	local d = datos[reg.jugador]
	if not d or not d.pj or not d.pj.Parent then
		return
	end
	d.pj:PivotTo(CFrame.new(Mapa.SPAWN.x, Mapa.SPAWN.y, Mapa.SPAWN.z))
	pcall(cb.alTeletransportar, reg, { x = Mapa.SPAWN.x, y = Mapa.SPAWN.y, z = Mapa.SPAWN.z })
end

-- Velocidad, equipo visible, linterna y submarinos. Barato si nada cambio desde la ultima vez.
function Buzo.reflejar(reg)
	local d = datos[reg.jugador]
	if not d or not d.pj or not d.pj.Parent then
		return
	end
	local hum = d.pj:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	local p = reg.partida
	if not p then
		return
	end
	local eq = p:equipo()
	if hum.WalkSpeed ~= eq.velocidad then
		hum.WalkSpeed = eq.velocidad
	end
	local cap = math.max(1, p:capacidad())
	local llenado = math.min(4, math.ceil(4 * p:ocupado() / cap))
	local firma = {}
	for i, id in ORDEN_TIERS do
		firma[i] = tostring(eq.tiers[id] or 0)
	end
	table.insert(firma, tostring(eq.alcanceLuz))
	table.insert(firma, tostring(eq.drones))
	table.insert(firma, tostring(llenado))
	local clave = table.concat(firma, ",")
	if clave == d.firma then
		return
	end
	local anterior = d.firma
	d.firma = clave
	local ok = pcall(function()
		equiparVisible(d, eq, llenado)
		luz(d.pj, eq)
		-- los submarinos solo se rearman si cambiaron ellos
		local sinLlenado = string.match(clave, "^(.*),%d+$")
		local antesSin = anterior and string.match(anterior, "^(.*),%d+$")
		if sinLlenado ~= antesSin then
			submarinos(d, eq)
		end
	end)
	if not ok then
		warn("[GoDeeper] buzo-error")
	end
end

-- Donde esta el submarino `i` (coordenadas de mundo, aproximadas): la posicion del jugador mas su desplazamiento fijo.
function Buzo.posDron(reg, i)
	local d = DESPLAZAMIENTO[i]
	local pos = reg.pos
	if not d or not pos or not reg.partida or i > reg.partida:equipo().drones then
		return nil
	end
	return { x = pos.x + d.X, y = pos.y + d.Y, z = pos.z + d.Z }
end

function Buzo.quitar(jugador)
	local d = datos[jugador]
	if not d then
		return
	end
	d.salio = true
	if d.conexion then
		d.conexion:Disconnect()
	end
	datos[jugador] = nil
end

return table.freeze(Buzo)
