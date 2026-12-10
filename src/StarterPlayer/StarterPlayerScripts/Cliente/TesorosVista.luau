--!nonstrict
-- Tesoros de la pelea: cada pieza `tesoro-<idJefe>` de Mar.Tesoros se ve como un cofre (jefes 1 y 2) o una gema (jefe 3)
-- que gira y brilla, con un haz de luz hacia arriba. La pieza del servidor se esconde solo en este cliente.
local RunService = game:GetService("RunService")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Malla = require("@game/ReplicatedStorage/Vista/Malla")

local TesorosVista = {}

local MAX_TESOROS = 12 -- los que se dibujan a la vez
local MAX_LUCES = 6 -- PointLight encendidas a la vez
local HAZ_ALTO = 70 -- studs
local GEMAS = { pulpo = true } -- el resto de los jefes deja cofres

local function parte(nombre, tam, color, material, forma, transparencia)
	local p = Instance.new("Part")
	p.Name = nombre
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Shape = forma or Enum.PartType.Block
	p.Material = material
	p.Color = color
	p.Size = tam
	p.Transparency = transparencia or 0
	return p
end

function TesorosVista.nuevo(ctx)
	local Tema = ctx.tema
	local vista = {}
	local carpeta = Instance.new("Folder")
	carpeta.Name = "TesorosVista"
	carpeta.Parent = workspace
	local visuales = {} -- [pieza del servidor] = { modelo, haz, luz, fase }
	local servidor

	local cofre = function(lado)
		local m = Instance.new("Model")
		local madera = Color3.fromRGB(150, 92, 52)
		parte("Caja", Vector3.new(lado, lado * 0.55, lado * 0.7), madera, Enum.Material.SmoothPlastic).Parent = m
		local tapa = parte("Tapa", Vector3.new(lado, lado * 0.2, lado * 0.7), madera, Enum.Material.SmoothPlastic)
		tapa.CFrame = CFrame.new(0, lado * 0.375, 0)
		tapa.Parent = m
		local cinta = parte("Cinta", Vector3.new(lado * 0.2, lado * 0.8, lado * 0.72), Tema.color.Moneda, Enum.Material.Neon)
		cinta.CFrame = CFrame.new(0, lado * 0.1, 0)
		cinta.Parent = m
		return m
	end
	local gema = function(lado)
		local m = Instance.new("Model")
		local g = parte("Gema", Vector3.one * lado * 0.6, Tema.color.Rareza, Enum.Material.Neon)
		g.CFrame = CFrame.Angles(math.rad(45), 0, math.rad(45))
		g.Parent = m
		return m
	end

	local function crear(pieza, idJefe)
		local esGema = GEMAS[idJefe] == true
		local modelo = Malla.crear(if esGema then "tesoro-gema" else "tesoro-cofre", {
			cframe = CFrame.new(pieza.Position),
			anclada = true,
			colision = false,
			padre = carpeta,
			respaldo = if esGema then gema else cofre,
		})
		if not modelo then
			return nil
		end
		modelo.Parent = carpeta
		local color = if esGema then Tema.color.Rareza else Tema.color.Moneda
		local haz = parte("Haz", Vector3.new(HAZ_ALTO, 1.4, 1.4), color, Enum.Material.Neon, Enum.PartType.Cylinder, 0.75)
		haz.Parent = carpeta
		local foco = parte("Foco", Vector3.one, color, Enum.Material.SmoothPlastic, nil, 1)
		foco.Parent = carpeta
		local luz = Instance.new("PointLight")
		luz.Color = color
		luz.Range = 18
		luz.Brightness = 2
		luz.Enabled = false
		luz.Parent = foco
		return { modelo = modelo, haz = haz, foco = foco, luz = luz, fase = (tonumber(pieza:GetAttribute("Id")) or 0) * 1.3 }
	end

	local function quitar(v)
		v.modelo:Destroy()
		v.haz:Destroy()
		v.foco:Destroy()
	end

	local function bucle()
		for pieza, v in visuales do
			if not pieza.Parent then
				quitar(v)
				visuales[pieza] = nil
			end
		end
		if not servidor then
			return
		end
		local t = os.clock()
		local cantidad, luces = 0, 0
		local reducido = ctx.ui.movimientoReducido()
		for _, pieza in servidor:GetChildren() do
			local idJefe = string.match(pieza:GetAttribute("Clave") or "", "^tesoro%-(.+)$")
			if idJefe and pieza:IsA("BasePart") then
				pieza.LocalTransparencyModifier = 1 -- la pieza del servidor no se ve: la reemplaza el modelo
				local v = visuales[pieza]
				if not v and cantidad < MAX_TESOROS then
					v = crear(pieza, idJefe)
					visuales[pieza] = v
				end
				if v then
					cantidad += 1
					local pos = pieza.Position + Vector3.new(0, if reducido then 0 else math.sin(t * 2 + v.fase) * 0.4, 0)
					v.modelo:PivotTo(CFrame.new(pos) * CFrame.Angles(0, if reducido then 0 else t * 1.5 + v.fase, 0))
					v.haz.CFrame = CFrame.new(pos + Vector3.new(0, HAZ_ALTO / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
					v.foco.CFrame = CFrame.new(pos)
					luces += 1
					v.luz.Enabled = luces <= MAX_LUCES
				end
			end
		end
	end

	task.spawn(function()
		local mar = workspace:WaitForChild(Mapa.CARPETAS.raiz, 60)
		servidor = mar and mar:WaitForChild(Mapa.CARPETAS.tesoros, 60)
	end)
	local fallas = 0
	RunService.RenderStepped:Connect(function()
		if not pcall(bucle) then
			fallas += 1
			if fallas == 1 then
				warn("[GoDeeper] tesoros-vista-error")
			end
		end
	end)

	return vista
end

return TesorosVista
