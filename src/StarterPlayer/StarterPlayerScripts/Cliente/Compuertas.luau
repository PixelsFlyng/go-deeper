--!nonstrict
-- Las compuertas de los jefes vencidos se abren, solo para este jugador: sin colision y sin placa ni paneles.
-- Si el jefe se vence en esta sesion, 1,5 s despues los paneles se rompen y caen (o se desvanecen con movimiento reducido).
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Malla = require("@game/ReplicatedStorage/Vista/Malla")

local Compuertas = {}

local ESPERA = 1.5 -- s desde que llega el parche hasta que se rompen
local CAIDA = 2 -- s que dura la caida
local TROZOS = 12

local function partes(inst)
	local lista = {}
	if inst:IsA("BasePart") then
		table.insert(lista, inst)
	end
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(lista, d)
		end
	end
	return lista
end

local function trozoDeRespaldo()
	local p = Instance.new("Part")
	p.Size = Vector3.new(4, 1.4, 4)
	p.Color = Color3.fromRGB(74, 106, 138)
	p.Material = Enum.Material.Metal
	return p
end

-- Unos trozos sueltos que caen desde los paneles (solo en este cliente).
local function trozos(vista)
	for k = 1, TROZOS do
		local panel = vista:GetChildren()[((k * 5) % 16) + 1]
		if not panel then
			break
		end
		local cf = panel:GetPivot() * CFrame.new((k % 3 - 1) * 8, 3, (k % 4 - 1.5) * 6)
		local t = Malla.crear("compuerta-trozo", { cframe = cf, lado = 6, anclada = false, colision = false, respaldo = trozoDeRespaldo })
		if t then
			for _, p in partes(t) do
				p.Anchored = false
				p.CanCollide = false
				p.CanQuery = false
				p.AssemblyLinearVelocity = Vector3.new((k % 5 - 2) * 6, -10 - k, (k % 3 - 1) * 6)
			end
			t.Parent = workspace
			Debris:AddItem(t, 3)
		end
	end
end

-- Cae y se desvanece (o solo se desvanece) y despues se saca de este cliente.
local function romper(vista, reducido)
	local paneles = vista:GetChildren()
	if reducido then
		for _, p in partes(vista) do
			TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play()
		end
		task.delay(0.7, function()
			vista:Destroy()
		end)
		return
	end
	local datos = {}
	for i, p in paneles do
		table.insert(datos, { panel = p, pivote = p:GetPivot(), partes = partes(p), signo = if i % 2 == 0 then 1 else -1, retraso = ((i - 1) % 4) * 0.08 })
	end
	trozos(vista)
	local t = 0
	local con
	con = RunService.RenderStepped:Connect(function(dt)
		t += dt
		for _, d in datos do
			local k = math.clamp((t - d.retraso) / (CAIDA - 0.4), 0, 1)
			pcall(function()
				d.panel:PivotTo(d.pivote * CFrame.new(0, -k * k * 40, 0) * CFrame.Angles(k * 0.5 * d.signo, 0, k * 0.35 * d.signo))
				for _, p in d.partes do
					p.Transparency = k
				end
			end)
		end
		if t >= CAIDA then
			con:Disconnect()
			vista:Destroy()
		end
	end)
end

function Compuertas.nuevo(ctx)
	local compuertas
	local mar
	local antes = {} -- [placa] = estaba abierta la ultima vez que se miro
	local animando = {} -- [placa] = se esta abriendo a la vista
	local original = {} -- [parte] = Transparency de fabrica
	local originalQ = {} -- [parte] = CanQuery de fabrica

	-- Lo que se abre con la compuerta de la zona: piso y borde de su ring, y lo que el fondo apoya sobre ella.
	local function extras(zona)
		local lista = {}
		local ring = compuertas:FindFirstChild("Ring" .. tostring(zona))
		if ring then
			for _, nombre in { "Piso", "Borde" } do
				local p = ring:FindFirstChild(nombre)
				if p and p:IsA("BasePart") then
					table.insert(lista, p)
				end
			end
		end
		local fondo = mar and mar:FindFirstChild("Fondo")
		if fondo then
			for _, sub in fondo:GetChildren() do
				local suelo = sub:FindFirstChild("Suelo")
				if suelo and suelo:GetAttribute("Zona") == zona then
					for _, p in partes(suelo) do
						table.insert(lista, p)
					end
				end
			end
		end
		for _, p in lista do
			if original[p] == nil then
				original[p] = p.Transparency
				originalQ[p] = p.CanQuery
			end
		end
		return lista
	end

	-- `duracion` nil: de golpe; si no, se desvanecen en ese tiempo.
	local function esconder(lista, duracion)
		for _, p in lista do
			p.CanQuery = false -- invisible no basta: el rayo de la camara de Apuntar chocaria con el disco
			if duracion then
				TweenService:Create(p, TweenInfo.new(duracion), { Transparency = 1 }):Play()
			else
				p.Transparency = 1
			end
		end
	end

	local function revisar()
		local estado = ctx.espejo.estado()
		if not compuertas or estado == nil then
			return
		end
		for _, placa in compuertas:GetChildren() do
			local jefe = placa:GetAttribute("Jefe")
			if placa:IsA("BasePart") and jefe then
				local abierta = estado.jefes ~= nil and estado.jefes[jefe] == true
				local previa = antes[placa]
				antes[placa] = abierta
				placa.CanCollide = not abierta
				local cartel = placa:FindFirstChild("Cartel")
				if cartel then
					cartel.Enabled = not abierta
				end
				local zona = placa:GetAttribute("Zona")
				local vista = compuertas:FindFirstChild("Vista" .. tostring(zona))
				local lista = extras(zona)
				if abierta and previa == false then -- se vencio en esta sesion: se abre a la vista
					animando[placa] = true
					task.delay(ESPERA, function()
						placa.Transparency = 1
						local reducido = ctx.ui.movimientoReducido()
						esconder(extras(zona), if reducido then 0.6 else CAIDA)
						if vista and vista.Parent then
							pcall(ctx.sonido.reproducir, "compuerta")
							romper(vista, reducido)
						end
					end)
				elseif abierta then -- ya estaba vencido al entrar (o el modelo llego tarde): sin animacion
					if not animando[placa] then
						placa.Transparency = 1
						esconder(lista)
						if vista then
							vista:Destroy()
						end
					end
				elseif not abierta then
					placa.Transparency = 0.45
					for _, p in lista do
						p.Transparency = original[p]
						p.CanQuery = originalQ[p]
					end
				end
			end
		end
	end

	ctx.espejo.alCambiar(revisar)
	ctx.espejo.alTodo(revisar)
	task.spawn(function()
		mar = workspace:WaitForChild(Mapa.CARPETAS.raiz, 60)
		compuertas = mar and mar:WaitForChild(Mapa.CARPETAS.compuertas, 60)
		if compuertas then
			mar.ChildAdded:Connect(function()
				task.defer(revisar)
			end)
			compuertas.ChildAdded:Connect(function()
				task.defer(revisar)
			end)
			revisar()
		end
	end)
	return {}
end

return Compuertas
