--!nonstrict
-- Modelos 3D importados (ReplicatedStorage.Modelos): clona y escala la malla del catalogo o, si no esta,
-- arma el respaldo de piezas. La usan cliente y servidor. Nunca tira error.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Modelos = require("../Compartido/Modelos")

local Malla = {}

local G = Modelos.GIRO_BASE
local GIRO = CFrame.Angles(math.rad(G.x), math.rad(G.y), math.rad(G.z))

local cache = {} -- nombre -> MeshPart plantilla
local estado = "nuevo" -- "nuevo" | "cargando" | "listo"
local avisados = {}

local function avisar(nombre)
	if not avisados[nombre] then
		avisados[nombre] = true
		warn("[GoDeeper] malla-error")
	end
end

local function cargar()
	if estado == "listo" then
		return cache
	end
	if estado == "cargando" then
		-- Otro hilo esta buscando la carpeta (en el cliente puede esperar la carga inicial).
		while estado == "cargando" do
			task.wait()
		end
		return cache
	end
	estado = "cargando"
	local ok = pcall(function()
		if RunService:IsClient() and not game:IsLoaded() then
			game.Loaded:Wait()
		end
		local carpeta = ReplicatedStorage:FindFirstChild("Modelos") or ReplicatedStorage:WaitForChild("Modelos", 5)
		if not carpeta then
			return
		end
		for _, d in carpeta:GetDescendants() do
			if d:IsA("MeshPart") then
				-- El importador puede agregar "_Node" al nombre.
				local nombre = string.gsub(d.Name, "_Node$", "")
				if Modelos.CATALOGO[nombre] and cache[nombre] == nil then
					cache[nombre] = d
				end
			end
		end
	end)
	if not ok then
		avisar("<carpeta>")
	end
	estado = "listo"
	return cache
end

function Malla.hay(nombre)
	return Modelos.CATALOGO[nombre] ~= nil and cargar()[nombre] ~= nil
end

function Malla.crear(nombre, o)
	o = if type(o) == "table" then o else {}
	local entrada = Modelos.CATALOGO[nombre]
	local lado = if type(o.lado) == "number" then o.lado elseif entrada then entrada.lado else 1
	local plantilla = entrada and cargar()[nombre]
	if plantilla then
		local ok, malla = pcall(function()
			local m = plantilla:Clone()
			local s = m.Size
			m.Size = s * Modelos.escala({ x = s.X, y = s.Y, z = s.Z }, lado)
			local anclada = o.anclada ~= false
			local colision = o.colision == true
			m.Anchored = anclada
			m.CanCollide = colision
			m.CanQuery = colision or o.consulta == true
			m.CanTouch = false
			m.Massless = not anclada
			m.CFrame = (o.cframe or CFrame.identity) * GIRO
			m:SetAttribute("Modelo", nombre)
			if o.padre then
				m.Parent = o.padre
			end
			return m
		end)
		if ok then
			return malla
		end
		avisar(nombre)
	end
	if type(o.respaldo) == "function" then
		local ok, piezas = pcall(function()
			local r = o.respaldo(lado)
			if typeof(r) ~= "Instance" then
				return nil
			end
			if o.cframe and r:IsA("PVInstance") then
				r:PivotTo(o.cframe)
			end
			if o.padre then
				r.Parent = o.padre
			end
			return r
		end)
		if ok then
			return piezas
		end
		avisar(nombre)
	end
	return nil
end

-- Apoya la base de la caja de `inst` sobre `cframeBase` (centrada en su punto y con su orientacion).
function Malla.apoyar(inst, cframeBase)
	if typeof(inst) ~= "Instance" or typeof(cframeBase) ~= "CFrame" then
		return
	end
	local ok = pcall(function()
		local rot = cframeBase.Rotation
		if inst:IsA("BasePart") and inst:GetAttribute("Modelo") then
			rot = rot * GIRO
		end
		inst:PivotTo(CFrame.new(cframeBase.Position) * rot)
		local cf, tam
		if inst:IsA("Model") then
			cf, tam = inst:GetBoundingBox()
		elseif inst:IsA("BasePart") then
			cf, tam = inst.CFrame, inst.Size
		else
			return
		end
		local arriba = cframeBase.UpVector
		local medio = (math.abs(cf.XVector:Dot(arriba)) * tam.X + math.abs(cf.YVector:Dot(arriba)) * tam.Y
			+ math.abs(cf.ZVector:Dot(arriba)) * tam.Z) / 2
		local delta = cframeBase.Position + arriba * medio - cf.Position
		inst:PivotTo(inst:GetPivot() + delta)
	end)
	if not ok then
		avisar("<apoyar>")
	end
end

return table.freeze(Malla)
