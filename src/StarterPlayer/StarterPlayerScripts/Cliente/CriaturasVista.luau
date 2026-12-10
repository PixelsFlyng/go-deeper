--!nonstrict
-- Criaturas en pantalla: por cada ancla de Mar.Criaturas arma una figura local que nada por su trayectoria (la misma
-- formula que el servidor), con cartel, contorno de rareza, candado de red y avance de la captura.
local RunService = game:GetService("RunService")
local Formas = require("./Formas")
local Tema = require("./Tema")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Trayecto = require("@game/ReplicatedStorage/Compartido/Buceo/Trayecto")
local Criaturas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Criaturas")

local CriaturasVista = {}

local VER_METROS = 260 -- mas lejos que esto no se dibuja
local CONTORNO_METROS = 70 -- contorno solo cerca (Roblox dibuja un maximo de contornos a la vez)
local MAX_CONTORNOS = 20
local ANIMAR_STUDS = 160 -- mas lejos que esto la criatura no se menea (no se nota y cuesta)
local NOMBRES = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
-- Colores de rareza de DISENO.md (el color va en el contorno y en el nombre, nunca solo).
local RAREZA = {
	Color3.fromHex("#A3BCCB"), Color3.fromHex("#7BF4B8"), Color3.fromHex("#7BA9F4"), Color3.fromHex("#E7A3FF"), Color3.fromHex("#FFE08A"),
}
local GRIS = Color3.fromHex("#6B7B88")

-- Donde esta ahora una ancla del servidor (Vector3), o nil si todavia no tiene todos sus atributos.
function CriaturasVista.posicion(ancla, ahora)
	local def = Criaturas.porId[ancla:GetAttribute("Tipo") or ""]
	local ax, ay, az = ancla:GetAttribute("AX"), ancla:GetAttribute("AY"), ancla:GetAttribute("AZ")
	local semilla, t0 = ancla:GetAttribute("Semilla"), ancla:GetAttribute("T0")
	if not def or not ax or not ay or not az or not semilla or not t0 then
		return nil, def
	end
	local p = Trayecto.posicion({ x = ax, y = ay, z = az }, semilla, def.velocidad, ahora - t0)
	return Vector3.new(p.x, p.y, p.z), def
end

-- Donde y como se pone la figura ahora: mira hacia donde va y se mueve segun su forma (los peces y calamares menean la
-- cola de lado a lado, mas rapido cuanto mas rapido van; las anguilas ondulan; las rayas aletean; las medusas laten).
-- `v` = { def, fase, escala }. Sin `animar` (lejos o con movimiento reducido) solo mira hacia donde va.
function CriaturasVista.nadar(v, pos, dir, ahora, animar)
	local forma = v.def.forma
	local plano = forma == "medusa" -- la medusa va siempre derecha, con la cupula arriba
	local mira = if plano then Vector3.new(dir.X, 0, dir.Z) else dir
	local cf = if mira.Magnitude > 0.01 then CFrame.lookAt(pos, pos + mira) else CFrame.new(pos)
	if not animar then
		return cf
	end
	local t = ahora + v.fase
	local rapidez = math.clamp(dir.Magnitude / 0.2, 0, 12)
	local freq = math.clamp(0.8 + rapidez * 0.25, 0.8, 3.2)
	local sube = math.sin(t * 0.9) * v.def.tamano * 0.06
	local escala = 1
	if forma == "pez" or forma == "calamar" then
		cf = cf * CFrame.Angles(0, math.sin(t * freq * 2 * math.pi) * 0.21, 0) -- +-12 grados
	elseif forma == "anguila" then
		cf = cf * CFrame.Angles(0, math.sin(t * freq * 2 * math.pi) * 0.38, math.sin(t * freq * 2 * math.pi + 1.2) * 0.12)
	elseif forma == "raya" then
		cf = cf * CFrame.Angles(0, 0, math.sin(t * (1 + rapidez * 0.12) * 2 * math.pi * 0.7) * 0.28)
	elseif forma == "medusa" then
		local latido = 0.5 + 0.5 * math.sin(t * 2 * math.pi / 1.4)
		escala = 1 + 0.12 * latido
		sube += latido * v.def.tamano * 0.1
	elseif forma == "cangrejo" then
		cf = cf * CFrame.Angles(0, 0, math.sin(t * freq * 2 * math.pi) * 0.1)
	end
	if math.abs(escala - v.escala) > 0.004 then
		v.escala = escala
		v.modelo:ScaleTo(escala)
	end
	return cf + Vector3.new(0, sube, 0)
end

local function cartel(modelo, def, rareza)
	local g = Instance.new("BillboardGui")
	g.Name = "Cartel"
	g.Size = UDim2.fromScale(10, 3)
	g.StudsOffset = Vector3.new(0, def.tamano * 0.5 + 2.2, 0)
	g.MaxDistance = 110
	g.LightInfluence = 0
	g.Adornee = modelo.PrimaryPart
	local nombre = Instance.new("TextLabel")
	nombre.Name = "Nombre"
	nombre.Size = UDim2.fromScale(1, 0.55)
	nombre.BackgroundTransparency = 1
	nombre.Font = Tema.fuente.titulo
	nombre.TextScaled = true
	nombre.Text = def.nombre
	nombre.TextColor3 = rareza
	nombre.TextStrokeTransparency = 0.4
	nombre.TextStrokeColor3 = Tema.color.Fondo
	nombre.Parent = g
	local nota = Instance.new("TextLabel")
	nota.Name = "Nota"
	nota.Position = UDim2.fromScale(0, 0.55)
	nota.Size = UDim2.fromScale(1, 0.4)
	nota.BackgroundTransparency = 1
	nota.Font = Tema.fuente.medio
	nota.TextScaled = true
	nota.Text = ""
	nota.TextColor3 = Tema.color.TextoSuave
	nota.TextStrokeTransparency = 0.5
	nota.TextStrokeColor3 = Tema.color.Fondo
	nota.Parent = g
	local barra = Instance.new("Frame")
	barra.Name = "Barra"
	barra.Position = UDim2.fromScale(0.1, 0.9)
	barra.Size = UDim2.fromScale(0.8, 0.1)
	barra.BackgroundColor3 = Tema.color.Panel2
	barra.BorderSizePixel = 0
	barra.Visible = false
	local relleno = Instance.new("Frame")
	relleno.Name = "Relleno"
	relleno.Size = UDim2.fromScale(0, 1)
	relleno.BackgroundColor3 = Tema.color.Luz
	relleno.BorderSizePixel = 0
	relleno.Parent = barra
	barra.Parent = g
	g.Parent = modelo.PrimaryPart
	return g
end

function CriaturasVista.nuevo(ctx)
	local vista = {}
	local carpeta = Instance.new("Folder")
	carpeta.Name = "CriaturasVista"
	carpeta.Parent = workspace
	local visuales = {} -- [ancla] = { modelo, def, cartel, contorno }
	local llena = false

	local function crear(ancla, def)
		local modelo = Formas.crear(def)
		local rareza = RAREZA[math.clamp(def.rareza or 1, 1, #RAREZA)]
		modelo.Name = "Criatura" .. tostring(ancla:GetAttribute("Id"))
		modelo.PrimaryPart:SetAttribute("Id", ancla:GetAttribute("Id"))
		local g = cartel(modelo, def, rareza)
		local contorno = Instance.new("Highlight")
		contorno.Adornee = modelo
		contorno.FillTransparency = 1
		contorno.OutlineColor = rareza
		contorno.DepthMode = Enum.HighlightDepthMode.Occluded
		contorno.Enabled = false
		contorno.Parent = modelo
		if (def.rareza or 1) >= 3 then -- las raras dejan estela
			local e = Instance.new("ParticleEmitter")
			e.Rate = 6
			e.Lifetime = NumberRange.new(0.8, 1.2)
			e.Speed = NumberRange.new(0, 1)
			e.LightEmission = 1
			e.Color = ColorSequence.new(rareza)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
			e.Enabled = not ctx.ui.movimientoReducido()
			e.Parent = modelo.PrimaryPart
		end
		modelo.Parent = carpeta
		return {
			modelo = modelo, def = def, cartel = g, contorno = contorno, rareza = rareza, ancla = ancla,
			fase = (tonumber(ancla:GetAttribute("Id")) or 0) * 1.7, escala = 1,
		}
	end

	local function bucle()
		local cam = workspace.CurrentCamera
		if not cam or not vista.carpeta then
			return
		end
		local ahora = workspace:GetServerTimeNow()
		local yo = cam.CFrame.Position
		local eq = ctx.espejo.equipo()
		local lejos = VER_METROS * Mapa.STUDS_POR_METRO
		local cerca = CONTORNO_METROS * Mapa.STUDS_POR_METRO
		local usados = 0
		for ancla, v in visuales do
			if not ancla.Parent then
				v.modelo:Destroy()
				visuales[ancla] = nil
			end
		end
		for _, ancla in vista.carpeta:GetChildren() do
			local pos, def = CriaturasVista.posicion(ancla, ahora)
			local v = visuales[ancla]
			if pos and def then
				local d = (pos - yo).Magnitude
				if d > lejos then
					if v and v.modelo.Parent then
						v.modelo.Parent = nil
					end
				else
					if not v then
						v = crear(ancla, def)
						visuales[ancla] = v
					elseif not v.modelo.Parent then
						v.modelo.Parent = carpeta
					end
					local futuro = CriaturasVista.posicion(ancla, ahora + 0.2)
					local dir = futuro - pos
					v.modelo:PivotTo(CriaturasVista.nadar(v, pos, dir, ahora, d <= ANIMAR_STUDS and not ctx.ui.movimientoReducido()))
					-- estado: captura, red que no alcanza, mochila llena
					local captor = ancla:GetAttribute("Captor") or 0
					local progreso = ancla:GetAttribute("Progreso") or 0
					local nota = v.cartel.Nota
					local barra = v.cartel.Barra
					barra.Visible = captor ~= 0
					barra.Relleno.Size = UDim2.fromScale(math.clamp(progreso, 0, 1), 1)
					local bloqueada = (def.nivelRed or 1) > (eq.nivelRed or 1)
					nota.Text = if bloqueada then `Needs Net Lv {def.nivelRed}` else (if captor ~= 0 then "Caught in a net!" else NOMBRES[def.rareza or 1])
					nota.TextColor3 = if bloqueada then Tema.color.Aviso else Tema.color.TextoSuave
					local enAlcance = captor == 0 and not bloqueada and not llena and eq.alcanceRed and d <= eq.alcanceRed
					local quiereContorno = d <= cerca and usados < MAX_CONTORNOS
					v.contorno.Enabled = quiereContorno
					if quiereContorno then
						usados += 1
						v.contorno.OutlineColor = if llena then GRIS else v.rareza
						v.contorno.FillColor = Tema.color.Texto
						v.contorno.FillTransparency = if enAlcance then 0.75 else 1
					end
				end
			end
		end
	end

	-- Cuenta lo que lleva la mochila contra su capacidad (los criaturas y luces apagadas con la mochila llena).
	local function mirarMochila()
		local estado = ctx.espejo.estado()
		local eq = ctx.espejo.equipo()
		if not estado or not eq then
			return
		end
		local n = 0
		for _, c in estado.mochila or {} do
			n += c
		end
		llena = n >= (eq.capacidad or math.huge)
	end

	task.spawn(function()
		local mar = workspace:WaitForChild(Mapa.CARPETAS.raiz, 60)
		vista.carpeta = mar and mar:WaitForChild(Mapa.CARPETAS.criaturas, 60)
	end)
	local acumulado = 0
	RunService.RenderStepped:Connect(function(dt)
		acumulado += dt
		if acumulado >= 0.5 then
			acumulado = 0
			mirarMochila()
		end
		local ok = pcall(bucle)
		if not ok then
			vista.fallas = (vista.fallas or 0) + 1
			if vista.fallas == 1 then
				warn("[GoDeeper] criaturas-vista-error")
			end
		end
	end)

	return vista
end

return CriaturasVista
